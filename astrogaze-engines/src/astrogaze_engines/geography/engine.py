"""Candidate discovery and complete journey feasibility, without astronomical ranking."""
from datetime import timedelta
import math
from ..contracts import *
from ..adapters.providers.local import SuppliedRouting, CuratedSites, UnknownElevation, SuppliedHorizon, provenance


def great_circle_km(lat1,lon1,lat2,lon2):
    a,b=math.radians(lat1),math.radians(lat2)
    h=math.sin((b-a)/2)**2+math.cos(a)*math.cos(b)*math.sin(math.radians(lon2-lon1)/2)**2
    return 6371.0088*2*math.asin(math.sqrt(min(1,max(0,h))))


class GeographyEngine:
    version="geography-0.1"

    def __init__(self,routing=None,discovery=None,elevation=None,horizon=None):
        self.routing=routing or SuppliedRouting()
        self.discovery=discovery or CuratedSites()
        self.elevation=elevation or UnknownElevation()
        self.horizon=horizon or SuppliedHorizon()

    def candidates(self,request):
        flags=[]
        sites=list(request.candidates)
        try: sites+=self.discovery.discover(request)
        except (OSError,ValueError,RuntimeError): flags.append("SITE_PROVIDER_UNAVAILABLE")
        if not sites: flags.append("NO_VERIFIED_SITE_CATALOGUE; user locations/origin only")
        if request.include_origin and request.origin.observing_possible:
            origin=request.origin.model_dump()
            sites.append(SiteCandidate(**origin,id="origin",name="Current location",walk_distance_m=0,
                access_status=request.origin.observing_access,
                provenance=provenance("User origin","user supplied location; access retained",request.created_at_utc)))
        unique={}
        for s in sites:
            if s.id in unique and s != unique[s.id]: raise ValueError("Conflicting duplicate candidate IDs")
            unique[s.id]=s
        results=[]
        for site in sorted(unique.values(),key=lambda s:s.id):
            if request.fixed_site_id and site.id!=request.fixed_site_id: continue
            update={}
            if site.elevation_m is None or site.slope_deg is None:
                try:
                    terrain=self.elevation.terrain(site,request.created_at_utc)
                    update={"elevation_m":site.elevation_m if site.elevation_m is not None else terrain['elevation_m'],
                            "slope_deg":site.slope_deg if site.slope_deg is not None else terrain['slope_deg'],
                            "terrain_provenance":terrain['provenance']}
                except (OSError,ValueError): flags.append("ELEVATION_PROVIDER_UNAVAILABLE")
            if site.horizon is None:
                try: update['horizon']=self.horizon.profile(site)
                except (OSError,RuntimeError,ValueError):
                    update['horizon']=None
                    flags.append("HORIZON_PROVIDER_UNAVAILABLE")
            site=SiteCandidate.model_validate({**site.model_dump(),**update})
            at_origin=great_circle_km(request.origin.latitude,request.origin.longitude,site.latitude,site.longitude)<1e-8
            if at_origin:
                route=RouteEstimate(status="AVAILABLE",outbound_distance_km=0,outbound_minutes=0,return_distance_km=0,
                    return_minutes=0,walking_distance_m=0,provenance=provenance("Coincident origin/site","already at site",request.created_at_utc,QualityFlag.VALID))
            else:
                try: route=site.route or self.routing.route(request.origin,site,request.travel,request.created_at_utc)
                except (OSError,RuntimeError,ValueError):
                    route=RouteEstimate(status="ROUTE_UNAVAILABLE",provenance=provenance("Routing provider failed",
                        "no travel estimate substituted",request.created_at_utc,QualityFlag.UNAVAILABLE))
            site=site.model_copy(update={"route":route,"quality_flags":[*site.quality_flags,
                *([] if site.horizon and site.horizon.points else ["HORIZON_UNKNOWN_GEOMETRIC_ONLY"]),
                *([] if site.elevation_m is not None else ["ELEVATION_UNKNOWN"]),
                *([] if site.slope_deg is not None else ["TERRAIN_UNKNOWN"])]})
            if not at_origin and site.access_point is None:
                site=site.model_copy(update={"quality_flags":[*site.quality_flags,"PARKING_ACCESS_POINT_NOT_DISTINGUISHED"]})
            for window in sorted(request.available_windows,key=lambda w:w.start_utc):
                results.append(self._journey(request,site,window,at_origin))
        if request.fixed_site_id and not results: flags.append("FIXED_SITE_UNAVAILABLE")
        return GeographicCandidates(sites=results,quality_flags=flags)

    def _journey(self,request,site,window,at_origin):
        constraints=request.travel; route=site.route
        failed=[]
        if site.access_status in {"PRIVATE","CLOSED"}: failed.append("SITE_"+site.access_status)
        if route.status!="AVAILABLE": failed.append("ROUTE_UNAVAILABLE")
        if failed:
            return GeographicSite(site=site,feasible=False,hard_failures=failed,provisional=site.access_status=="UNKNOWN")
        if constraints.max_drive_minutes is not None and max(route.outbound_minutes,route.return_minutes)>constraints.max_drive_minutes:
            failed.append("MAX_DRIVE_MINUTES")
        if constraints.max_drive_distance_km is not None and max(route.outbound_distance_km,route.return_distance_km)>constraints.max_drive_distance_km:
            failed.append("MAX_DRIVE_DISTANCE")
        if constraints.max_walk_distance_m is not None and route.walking_distance_m>constraints.max_walk_distance_m:
            failed.append("MAX_WALK_DISTANCE")
        walk=route.walking_distance_m/constraints.walking_speed_mps/60
        buffer=0 if at_origin else constraints.travel_buffer_minutes
        setup=max(constraints.setup_minutes,request.equipment.setup_minutes)+request.observer.dark_adaptation_minutes
        packing=max(constraints.packing_minutes,request.equipment.packing_minutes)
        outbound=route.outbound_minutes+buffer+walk
        return_duration=packing+walk+route.return_minutes+buffer
        departure=max(constraints.earliest_departure_utc,window.start_utc-timedelta(minutes=outbound+setup))
        arrival=departure+timedelta(minutes=outbound)
        ready=arrival+timedelta(minutes=setup)
        start=max(ready,window.start_utc); end=window.end_utc
        if constraints.latest_observation_finish_utc: end=min(end,constraints.latest_observation_finish_utc)
        if constraints.return_by_utc: end=min(end,constraints.return_by_utc-timedelta(minutes=return_duration))
        if constraints.max_total_trip_minutes is not None:
            end=min(end,departure+timedelta(minutes=constraints.max_total_trip_minutes-return_duration))
        available=[]
        opening=site.opening_windows if site.opening_windows is not None else [None]
        for opened in opening:
            # Access must also be open during setup, packing and the last walk to/from the site.
            s=max(start,opened.start_utc+timedelta(minutes=setup)) if opened else start
            e=min(end,opened.end_utc-timedelta(minutes=packing+walk)) if opened else end
            if e>s: available.append(TimeWindow(start_utc=s,end_utc=e))
        if not available: failed.append("NO_OBSERVING_WINDOW_OR_RETURN_DEADLINE")
        provisional=(site.access_status=="UNKNOWN" or site.opening_windows is None
                     or site.provenance.quality!=QualityFlag.VALID
                     or route.provenance.quality in {QualityFlag.UNKNOWN,QualityFlag.UNAVAILABLE,QualityFlag.STALE,QualityFlag.OUT_OF_DOMAIN})
        return GeographicSite(site=site,feasible=not failed,hard_failures=failed,available_windows=available,
            departure_utc=departure,arrival_utc=arrival,ready_utc=max(ready,available[0].start_utc) if available else ready,latest_finish_utc=end,
            return_duration_minutes=return_duration,provisional=provisional)
