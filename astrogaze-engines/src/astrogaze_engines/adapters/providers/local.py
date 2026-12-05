"""Explicit supplied-evidence and missing-provider implementations; no invented fallbacks."""
import json
from pathlib import Path
from ...contracts import *


def provenance(source,method,as_of_utc,quality=QualityFlag.UNKNOWN,**kwargs):
    return EvidenceProvenance(source=source,method=method,retrieved_at_utc=as_of_utc,quality=quality,**kwargs)


class SuppliedWeather:
    def __init__(self,snapshots=()): self.records=list(snapshots)
    def snapshots(self,site,window):
        return [s for s in self.records if s.site_id==site.id and s.interval.start_utc<window.end_utc and s.interval.end_utc>window.start_utc]


class SuppliedDarkness:
    def __init__(self,estimates=()): self.estimates={x.site_id:x for x in estimates}
    def estimate(self,site,window,as_of_utc):
        return self.estimates.get(site.id) or DarknessEstimate(site_id=site.id,
            provenance=provenance("No compatible darkness evidence","UNKNOWN",as_of_utc))


class SuppliedRouting:
    def __init__(self,routes=None): self.routes=routes or {}
    def route(self,origin,site,travel,as_of_utc):
        return self.routes.get(site.id) or RouteEstimate(status="ROUTE_UNAVAILABLE",
            provenance=provenance("No route provider","UNKNOWN",as_of_utc,QualityFlag.UNAVAILABLE))


class CuratedSites:
    def __init__(self,sites=()): self.sites=list(sites)
    def discover(self,request): return list(self.sites)


class OSMGeoJSONSites:
    """Consume an explicitly exported OSM GeoJSON; OSM tags do not verify astronomy access."""
    def __init__(self,path,retrieved_at_utc):
        self.path=Path(path); self.retrieved_at_utc=retrieved_at_utc
    def discover(self,request):
        payload=json.loads(self.path.read_text(encoding="utf-8"))
        result=[]
        for feature in payload["features"]:
            if feature["geometry"]["type"]!="Point": continue
            lon,lat,*_=feature["geometry"]["coordinates"]
            tags=feature.get("properties",{})
            access="PRIVATE" if tags.get("access") in {"private","no"} else "UNKNOWN"
            result.append(SiteCandidate(id=f"osm:{feature.get('id',len(result))}",name=tags.get("name","OSM candidate"),
                latitude=lat,longitude=lon,access_status=access,provenance=provenance(str(self.path),
                "OSM supplied GeoJSON, ODbL attribution required",self.retrieved_at_utc,QualityFlag.PARTIAL),
                quality_flags=["OSM_ACCESS_NOT_VERIFIED","PARKING_AND_FINAL_WALK_UNKNOWN"]))
        return result


class SuppliedHorizon:
    def profile(self,site): return site.horizon


class UnknownElevation:
    def terrain(self,site,as_of_utc):
        return {"elevation_m":site.elevation_m,"slope_deg":site.slope_deg,
                "provenance":provenance("No terrain raster","UNKNOWN",as_of_utc)}
