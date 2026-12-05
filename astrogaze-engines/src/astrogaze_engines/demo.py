"""Lina acceptance scenario. All site/travel/environment inputs are SYNTHETIC DEMO DATA."""
from datetime import datetime,timedelta,timezone
from pathlib import Path
from .contracts import *
from .scenario import Scenario, write_json
from .astronomy.catalogue import OpenNGCCatalogue
from .adapters.providers.local import SuppliedWeather,SuppliedDarkness,provenance
from .site_selection import SiteSelectionEngine

PROJECT=Path(__file__).resolve().parents[2]


def make_demo():
    created=datetime(2025,9,20,18,tzinfo=timezone.utc)
    start=created+timedelta(hours=2); end=start+timedelta(hours=3)
    window=TimeWindow(start_utc=start,end_utc=end)
    opening=TimeWindow(start_utc=created,end_utc=end+timedelta(hours=2))
    def synthetic(method,units=None):
        return provenance("SYNTHETIC DEMO DATA — not an actual observation/provider",method,created,QualityFlag.PARTIAL,
                          synthetic=True,units=units or {},version="demo-0.1",limitations=["Invented acceptance scenario input; no real-world recommendation"])
    sites=[]
    for identifier,name,lat,lon,minutes,distance,west in [
            ("darker_ridge","Synthetic darker western ridge",36.8,3.4,45,42,80),
            ("nearer_open","Synthetic nearer open skyline",36.72,3.2,20,18,4)]:
        horizon=HorizonProfile(points=[HorizonPoint(azimuth_deg=a,elevation_deg=h) for a,h in
            [(0,4),(90,4),(180,4),(220,west),(270,west),(330,west),(350,4)]],provenance=synthetic("invented directional skyline"),confidence="REPORTED")
        route=RouteEstimate(status="AVAILABLE",outbound_distance_km=distance,outbound_minutes=minutes,
            return_distance_km=distance+1,return_minutes=minutes+2,walking_distance_m=100,
            provenance=synthetic("invented directed route, not a real driving estimate",{"distance":"km","duration":"min","walk":"m"}))
        sites.append(SiteCandidate(id=identifier,name=name,latitude=lat,longitude=lon,elevation_m=300,
            timezone="Africa/Algiers",access_status="OPEN",walk_distance_m=100,opening_windows=[opening],horizon=horizon,
            slope_deg=2,provenance=synthetic("invented candidate site and permission"),route=route))
    catalogue=OpenNGCCatalogue(PROJECT/"scenarios/catalogue_reference.json",created)
    ring=catalogue.resolve("M57"); andromeda=catalogue.resolve("M31")
    if ring is None or andromeda is None: raise RuntimeError("Downloaded real catalogue records missing")
    targets=[TargetRequest(target=ring,duration_minutes=20,priority=10,must_see=True),
             TargetRequest(target=andromeda,duration_minutes=15,priority=4)]
    request=PlanRequest(request_id="lina-synthetic-demo",created_at_utc=created,
        origin=Origin(latitude=36.7,longitude=3.0,timezone="Africa/Algiers",observing_possible=False),
        available_windows=[window],travel=TravelConstraints(earliest_departure_utc=start,max_drive_minutes=60,
            max_drive_distance_km=60,max_walk_distance_m=300,max_total_trip_minutes=240,
            return_by_utc=end+timedelta(hours=1),travel_buffer_minutes=5,setup_minutes=15,packing_minutes=10),
        targets=targets,observer=ObserverProfile(name="Lina — illustrative visual telescope profile",technique="visual_telescope"),
        equipment=EquipmentProfile(instrument_type="telescope",aperture_mm=150,focal_length_mm=750,mount_type="altaz",
            tracking=False,slew_speed_deg_s=3,settling_seconds=30,dew_protection=True,setup_minutes=15,packing_minutes=10),
        candidates=sites,synthetic_demo=True)
    weather=[];darkness=[]
    for site in sites:
        for hour in range(4):
            when=start+timedelta(hours=hour)
            weather.append(WeatherSnapshot(site_id=site.id,interval=TimeWindow(start_utc=when,end_utc=when+timedelta(hours=1)),
                temperature_c=15,dew_point_c=7,humidity_pct=58,cloud_cover_pct=10,precipitation_mm_1h=0,
                wind_speed_mps=2,wind_gust_mps=3,seeing_arcsec=2,transparency_fraction=.8,aerosol_optical_depth=.1,
                provenance=synthetic("invented hourly weather, not a forecast",{"temperature":"°C","wind":"m/s","cloud":"%","precipitation":"mm/1h","seeing":"arcsec","transparency":"fraction","AOD":"dimensionless"})))
        darkness.append(DarknessEstimate(site_id=site.id,brightness_mag_arcsec2=21.7 if site.id=="darker_ridge" else 20.2,
            reference_date="2025-01-01",provenance=synthetic("invented dated baseline darkness",{"brightness":"mag/arcsec²"})))
    return Scenario(label="SYNTHETIC DEMO DATA — real OpenNGC target coordinates and calculated astronomy; invented sites, routes, access, weather and darkness",request=request,weather=weather,darkness=darkness)


def services(scenario):
    return SiteSelectionEngine(weather=SuppliedWeather(scenario.weather),darkness=SuppliedDarkness(scenario.darkness))


def run_demo(output_dir=None):
    output=Path(output_dir or PROJECT/"reports")
    scenario=make_demo()
    write_json(PROJECT/"scenarios/demo_plan.json",scenario)
    engine=services(scenario)
    best=engine.recommend(scenario.request)
    write_json(output/"demo_plan_output.json",best)
    blocked=scenario.request.model_copy(update={"travel":scenario.request.travel.model_copy(update={"max_drive_minutes":0})})
    none=engine.recommend(blocked)
    write_json(output/"demo_no_feasible_output.json",none)
    assert best.selected is not None and best.selected.geography.site.id=="nearer_open", "Acceptance example failed"
    assert none.selected is None
    return best,none
