from datetime import timedelta
import pytest
from astrogaze_engines.contracts import *
from astrogaze_engines.astronomy.engine import grid
from astrogaze_engines.observation_planning import ObservationPlanningEngine,replan
from astrogaze_engines.observation_planning.engine import observation_segments
from astrogaze_engines.adapters.model2_conditions import Model2Conditions


class ControlledGeometry:
    """Synthetic always-visible geometry isolates exact scheduler constraints."""
    version='TEST_GEOMETRY'
    def evaluate_points(self,site,target,times,equipment):
        return [AstronomyPoint(time_utc=t,local_time=t.isoformat(),ra_deg=100,dec_deg=20,altitude_deg=60,azimuth_deg=180,
            hour_angle_deg=-10,sun_altitude_deg=-30,moon_altitude_deg=-20,moon_azimuth_deg=0,
            moon_illumination=0,moon_separation_deg=90,horizon_elevation_deg=0,visible=True) for t in times]


@pytest.fixture(scope='module')
def conditions(): return Model2Conditions()


@pytest.fixture
def inputs(site,target,window,equipment,observer,evidence,now):
    result=AstronomyResult(site_id=site.id,target_id=target.id,interval=window,capability='AVAILABLE',
        visibility_windows=[window],horizon_assessment='TEST FIXTURE',provenance=evidence)
    return dict(site=site,targets=[TargetRequest(target=target,duration_minutes=20,must_see=True)],equipment=equipment,
        observer=observer,available_windows=[window],astronomy_results=[result],weather=[],
        darkness=DarknessEstimate(site_id=site.id,provenance=evidence),created_at_utc=now)


def planner(conditions): return ObservationPlanningEngine(ControlledGeometry(),conditions)


def test_missing_environment_provisional_does_not_improve_score(inputs,conditions,window,evidence,site):
    engine=planner(conditions)
    missing=engine.build(**inputs)
    assert missing.slots and 'WEATHER_PENDING' in missing.quality_flags
    weather=WeatherSnapshot(site_id=site.id,interval=window,temperature_c=15,dew_point_c=5,humidity_pct=50,
        cloud_cover_pct=0,precipitation_mm_1h=0,wind_speed_mps=0,provenance=evidence)
    known=engine.build(**{**inputs,'weather':[weather]})
    assert known.schedule_quality>missing.schedule_quality
    assert known.slots[0].components['baseline_darkness']==0


@pytest.mark.parametrize('values,reason',[
    ({'temperature_c':15,'dew_point_c':14},'DEW_HIGH_NO_CONFIRMED_PROTECTION'),
    ({'wind_speed_mps':12},'WIND_HIGH'),({'wind_gust_mps':15},'EQUIPMENT_GUST_LIMIT'),
    ({'cloud_cover_pct':80},'CLOUD_HIGH'),({'precipitation_mm_1h':.01},'PRECIPITATION_PRESENT')])
def test_adverse_environment_even_when_others_missing(inputs,conditions,evidence,window,site,values,reason):
    eq=inputs['equipment'].model_copy(update={'dew_protection':False,'max_gust_mps':10})
    weather=WeatherSnapshot(site_id=site.id,interval=window,provenance=evidence,**values)
    result=planner(conditions).build(**{**inputs,'equipment':eq,'weather':[weather]})
    assert not result.slots and reason in result.missed_targets['test-star']


def test_forecast_discontinuity_inside_slot(inputs,conditions,evidence,window,site):
    rain=WeatherSnapshot(site_id=site.id,interval=TimeWindow(start_utc=window.start_utc+timedelta(minutes=10,seconds=7),
        end_utc=window.end_utc),precipitation_mm_1h=1,provenance=evidence)
    result=planner(conditions).build(**{**inputs,'weather':[rain], 'available_windows':[TimeWindow(start_utc=window.start_utc,end_utc=window.start_utc+timedelta(minutes=25))]})
    assert not result.slots


def test_exact_full_exposure_not_truncated(inputs,conditions,window):
    small=TimeWindow(start_utc=window.start_utc,end_utc=window.start_utc+timedelta(minutes=12))
    eq=inputs['equipment'].model_copy(update={'tracking':True,'exposure_seconds':1200})
    photo=ObserverProfile(technique='astrophotography')
    result=planner(conditions).build(**{**inputs,'available_windows':[small],'equipment':eq,'observer':photo})
    assert not result.slots and 'INSUFFICIENT_CONTINUOUS_WINDOW' in result.missed_targets['test-star']


def test_priority_order_and_nonoverlap(inputs,conditions,target,evidence,window,site):
    t1=inputs['targets'][0].model_copy(update={'must_see':False,'priority':50})
    second=target.model_copy(update={'id':'must'})
    t2=TargetRequest(target=second,duration_minutes=10,must_see=True,priority=1)
    result2=inputs['astronomy_results'][0].model_copy(update={'target_id':'must'})
    result=planner(conditions).build(**{**inputs,'targets':[t1,t2],'astronomy_results':[*inputs['astronomy_results'],result2]})
    assert [s.target_id for s in result.slots]==['must','test-star']
    assert result.slots[0].end_utc<=result.slots[1].transition_start_utc
    assert result.priority_coverage==1


def test_equipment_incompatibility_and_unknown_mount(inputs,conditions):
    photo=ObserverProfile(technique='astrophotography')
    eq=EquipmentProfile(instrument_type='telescope',mount_type='unknown',exposure_seconds=60)
    result=planner(conditions).build(**{**inputs,'observer':photo,'equipment':eq})
    assert not result.slots and 'TRACKING_REQUIRED' in result.missed_targets['test-star']
    visual=planner(conditions).build(**{**inputs,'equipment':EquipmentProfile(instrument_type='none')})
    assert not visual.slots


@pytest.mark.parametrize('technique,instrument',[('naked_eye','none'),('binocular','binoculars'),('visual_telescope','telescope'),('astrophotography','camera')])
def test_techniques(inputs,conditions,technique,instrument):
    eq=EquipmentProfile(instrument_type=instrument,mount_type='altaz',tracking=True,exposure_seconds=60,
        slew_speed_deg_s=10,settling_seconds=0,aperture_mm=100)
    result=planner(conditions).build(**{**inputs,'observer':ObserverProfile(technique=technique),'equipment':eq})
    assert result.slots


def test_equatorial_flip_segments_and_altaz_exclusion(inputs,window):
    eq=inputs['equipment'].model_copy(update={'mount_type':'equatorial','tracking':True,'meridian_flip_required':True,
        'meridian_flip_minutes':4,'exposure_seconds':300})
    transit=window.start_utc+timedelta(minutes=10)
    end,segments,flip,actual=observation_segments(window.start_utc,inputs['targets'][0],eq,ObserverProfile(technique='astrophotography'),[transit])
    assert actual==20 and flip==transit and end==window.start_utc+timedelta(minutes=24)
    assert segments[0].end_utc<=flip and segments[1].start_utc>=flip+timedelta(minutes=4)
    altaz=eq.model_copy(update={'mount_type':'altaz'})
    assert observation_segments(window.start_utc,inputs['targets'][0],altaz,inputs['observer'],[transit])[2] is None
    uninterrupted=eq.model_copy(update={'exposure_seconds':1200})
    assert observation_segments(window.start_utc,inputs['targets'][0],uninterrupted,ObserverProfile(technique='astrophotography'),[transit]) is None


def test_below_horizon_no_feasible(inputs,conditions):
    bad=inputs['astronomy_results'][0].model_copy(update={'visibility_windows':[]})
    result=planner(conditions).build(**{**inputs,'astronomy_results':[bad]})
    assert not result.slots and 'NO_ASTRONOMICAL_WINDOW' in result.missed_targets['test-star']


def test_late_start_and_midnight(inputs,conditions):
    engine=planner(conditions)
    start=inputs['available_windows'][0].end_utc-timedelta(minutes=12)
    result=engine.build(**{**inputs,'actual_start_utc':start})
    assert not result.slots
    interval=TimeWindow(start_utc='2025-09-20T23:50Z',end_utc='2025-09-21T01:00Z')
    astro=inputs['astronomy_results'][0].model_copy(update={'visibility_windows':[interval],'interval':interval})
    result=engine.build(**{**inputs,'available_windows':[interval],'astronomy_results':[astro]})
    assert result.slots[0].end_utc.date()>result.slots[0].start_utc.date()


def test_replan_preserves_completed_and_protected_running(inputs,conditions,target):
    engine=planner(conditions)
    second=target.model_copy(update={'id':'second'})
    args={**inputs,'targets':[*inputs['targets'],TargetRequest(target=second,duration_minutes=20)],
        'astronomy_results':[*inputs['astronomy_results'],inputs['astronomy_results'][0].model_copy(update={'target_id':'second'})]}
    original=engine.build(**args)
    first,running=original.slots
    now=running.start_utc+timedelta(minutes=2)
    revision=replan(engine,original,now,args,completed_slots=[first],in_progress=running)
    assert len(revision.preserved_slots)==2 and len(revision.proposed.slots)==2
    assert revision.proposed.slots[0].start_utc==first.start_utc
    assert revision.proposed.slots[1].end_utc==running.end_utc
    assert revision.proposed.slots[1].status=='IN_PROGRESS'
    assert revision.requires_acceptance
    interrupted=replan(engine,original,now,args,completed_slots=[first],in_progress=running,interrupt=True)
    assert len(interrupted.preserved_slots)==1
    assert interrupted.proposed.slots[-1].start_utc>=now


def test_input_alignment(inputs,conditions):
    bad=inputs['darkness'].model_copy(update={'site_id':'elsewhere'})
    with pytest.raises(ValueError): planner(conditions).build(**{**inputs,'darkness':bad})
