"""Actual directed openrouteservice routes; never convert great-circle distance to time."""
import os
import requests
from ..contracts import RouteEstimate, QualityFlag
from ..adapters.providers.local import provenance


class OpenRouteService:
    def __init__(self,api_key=None,session=None):
        self.api_key=api_key if api_key is not None else os.environ.get("ORS_API_KEY")
        self.session=session or requests.Session()
        self.cache={}

    def route(self,origin,site,travel,as_of_utc):
        if not self.api_key or site.walk_distance_m is None:
            return RouteEstimate(status="ROUTE_UNAVAILABLE",provenance=provenance(
                "openrouteservice","API key or verified final walking distance missing",as_of_utc,QualityFlag.UNAVAILABLE))
        access=site.access_point or site
        key=(origin.latitude,origin.longitude,access.latitude,access.longitude,travel.travel_mode,site.walk_distance_m,as_of_utc.date())
        if key in self.cache: return self.cache[key]
        summaries=[]
        try:
            for a,b in [(origin,access),(access,origin)]:
                response=self.session.post(f"https://api.openrouteservice.org/v2/directions/{travel.travel_mode}/json",
                    headers={"Authorization":self.api_key},json={"coordinates":[[a.longitude,a.latitude],[b.longitude,b.latitude]]},timeout=20)
                response.raise_for_status()
                summaries.append(response.json()["routes"][0]["summary"])
            result=RouteEstimate(status="AVAILABLE",outbound_distance_km=summaries[0]["distance"]/1000,
                outbound_minutes=summaries[0]["duration"]/60,return_distance_km=summaries[1]["distance"]/1000,
                return_minutes=summaries[1]["duration"]/60,walking_distance_m=site.walk_distance_m,
                provenance=provenance("openrouteservice directions","directed route; no live traffic guarantee",as_of_utc,
                QualityFlag.PARTIAL,units={"distance":"km","duration":"min","final_walk":"m"},version="v2"))
        except (requests.RequestException,KeyError,ValueError,IndexError):
            result=RouteEstimate(status="ROUTE_UNAVAILABLE",provenance=provenance("openrouteservice",
                "provider failure; no route substituted",as_of_utc,QualityFlag.UNAVAILABLE))
        self.cache[key]=result
        return result
