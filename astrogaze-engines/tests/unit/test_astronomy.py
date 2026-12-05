from datetime import datetime,timedelta
import numpy as np
import pytest
from astrogaze_engines.contracts import *
from astrogaze_engines.astronomy import AstronomyEngine
from astrogaze_engines.astronomy.engine import horizon_elevation,limits


def test_fixed_positions_localtime_and_geometric_horizon(site,target,window,equipment,now):
    result=AstronomyEngine().calculate(site,target,window,equipment,now)
    assert result.capability=="AVAILABLE" and result.points
    assert all(0<=p.ra_deg<360 and -90<=p.altitude_deg<=90 for p in result.points)
    assert result.points[0].local_time.endswith('+01:00')
    assert "LOCAL_OBSTRUCTIONS_UNKNOWN" in result.quality_flags


@pytest.mark.parametrize("latitude,date",[(0,'2025-03-20T20:00:00Z'),(70,'2025-06-21T20:00:00Z'),(-60,'2025-12-21T20:00:00Z'),(89,'2025-12-21T20:00:00Z')])
def test_latitudes_seasons_crossmidnight(site,target,equipment,now,latitude,date):
    start=datetime.fromisoformat(date.replace('Z','+00:00'))
    window=TimeWindow(start_utc=start,end_utc=start+timedelta(hours=8))
    site=site.model_copy(update={"latitude":latitude})
    result=AstronomyEngine().calculate(site,target,window,equipment,now)
    assert result.points[-1].time_utc.date()>result.points[0].time_utc.date()
    if latitude==70: assert not result.twilight['astronomical_night']


def test_skyline_obstruction_and_periodicity(site,target,window,equipment,now,evidence):
    profile=HorizonProfile(points=[HorizonPoint(azimuth_deg=0,elevation_deg=90)],provenance=evidence)
    result=AstronomyEngine().calculate(site.model_copy(update={"horizon":profile}),target,window,equipment,now)
    assert not result.visibility_windows
    assert all('LOCAL_HORIZON_BLOCKED' in p.reasons for p in result.points)
    profile=HorizonProfile(points=[HorizonPoint(azimuth_deg=350,elevation_deg=20),HorizonPoint(azimuth_deg=10,elevation_deg=40)],provenance=evidence)
    assert horizon_elevation(profile,np.array([0]))[0]==30


def test_below_horizon(site,target,window,equipment,now):
    target=target.model_copy(update={"dec_deg":-89})
    result=AstronomyEngine().calculate(site,target,window,equipment,now)
    assert not result.visibility_windows and all(p.altitude_deg<0 for p in result.points)


@pytest.mark.parametrize("category,body",[("sun","sun"),("moon","moon"),("planet","mars")])
def test_bodies_and_solar_gate(site,target,window,equipment,now,category,body):
    target=target.model_copy(update={"category":TargetCategory(category),"body_name":body})
    engine=AstronomyEngine()
    result=engine.calculate(site,target,window,equipment,now)
    if body=='sun':
        assert result.capability=="SOLAR_BLOCKED"
        equipment=equipment.model_copy(update={"solar_protection_certified":True,"solar_protection_instrument_compatible":True})
        result=engine.calculate(site,target,window,equipment,now)
    assert result.capability=="AVAILABLE"
    assert 0<=result.points[0].moon_illumination<=1
    assert abs(result.points[-1].ra_deg-result.points[0].ra_deg)>1e-5


def test_moon_not_rejected_for_own_separation(site,target,equipment,now):
    # Near full moon and midnight; deep-sky rule fails while Moon itself remains a valid target.
    window=TimeWindow(start_utc='2025-09-07T22:00Z',end_utc='2025-09-08T02:00Z')
    engine=AstronomyEngine()
    moon=target.model_copy(update={"category":TargetCategory.MOON,"body_name":"moon"})
    points=engine.calculate(site,moon,window,equipment,now).points
    high=max(points,key=lambda p:p.moon_altitude_deg)
    assert high.visible and high.moon_separation_deg<1e-5
    galaxy=target.model_copy(update={"category":TargetCategory.GALAXY,"ra_deg":high.ra_deg,"dec_deg":high.dec_deg})
    result=engine.calculate(site,galaxy,window,equipment,now)
    assert any('MOON_INTERFERENCE' in p.reasons for p in result.points)


def test_category_specific_twilight(target):
    assert limits(target.model_copy(update={"category":TargetCategory.PLANET}))[0]==0
    assert limits(target.model_copy(update={"category":TargetCategory.GALAXY}))[0]==-18


def test_ephemeris_and_event_unavailability(site,target,window,equipment,now,evidence):
    engine=AstronomyEngine()
    comet=target.model_copy(update={"category":TargetCategory.COMET})
    assert engine.calculate(site,comet,window,equipment,now).capability=="BLOCKED_BY_PROVIDER"
    event=target.model_copy(update={"category":TargetCategory.OCCULTATION})
    assert engine.calculate(site,event,window,equipment,now).capability=="BLOCKED_BY_DATA"
    event=event.model_copy(update={"event_windows":[window],"event_site_ids":["another-site"]})
    result=engine.calculate(site,event,window,equipment,now)
    assert not result.visibility_windows
    samples=[EphemerisSample(time_utc=window.start_utc,ra_deg=359,dec_deg=20),EphemerisSample(time_utc=window.end_utc,ra_deg=1,dec_deg=21)]
    moving=comet.model_copy(update={"ephemeris":samples,"ephemeris_site_id":site.id})
    result=engine.calculate(site,moving,window,equipment,now)
    assert result.capability=="AVAILABLE" and min(result.points[len(result.points)//2].ra_deg,360-result.points[len(result.points)//2].ra_deg)<.1
    assert engine.calculate(site.model_copy(update={"id":"elsewhere"}),moving,window,equipment,now).capability=="BLOCKED_BY_PROVIDER"


def test_transit_and_geometric_rise_set(site,target,equipment,now):
    window=TimeWindow(start_utc='2025-09-20T00:00Z',end_utc='2025-09-21T00:00Z')
    result=AstronomyEngine().calculate(site,target,window,equipment,now)
    assert len(result.transit_utc)==1 and len(result.rise_utc)==1 and len(result.set_utc)==1
