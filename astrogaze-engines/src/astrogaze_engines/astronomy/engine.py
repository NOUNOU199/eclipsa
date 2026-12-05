"""Vectorized vacuum topocentric astronomy, offline Astropy builtin ephemerides."""
from datetime import timedelta
from zoneinfo import ZoneInfo
import numpy as np
import astropy.units as u
from astropy.coordinates import AltAz, EarthLocation, SkyCoord, TETE, get_body
from astropy.time import Time
from astropy.utils import iers
from ..contracts import *

iers.conf.auto_download = False
iers.conf.auto_max_age = None

DEEP = {TargetCategory.GALAXY,TargetCategory.NEBULA,TargetCategory.GLOBULAR_CLUSTER,TargetCategory.COMET}
EVENTS = {TargetCategory.SOLAR_ECLIPSE,TargetCategory.LUNAR_ECLIPSE,TargetCategory.OCCULTATION,
          TargetCategory.TRANSIT,TargetCategory.METEOR_SHOWER,TargetCategory.EVENT}
MOVING = {TargetCategory.SUN,TargetCategory.MOON,TargetCategory.PLANET,TargetCategory.MINOR_PLANET,TargetCategory.COMET}


def grid(window, seconds):
    count=int((window.end_utc-window.start_utc).total_seconds()//seconds)
    times=[window.start_utc+timedelta(seconds=i*seconds) for i in range(count+1)]
    if times[-1] != window.end_utc:
        times.append(window.end_utc)
    return times


def horizon_elevation(profile, azimuths):
    if profile is None or not profile.points:
        return np.zeros_like(azimuths,dtype=float)
    points=sorted(profile.points,key=lambda p:p.azimuth_deg)
    return np.interp(azimuths,[p.azimuth_deg for p in points],[p.elevation_deg for p in points],period=360)


def solar_safe(target,equipment):
    hazard = target.solar_hazard or target.category in {TargetCategory.SUN,TargetCategory.SOLAR_ECLIPSE} or target.body_name == "sun"
    return not hazard or (equipment.solar_protection_certified is True and equipment.solar_protection_instrument_compatible is True)


def limits(target):
    sun = target.max_sun_altitude_deg
    if sun is None:
        sun = (90 if target.category in {TargetCategory.SUN,TargetCategory.SOLAR_ECLIPSE} else
               0 if target.category in {TargetCategory.MOON,TargetCategory.PLANET,TargetCategory.LUNAR_ECLIPSE} else
               -18 if target.category in DEEP | {TargetCategory.METEOR_SHOWER} else -12)
    separation = target.min_moon_separation_deg
    if separation is None:
        separation = 30 if target.category in DEEP else 20 if target.category == TargetCategory.METEOR_SHOWER else 0
    return sun,separation


def windows_from_flags(times, flags):
    """Conservative windows: both endpoints must be sampled valid."""
    intervals=[]
    start=None
    for i,ok in enumerate(flags):
        if ok and start is None:
            start=times[i]
        if start is not None and (not ok or i==len(times)-1):
            end=times[i-1] if not ok else times[i]
            if end>start:
                intervals.append(TimeWindow(start_utc=start,end_utc=end))
            start=None
    return intervals


class AstronomyEngine:
    version="astronomy-0.1"

    def __init__(self):
        self._environment_cache={}

    def _environment(self,site,times):
        key=(site.latitude,site.longitude,site.elevation_m,tuple(times))
        if key in self._environment_cache:
            return self._environment_cache[key]
        t=Time(times)
        location=EarthLocation.from_geodetic(site.longitude*u.deg,site.latitude*u.deg,(site.elevation_m or 0)*u.m)
        frame=AltAz(obstime=t,location=location,pressure=0*u.hPa)
        sun=get_body("sun",t,location,ephemeris="builtin")
        moon=get_body("moon",t,location,ephemeris="builtin")
        sun_horizontal=sun.transform_to(frame)
        moon_horizontal=moon.transform_to(frame)
        # Geocentric phase angle at the Moon (not simply illuminated ecliptic longitude).
        sg=get_body("sun",t,ephemeris="builtin")
        mg=get_body("moon",t,ephemeris="builtin")
        elong=sg.separation(mg).rad
        phase=np.arctan2(sg.distance.to_value(u.au)*np.sin(elong),mg.distance.to_value(u.au)-sg.distance.to_value(u.au)*np.cos(elong))
        illumination=(1+np.cos(phase))/2
        value=(t,location,frame,sun,moon,sun_horizontal,moon_horizontal,illumination)
        if len(self._environment_cache)>=64:
            self._environment_cache.pop(next(iter(self._environment_cache)))
        self._environment_cache[key]=value
        return value

    def _target_coordinate(self,site,target,t,location,times):
        body=target.body_name or (target.category.value if target.category in {TargetCategory.SUN,TargetCategory.MOON} else None)
        if body:
            if body.lower() not in {"sun","moon","mercury","venus","mars","jupiter","saturn","uranus","neptune"}:
                raise LookupError("Body requires an external ephemeris provider")
            return get_body(body.lower(),t,location,ephemeris="builtin")
        if target.ephemeris:
            if target.ephemeris_site_id != site.id:
                raise LookupError("Topocentric ephemeris belongs to another site")
            sample_times=np.array([p.time_utc.timestamp() for p in target.ephemeris])
            seconds=np.array([x.timestamp() for x in times])
            if seconds.min()<sample_times.min() or seconds.max()>sample_times.max():
                raise LookupError("No ephemeris extrapolation is permitted")
            ra=np.unwrap(np.radians([p.ra_deg for p in target.ephemeris]))
            return SkyCoord(ra=np.degrees(np.interp(seconds,sample_times,ra))%360*u.deg,
                            dec=np.interp(seconds,sample_times,[p.dec_deg for p in target.ephemeris])*u.deg,
                            frame=TETE(obstime=t,location=location))
        if target.category in MOVING:
            raise LookupError("Time-dependent moving-body ephemeris unavailable")
        if target.ra_deg is None:
            raise LookupError("Catalogue coordinates unavailable")
        return SkyCoord(ra=target.ra_deg*u.deg,dec=target.dec_deg*u.deg,frame="icrs")

    def evaluate_points(self,site,target,times,equipment):
        t,location,frame,sun,moon,sh,mh,illum=self._environment(site,times)
        coord=self._target_coordinate(site,target,t,location,times)
        horizontal=coord.transform_to(frame)
        apparent=coord.transform_to(TETE(obstime=t,location=location))
        ra=np.broadcast_to(apparent.ra.deg,(len(times),))
        dec=np.broadcast_to(apparent.dec.deg,(len(times),))
        altitude=np.broadcast_to(horizontal.alt.deg,(len(times),))
        azimuth=np.broadcast_to(horizontal.az.deg,(len(times),))
        separation=horizontal.separation(mh).deg
        horizon=horizon_elevation(site.horizon,azimuth)
        ha=(t.sidereal_time("apparent",longitude=site.longitude*u.deg).deg-ra+180)%360-180
        sun_limit,moon_limit=limits(target)
        points=[]
        for i,instant in enumerate(times):
            reasons=[]
            if not solar_safe(target,equipment): reasons.append("SOLAR_PROTECTION_REQUIRED")
            if altitude[i]<target.min_altitude_deg: reasons.append("BELOW_MIN_ALTITUDE")
            if altitude[i]<=horizon[i]: reasons.append("LOCAL_HORIZON_BLOCKED")
            if sh.alt.deg[i]>sun_limit: reasons.append("TWILIGHT_TOO_BRIGHT")
            if mh.alt.deg[i]>0 and separation[i]<moon_limit: reasons.append("MOON_INTERFERENCE")
            if target.category in EVENTS:
                if not target.event_windows: reasons.append("EVENT_WINDOW_UNAVAILABLE")
                elif not any(w.start_utc<=instant<=w.end_utc for w in target.event_windows): reasons.append("OUTSIDE_EVENT_WINDOW")
                if target.event_site_ids and site.id not in target.event_site_ids: reasons.append("EVENT_NOT_VISIBLE_AT_SITE")
            points.append(AstronomyPoint(time_utc=instant,local_time=instant.astimezone(ZoneInfo(site.timezone)).isoformat(),
                ra_deg=float(ra[i]%360),dec_deg=float(dec[i]),altitude_deg=float(altitude[i]),azimuth_deg=float(azimuth[i]%360),
                hour_angle_deg=float(ha[i]),sun_altitude_deg=float(sh.alt.deg[i]),moon_altitude_deg=float(mh.alt.deg[i]),
                moon_azimuth_deg=float(mh.az.deg[i]%360),moon_illumination=float(illum[i]),
                moon_separation_deg=float(separation[i]),horizon_elevation_deg=float(horizon[i]),visible=not reasons,reasons=reasons))
        return points

    def calculate(self,site,target,window,equipment,created_at_utc,step_minutes=5,boundary_check_seconds=30):
        provenance=EvidenceProvenance(source="Astropy builtin solar-system ephemerides; supplied catalogue coordinates",
            method="vacuum topocentric AltAz; TETE equatorial coordinates; UTC input, Astropy TT/UT1 transforms",
            retrieved_at_utc=created_at_utc,valid_from_utc=window.start_utc,valid_to_utc=window.end_utc,
            units={"angles":"deg","time":"UTC","illumination":"fraction"},quality=QualityFlag.PARTIAL,version=self.version,
            limitations=["No refraction; bundled IERS Earth-orientation data; no live downloads", "Fixed coordinates omit proper motion unless provider updates them", "Events require supplied sourced windows; no eclipse contacts predicted", "Ephemeris tables: topocentric TETE interpolation, not orbit propagation"])
        flags=["VACUUM_NO_REFRACTION","BUNDLED_IERS","SAMPLED_VISIBILITY"]
        horizon="Supplied circular interpolated directional skyline" if site.horizon and site.horizon.points else "Geometric 0-degree horizon; real local obstruction data UNKNOWN"
        if site.elevation_m is None: flags.append("ELEVATION_UNKNOWN_ASSUMED_0_M_FOR_GEOMETRY")
        if not site.horizon or not site.horizon.points: flags.append("LOCAL_OBSTRUCTIONS_UNKNOWN")
        common=dict(site_id=site.id,target_id=target.id,interval=window,provenance=provenance,
            input_provenance=[target.provenance,site.provenance,*([site.horizon.provenance] if site.horizon else [])],
            horizon_assessment=horizon,quality_flags=flags)
        if not solar_safe(target,equipment):
            return AstronomyResult(**common,capability="SOLAR_BLOCKED")
        if target.category in EVENTS and not target.event_windows:
            return AstronomyResult(**common,capability="BLOCKED_BY_DATA")
        if target.category in {TargetCategory.SOLAR_ECLIPSE,TargetCategory.OCCULTATION,TargetCategory.TRANSIT} and not target.event_site_ids:
            flags.append("LOCAL_EVENT_FOOTPRINT_UNAVAILABLE")
            return AstronomyResult(**common,capability="BLOCKED_BY_DATA")
        times=grid(window,min(step_minutes*60,boundary_check_seconds))
        try:
            points=self.evaluate_points(site,target,times,equipment)
        except (LookupError,ValueError) as exc:
            flags.append(str(exc))
            return AstronomyResult(**common,capability="BLOCKED_BY_PROVIDER")
        # Crossings are linearly interpolated within the fine grid, not true refraction-aware rise/set.
        rises,sets,transits=[],[],[]
        for a,b in zip(points,points[1:]):
            for va,vb,out in [(a.altitude_deg,b.altitude_deg,rises if b.altitude_deg>a.altitude_deg else sets),
                              (a.hour_angle_deg,b.hour_angle_deg,transits)]:
                if va<=0<vb or va>=0>vb:
                    if out is transits and (vb<va or abs(vb-va)>180): continue
                    fraction=-va/(vb-va)
                    out.append(a.time_utc+(b.time_utc-a.time_utc)*fraction)
        twilight={name:windows_from_flags(times,[p.sun_altitude_deg<=level for p in points]) for name,level in
                  [("civil_or_darker",-6),("nautical_or_darker",-12),("astronomical_night",-18)]}
        return AstronomyResult(**common,capability="AVAILABLE",points=points,rise_utc=rises,set_utc=sets,transit_utc=transits,
            visibility_windows=windows_from_flags(times,[p.visible for p in points]),twilight=twilight)
