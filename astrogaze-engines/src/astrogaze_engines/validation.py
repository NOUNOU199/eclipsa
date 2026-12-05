"""Independent offline reference: Skyfield with packaged JPL DE421 vs Astropy builtin."""
from datetime import datetime,timedelta,timezone
from pathlib import Path
import json
import math
from .contracts import *
from .astronomy import AstronomyEngine
from .adapters.providers.local import provenance
from .scenario import write_json

PROJECT=Path(__file__).resolve().parents[2]


def run_reference_validation(output=None):
    from skyfield.api import load,load_file,wgs84,Star
    from skyfield import almanac
    from skyfield_data import get_skyfield_data_path
    path=Path(get_skyfield_data_path())/'de421.bsp'
    eph=load_file(str(path)); ts=load.timescale(builtin=True)
    engine=AstronomyEngine()
    equipment=EquipmentProfile(instrument_type="telescope",solar_protection_certified=True,solar_protection_instrument_compatible=True)
    now=datetime(2026,12,5,tzinfo=timezone.utc)
    cases=[(36.7,3.0,'2025-03-20T12:00:00+00:00'),(70,20,'2025-06-21T00:00:00+00:00'),
           (-35,150,'2025-12-21T12:00:00+00:00'),(0,0,'2025-09-22T18:00:00+00:00')]
    results=[]
    for latitude,longitude,when in cases:
        instant=datetime.fromisoformat(when)
        site=SiteCandidate(id="reference",name="Calculation coordinate",latitude=latitude,longitude=longitude,elevation_m=0,
            provenance=provenance("Reference calculation site","coordinate only",now))
        observer=eph['earth']+wgs84.latlon(latitude,longitude,elevation_m=0)
        time=ts.from_datetime(instant)
        for name in ['sun','moon','mars','fixed_star']:
            target=TargetDefinition(id=name,name=name,category="star" if name=='fixed_star' else 'sun' if name=='sun' else 'moon' if name=='moon' else 'planet',
                ra_deg=120 if name=='fixed_star' else None,dec_deg=20 if name=='fixed_star' else None,
                body_name=name if name!='fixed_star' else None,provenance=provenance("Skyfield DE421 comparison","reference",now))
            body=Star(ra_hours=8,dec_degrees=20) if name=='fixed_star' else eph[name if name in {'sun','moon'} else name+' barycenter']
            apparent=observer.at(time).observe(body).apparent()
            alt,az,_=apparent.altaz(temperature_C=None)
            point=engine.evaluate_points(site,target,[instant],equipment)[0]
            a,b=math.radians(point.altitude_deg),math.radians(alt.degrees)
            dot=math.sin(a)*math.sin(b)+math.cos(a)*math.cos(b)*math.cos(math.radians(point.azimuth_deg-az.degrees))
            error=math.degrees(math.acos(max(-1,min(1,dot))))*3600
            reference_illumination=float(almanac.fraction_illuminated(eph,'moon',time))
            results.append(dict(body=name,latitude=latitude,longitude=longitude,time_utc=when,
                engine_altitude_deg=point.altitude_deg,engine_azimuth_deg=point.azimuth_deg,
                reference_altitude_deg=float(alt.degrees),reference_azimuth_deg=float(az.degrees),angular_error_arcsec=error,
                moon_illumination_error=abs(point.moon_illumination-reference_illumination)))
    maximum=max(r['angular_error_arcsec'] for r in results)
    # Broad documented acceptance tolerance for low-precision builtin ephemerides; report actual error.
    tolerance_arcsec=180
    if maximum>tolerance_arcsec: raise AssertionError(f"Position discrepancy {maximum} exceeds {tolerance_arcsec} arcsec")
    # Independent geometric rise/set for a fixed ICRS star over a full day.
    site=SiteCandidate(id='rise',name='reference',latitude=36.7,longitude=3,elevation_m=0,provenance=provenance('reference','geometry',now))
    start=datetime(2025,9,20,tzinfo=timezone.utc)
    window=TimeWindow(start_utc=start,end_utc=start+timedelta(days=1))
    target=TargetDefinition(id='rise-star',name='fixed',category='star',ra_deg=120,dec_deg=20,provenance=provenance('reference','fixed ICRS',now))
    actual=engine.calculate(site,target,window,equipment,now,boundary_check_seconds=30)
    function=almanac.risings_and_settings(eph,Star(ra_hours=8,dec_degrees=20),wgs84.latlon(36.7,3),horizon_degrees=0,radius_degrees=0)
    event_times,event_states=almanac.find_discrete(ts.from_datetime(start),ts.from_datetime(window.end_utc),function)
    crossing_errors=[]
    for time,state in zip(event_times,event_states):
        matches=actual.rise_utc if state else actual.set_utc
        crossing_errors.append(min(abs((time.utc_datetime()-x).total_seconds()) for x in matches))
    if not crossing_errors or max(crossing_errors)>60: raise AssertionError("Rise/set reference difference exceeds 60 seconds")
    summary={'reference':'Skyfield + JPL DE421 packaged by skyfield-data; no network',
        'frames':'Same geodetic WGS84 site, UTC instant converted internally to TT/UT1; topocentric apparent vacuum AltAz; no refraction or solar/lunar radius',
        'cases':results,'maximum_angular_error_arcsec':maximum,'acceptance_tolerance_arcsec':tolerance_arcsec,
        'rise_set_error_seconds':crossing_errors,'rise_set_tolerance_seconds':60,
        'maximum_moon_illumination_fraction_error':max(r['moon_illumination_error'] for r in results),
        'limitations':['Limited reference dates and coordinates; does not establish universal scientific accuracy',
            'Astropy builtin planetary theory differs from JPL numerical ephemerides; bundled Earth orientation/time tables may differ',
            'No refraction, skyline, weather forecast or event-contact accuracy claim']}
    write_json(output or PROJECT/'reports/astronomy_reference_validation.json',summary)
    print(json.dumps({k:v for k,v in summary.items() if k!='cases'},indent=2))
    return summary
