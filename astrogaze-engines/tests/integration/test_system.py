from datetime import timedelta
import pytest
from astrogaze_engines.contracts import *
from astrogaze_engines.demo import make_demo,services
from astrogaze_engines.adapters.model1_darkness import Model1Darkness
from astrogaze_engines.adapters.model2_conditions import Model2Conditions
from astrogaze_engines.site_selection.engine import component_scores,ranking_key
from astrogaze_engines.scenario import Scenario


@pytest.fixture(scope='module')
def scenario(): return make_demo()


@pytest.fixture(scope='module')
def system_result(scenario): return services(scenario).recommend(scenario.request)


def test_all_four_engines_darker_infeasible_loses(system_result):
    assert system_result.selected.geography.site.id=='nearer_open'
    assert {s.target_id for s in system_result.selected.schedule.slots}=={'M57','M31'}
    dark=next(p for p in system_result.alternatives if p.geography.site.id=='darker_ridge')
    assert not dark.eligible and 'M57' in dark.schedule.missed_targets
    assert any('LOCAL_HORIZON_BLOCKED' in str(x) for x in dark.schedule.missed_targets.values())
    assert system_result.synthetic_demo and 'SYNTHETIC_DEMO_DATA' in system_result.quality_flags
    BestObservationPlan.model_validate_json(system_result.model_dump_json())


def test_all_infeasible_no_winner(scenario):
    req=scenario.request.model_copy(update={'travel':scenario.request.travel.model_copy(update={'max_drive_minutes':0})})
    result=services(scenario).recommend(req)
    assert result.selected is None and all(not p.eligible for p in result.alternatives)


def test_deadline_hard_constraint(scenario):
    req=scenario.request.model_copy(update={'travel':scenario.request.travel.model_copy(update={'return_by_utc':scenario.request.travel.earliest_departure_utc+timedelta(minutes=5)})})
    result=services(scenario).recommend(req)
    assert result.selected is None


def test_unknown_evidence_and_access_provisional(scenario):
    good=next(s for s in scenario.request.candidates if s.id=='nearer_open').model_copy(update={'access_status':'UNKNOWN','opening_windows':None})
    req=scenario.request.model_copy(update={'candidates':[good]})
    empty=scenario.model_copy(update={'request':req,'weather':[],'darkness':[]})
    result=services(empty).recommend(req)
    assert result.selected and result.selected.geography.provisional
    assert 'PROVISIONAL_ACCESS_OR_HOURS' in result.quality_flags
    assert any('astronomy-only' in e for e in result.selected.explanations)
    assert 'WEATHER_PENDING' in result.selected.schedule.quality_flags


def test_deterministic_and_explanation_completeness(scenario,system_result):
    another=services(scenario).recommend(scenario.request)
    assert another.model_dump_json()==system_result.model_dump_json()
    explanations=' '.join(system_result.selected.explanations)
    for word in ['Departure','arrival','ready','Travel','return','Weather','Astronomy','Baseline darkness','Omitted targets','Expected targets','Alternative action']:
        assert word in explanations


def test_no_double_counting_and_ties(system_result):
    plan=system_result.selected
    first,score=component_scores(plan.schedule,plan.geography,RankingPolicy())
    changed=plan.schedule.model_copy(update={'darkness':plan.schedule.darkness.model_copy(update={'brightness_mag_arcsec2':1})})
    assert component_scores(changed,plan.geography,RankingPolicy())==(first,score)
    # At comparison stage only the already-combined schedule quality is consumed.
    other=plan.model_copy(update={'geography':plan.geography.model_copy(update={'site':plan.geography.site.model_copy(update={'id':'aaa'})})})
    assert sorted([plan,other],key=ranking_key)[0].geography.site.id=='aaa'


def test_actual_model2_status_units_and_independent_factors(scenario):
    adapter=Model2Conditions()
    snapshot=scenario.weather[0]
    result=adapter.assess(snapshot)
    assert isinstance(result,ConditionAssessment)
    assert result.method=='RULE_BASED' and result.rule_version=='1.0.0'
    assert result.risks.wind.value==7.2
    assert result.risks.dew.value==8
    missing=adapter.assess(snapshot.model_copy(update={'temperature_c':None,'seeing_arcsec':None,'transparency_fraction':None}))
    assert missing.overall_suitability=='UNKNOWN'
    assert missing.independent_factors.seeing_arcsec is None
    assert missing.independent_factors.transparency_fraction is None


def test_actual_model1_contract_remains_experimental(now,window,evidence):
    site=SiteCandidate(id='real-model-request',name='Recorded coordinate',latitude=51.150580264675405,
        longitude=-2.7240178779921664,elevation_m=5.89,provenance=evidence)
    prediction=Model1Darkness(allow_experimental=True).estimate(site,window,now)
    assert prediction.provenance.quality==QualityFlag.EXPERIMENTAL
    assert prediction.domain_payload['estimatedBortle'] is None
    assert prediction.domain_payload['uncertainty'] is None
    assert prediction.domain_payload['brightnessWithUnits']['value']==prediction.brightness_mag_arcsec2
    assert prediction.domain_payload['coverage']['satelliteCoverage'] is None


def test_missing_model_providers_return_unknown(now,window,site,evidence):
    darkness=Model1Darkness(allow_experimental=True,project='does-not-exist').estimate(site,window,now)
    assert darkness.brightness_mag_arcsec2 is None
    snapshot=WeatherSnapshot(site_id=site.id,interval=window,provenance=evidence)
    conditions=Model2Conditions(project='does-not-exist').assess(snapshot)
    assert conditions.overall_suitability=='UNKNOWN'


def test_unsafe_solar_request_fails_before_scoring(scenario,evidence):
    sun=TargetRequest(target=TargetDefinition(id='sun',name='Sun',category='sun',provenance=evidence),duration_minutes=10)
    req=scenario.request.model_copy(update={'targets':[sun]})
    result=services(scenario).recommend(req)
    assert result.selected is None
    assert all('SOLAR_PROTECTION_REQUIRED' in p.hard_failures for p in result.alternatives)
