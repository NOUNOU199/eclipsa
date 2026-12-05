from datetime import datetime,timedelta
from zoneinfo import ZoneInfo
import pytest
from pydantic import ValidationError
from astrogaze_engines.contracts import *
from astrogaze_engines.geography import GeographyEngine,great_circle_km
from astrogaze_engines.geography.routing import OpenRouteService
from astrogaze_engines.adapters.providers.local import CuratedSites


@pytest.mark.parametrize("lat,lon",[(91,0),(-91,0),(0,181),(0,-181),(float('nan'),0),(float('inf'),0)])
def test_invalid_coordinates(lat,lon):
    with pytest.raises(ValidationError): Origin(latitude=lat,longitude=lon)


def test_utc_dst_and_naive_times():
    with pytest.raises(ValidationError): TimeWindow(start_utc="2025-01-01T21:00:00",end_utc="2025-01-02T01:00:00Z")
    # Same repeated local hour, explicit different offsets, one real hour elapsed.
    w=TimeWindow(start_utc="2025-10-26T02:30:00+02:00",end_utc="2025-10-26T02:30:00+01:00")
    assert (w.end_utc-w.start_utc).total_seconds()==3600
    with pytest.raises(ValidationError):
        TimeWindow(start_utc=datetime(2025,3,30,2,30,tzinfo=ZoneInfo("Europe/Paris")),end_utc="2025-03-30T05:00:00Z")


@pytest.mark.parametrize("field,value",[("max_drive_minutes",-1),("max_walk_distance_m",-1),("walking_speed_mps",0),("setup_minutes",-3)])
def test_travel_schema(now,field,value):
    with pytest.raises(ValidationError): TravelConstraints(earliest_departure_utc=now,**{field:value})


@pytest.mark.parametrize("field,value",[("humidity_pct",101),("cloud_cover_pct",-1),("wind_speed_mps",-1),("seeing_arcsec",0)])
def test_weather_physics(site,window,evidence,field,value):
    with pytest.raises(ValidationError): WeatherSnapshot(site_id=site.id,interval=window,provenance=evidence,**{field:value})


def test_timewindow_invalid():
    with pytest.raises(ValidationError): TimeWindow(start_utc="2025-01-02T00:00Z",end_utc="2025-01-01T23:00Z")


def test_origin_candidate_zero_journey(request_data):
    req=request_data.model_copy(update={"candidates":[],"include_origin":True})
    geo=GeographyEngine().candidates(req)
    assert len(geo.sites)==1 and geo.sites[0].site.id=="origin"
    assert geo.sites[0].site.route.outbound_minutes==0 and geo.sites[0].feasible


def remote(request_data,site,evidence,**kwargs):
    route=RouteEstimate(status="AVAILABLE",outbound_minutes=10,return_minutes=20,outbound_distance_km=8,
        return_distance_km=12,walking_distance_m=120,provenance=evidence)
    return request_data.model_copy(update={"candidates":[site.model_copy(update={"latitude":37,"route":route,**kwargs})]})


def test_missing_route_distinct_from_zero(request_data,site,evidence):
    req=request_data.model_copy(update={"candidates":[site.model_copy(update={"latitude":37})]})
    assert GeographyEngine().candidates(req).sites[0].hard_failures==["ROUTE_UNAVAILABLE"]
    req=remote(request_data,site,evidence)
    zero=req.candidates[0].route.model_copy(update={"outbound_minutes":0,"return_minutes":0})
    req=req.model_copy(update={"candidates":[req.candidates[0].model_copy(update={"route":zero})]})
    assert GeographyEngine().candidates(req).sites[0].feasible


@pytest.mark.parametrize("status",["PRIVATE","CLOSED"])
def test_closed_sites(request_data,site,evidence,status):
    req=remote(request_data,site,evidence,access_status=status)
    result=GeographyEngine().candidates(req).sites[0]
    assert not result.feasible and "SITE_"+status in result.hard_failures


def test_unknown_access_and_terrain(request_data,site,evidence):
    req=remote(request_data,site,evidence,access_status="UNKNOWN",elevation_m=None,horizon=None)
    result=GeographyEngine().candidates(req).sites[0]
    assert result.provisional and result.site.elevation_m is None
    assert "ELEVATION_UNKNOWN" in result.site.quality_flags
    assert "HORIZON_UNKNOWN_GEOMETRIC_ONLY" in result.site.quality_flags


@pytest.mark.parametrize("field,value,reason",[("max_drive_minutes",15,"MAX_DRIVE_MINUTES"),("max_drive_distance_km",10,"MAX_DRIVE_DISTANCE"),("max_walk_distance_m",100,"MAX_WALK_DISTANCE")])
def test_custom_limits_both_route_legs(request_data,site,evidence,field,value,reason):
    req=remote(request_data,site,evidence)
    req=req.model_copy(update={"travel":req.travel.model_copy(update={field:value})})
    assert reason in GeographyEngine().candidates(req).sites[0].hard_failures


def test_full_journey_deadline_setup_walk_and_packing(request_data,site,evidence):
    req=remote(request_data,site,evidence)
    travel=req.travel.model_copy(update={"setup_minutes":15,"packing_minutes":10,"travel_buffer_minutes":5,
        "walking_speed_mps":1,"return_by_utc":req.available_windows[0].end_utc})
    result=GeographyEngine().candidates(req.model_copy(update={"travel":travel})).sites[0]
    assert result.return_duration_minutes==37 # packing10 + walk2 + directed return20 + buffer5
    assert result.ready_utc==travel.earliest_departure_utc+timedelta(minutes=32)
    assert result.available_windows[0].end_utc==travel.return_by_utc-timedelta(minutes=37)


def test_impossible_total_trip_and_opening(request_data,site,evidence):
    req=remote(request_data,site,evidence)
    req=req.model_copy(update={"travel":req.travel.model_copy(update={"max_total_trip_minutes":5})})
    assert not GeographyEngine().candidates(req).sites[0].feasible
    req=request_data.model_copy(update={"candidates":[site.model_copy(update={"opening_windows":[]})]})
    assert not GeographyEngine().candidates(req).sites[0].feasible


def test_discovery_fixed_site_and_dates(request_data,site,evidence):
    discovered=site.model_copy(update={"id":"curated"})
    req=request_data.model_copy(update={"fixed_site_id":"test"})
    result=GeographyEngine(discovery=CuratedSites([discovered])).candidates(req)
    assert {x.site.id for x in result.sites}=={"test"}
    result=GeographyEngine(discovery=CuratedSites([discovered])).candidates(request_data)
    assert {x.site.id for x in result.sites}=={"test","curated"}
    later=TimeWindow(start_utc=req.available_windows[0].start_utc+timedelta(days=1),end_utc=req.available_windows[0].end_utc+timedelta(days=1))
    req=req.model_copy(update={"available_windows":[*req.available_windows,later]})
    result=GeographyEngine().candidates(req)
    assert len(result.sites)==2 and result.sites[1].departure_utc.date()>result.sites[0].departure_utc.date()


def test_geographic_edges():
    assert great_circle_km(0,179.9,0,-179.9)==pytest.approx(22.239,abs=.01)
    assert great_circle_km(90,0,90,180)==pytest.approx(0,abs=1e-6)


def test_ors_unavailable_no_key(request_data,site,now):
    result=OpenRouteService(api_key="").route(request_data.origin,site,request_data.travel,now)
    assert result.status=="ROUTE_UNAVAILABLE" and result.outbound_minutes is None


def test_ors_failure_and_directed_contract(request_data,site,now):
    import requests
    class Failed:
        def post(self,*a,**k): raise requests.ConnectionError("offline")
    assert OpenRouteService(api_key="not-real",session=Failed()).route(request_data.origin,site,request_data.travel,now).status=="ROUTE_UNAVAILABLE"
    class Good:
        def __init__(self): self.n=0
        def post(self,*a,**k):
            self.n+=1; n=self.n
            class Response:
                def raise_for_status(self): pass
                def json(self): return {"routes":[{"summary":{"distance":n*1000,"duration":n*600}}]}
            return Response()
    result=OpenRouteService(api_key="not-real",session=Good()).route(request_data.origin,site,request_data.travel,now)
    assert (result.outbound_minutes,result.return_minutes,result.return_distance_km)==(10,20,2)
