from datetime import datetime,timedelta,timezone
import pytest
from astrogaze_engines.contracts import *
from astrogaze_engines.adapters.providers.local import provenance


@pytest.fixture(autouse=True)
def no_network(monkeypatch):
    def blocked(*args,**kwargs): raise AssertionError("Tests must not access live network")
    monkeypatch.setattr("requests.sessions.Session.request",blocked)


@pytest.fixture
def now(): return datetime(2025,9,20,18,tzinfo=timezone.utc)


@pytest.fixture
def evidence(now): return provenance("TEST FIXTURE — synthetic","fixture",now,QualityFlag.VALID,synthetic=True)


@pytest.fixture
def site(evidence,now):
    return SiteCandidate(id="test",name="Test coordinate only",latitude=36.7,longitude=3,elevation_m=0,
        timezone="Africa/Algiers",access_status="OPEN",provenance=evidence,walk_distance_m=0,
        opening_windows=[TimeWindow(start_utc=now-timedelta(days=1),end_utc=now+timedelta(days=2))])


@pytest.fixture
def window(now): return TimeWindow(start_utc=now+timedelta(hours=2),end_utc=now+timedelta(hours=4))


@pytest.fixture
def equipment(): return EquipmentProfile(instrument_type="telescope",aperture_mm=150,mount_type="altaz",tracking=False,slew_speed_deg_s=10,settling_seconds=0,dew_protection=True)


@pytest.fixture
def observer(): return ObserverProfile(technique="visual_telescope")


@pytest.fixture
def target(evidence): return TargetDefinition(id="test-star",name="Fixture star",category="star",ra_deg=285,dec_deg=33,provenance=evidence)


@pytest.fixture
def request_data(now,window,target,equipment,observer,site):
    return PlanRequest(request_id="fixture",created_at_utc=now,origin=Origin(latitude=36.7,longitude=3,observing_access="OPEN"),
        available_windows=[window],travel=TravelConstraints(earliest_departure_utc=window.start_utc),
        targets=[TargetRequest(target=target,duration_minutes=20,must_see=True)],equipment=equipment,observer=observer,
        candidates=[site],include_origin=False)
