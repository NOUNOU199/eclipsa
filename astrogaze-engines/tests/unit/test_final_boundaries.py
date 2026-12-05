from datetime import timedelta
import pytest
from pydantic import ValidationError
from astrogaze_engines.contracts import *
from astrogaze_engines.observation_planning.engine import observation_segments,ObservationPlanningEngine
from astrogaze_engines.observation_planning.constraints import environment_at,equipment_check
from astrogaze_engines.adapters.model2_conditions import Model2Conditions


@pytest.mark.parametrize('model,field',[(Origin,'latitude'),(Origin,'longitude'),(EquipmentProfile,'settling_seconds'),
    (EquipmentProfile,'aperture_mm'),(ConditionsPolicy,'wind_gust_high_mps')])
def test_physical_booleans_rejected(model,field):
    args={'latitude':0,'longitude':0} if model is Origin else {'instrument_type':'telescope'} if model is EquipmentProfile else {}
    with pytest.raises(ValidationError): model.model_validate({**args,field:True})


@pytest.mark.parametrize('offset_seconds,expected',[(0,False),(1200,False),(1200.000001,False),(-.000001,False),
    (1199.999999,True),(.000001,True)])
def test_exact_exposure_meridian_boundaries(target,equipment,observer,window,offset_seconds,expected):
    # Visual blocks may pause, so a flip strictly inside adds time. At either endpoint it does not split the block.
    eq=equipment.model_copy(update={'mount_type':'equatorial','meridian_flip_required':True,'meridian_flip_minutes':4})
    req=TargetRequest(target=target,duration_minutes=20)
    transit=window.start_utc+timedelta(seconds=offset_seconds)
    end,segments,flip,on_target=observation_segments(window.start_utc,req,eq,observer,[transit])
    assert (flip is not None)==expected
    assert on_target==20
    assert sum((s.end_utc-s.start_utc).total_seconds() for s in segments)==pytest.approx(1200,abs=1e-6)
    assert (end-window.start_utc).total_seconds()==pytest.approx(1440 if expected else 1200,abs=1e-6)


@pytest.mark.parametrize('offset_seconds,allowed',[(0,True),(1200,True),(1200.000001,True),(1199.999999,False),(.000001,False)])
def test_uninterrupted_photo_exposure_flip_endpoints(target,equipment,window,offset_seconds,allowed):
    eq=equipment.model_copy(update={'mount_type':'equatorial','tracking':True,'meridian_flip_required':True,'meridian_flip_minutes':4,'exposure_seconds':1200})
    req=TargetRequest(target=target,duration_minutes=20)
    result=observation_segments(window.start_utc,req,eq,ObserverProfile(technique='astrophotography'),[window.start_utc+timedelta(seconds=offset_seconds)])
    assert (result is not None)==allowed


def test_gust_policy_configurable_and_exact_inclusive_threshold(site,window,equipment,observer,evidence,now):
    snapshot=WeatherSnapshot(site_id=site.id,interval=window,wind_speed_mps=1,wind_gust_mps=10,provenance=evidence)
    conditions=Model2Conditions()
    args=(window.start_utc,[snapshot],equipment,observer,conditions,now)
    assert 'GUST_HIGH' in environment_at(*args,ConditionsPolicy(wind_gust_high_mps=10))[2]
    assert 'GUST_HIGH' not in environment_at(*args,ConditionsPolicy(wind_gust_high_mps=10.000001))[2]
    stricter_equipment=equipment.model_copy(update={'max_gust_mps':9})
    assert 'EQUIPMENT_GUST_LIMIT' in environment_at(window.start_utc,[snapshot],stricter_equipment,observer,conditions,now,ConditionsPolicy(wind_gust_high_mps=20))[2]
    assert ConditionsPolicy().wind_gust_high_mps==pytest.approx(30/3.6)
    with pytest.raises(ValidationError): ConditionsPolicy(wind_gust_high_mps=0)


def test_typed_conditions_contract_preserves_risks_and_rejects_invalid(site,window,evidence):
    snapshot=WeatherSnapshot(site_id=site.id,interval=window,provenance=evidence)
    result=Model2Conditions().assess(snapshot)
    assert isinstance(result,ConditionAssessment)
    assert isinstance(result.risks.dew,ConditionRisk)
    assert result.risks.dew.risk=='UNKNOWN'
    raw=result.model_dump(mode='json')
    raw['risks']['wind']['risk']='SAFE_WITH_99_PERCENT_CONFIDENCE'
    with pytest.raises(ValidationError): ConditionAssessment.model_validate(raw)


def test_invalid_model_domain_weather_is_not_missing_forecast(site,window,equipment,observer,evidence,now):
    # 200 m/s becomes 720 km/h, outside the genuine Model 2 input domain.
    snapshot=WeatherSnapshot(site_id=site.id,interval=window,wind_speed_mps=200,provenance=evidence)
    result=environment_at(window.start_utc,[snapshot],equipment,observer,Model2Conditions(),now)
    assert 'INVALID_WEATHER_VALUES:wind_speed_kmh' in result[2]


def test_zero_flip_duration_is_not_silently_accepted(target,observer,equipment):
    eq=equipment.model_copy(update={'mount_type':'equatorial','meridian_flip_required':True,'meridian_flip_minutes':0})
    assert 'FLIP_DURATION_REQUIRED' in equipment_check(target,observer,eq)[0]


@pytest.mark.parametrize('at_transition_end',[False,True])
def test_flip_exactly_on_transition_boundary_reserved_before_exposure(site,target,window,equipment,observer,evidence,now,at_transition_end):
    # Initial 180° slew at 3°/s is exactly one minute, with zero settling.
    from astrogaze_engines.astronomy.engine import AstronomyEngine
    class Geometry:
        def evaluate_points(self,site,target,times,equipment):
            return [AstronomyPoint(time_utc=t,local_time=t.isoformat(),ra_deg=100,dec_deg=20,altitude_deg=60,azimuth_deg=180,
                hour_angle_deg=0,sun_altitude_deg=-30,moon_altitude_deg=-30,moon_azimuth_deg=0,moon_illumination=0,
                moon_separation_deg=90,horizon_elevation_deg=0,visible=True) for t in times]
    eq=equipment.model_copy(update={'mount_type':'equatorial','meridian_flip_required':True,'meridian_flip_minutes':4,
        'slew_speed_deg_s':3,'settling_seconds':0})
    transit=window.start_utc+timedelta(minutes=1 if at_transition_end else 0)
    result=AstronomyResult(site_id=site.id,target_id=target.id,interval=window,capability='AVAILABLE',
        visibility_windows=[window],transit_utc=[transit],horizon_assessment='SYNTHETIC TEST',provenance=evidence)
    draft=ObservationPlanningEngine(Geometry()).build(site,[TargetRequest(target=target,duration_minutes=20)],eq,observer,
        [window],[result],[],DarknessEstimate(site_id=site.id,provenance=evidence),now)
    slot=draft.slots[0]
    assert slot.transition_minutes==5
    assert slot.start_utc==window.start_utc+timedelta(minutes=5)
    assert slot.end_utc==window.start_utc+timedelta(minutes=25)
    assert slot.meridian_flip_utc==transit
    assert slot.on_target_minutes==20
