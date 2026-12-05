"""Provider protocols. Unavailable implementations retain explicit quality statuses."""
from typing import Protocol
from ...contracts import *


class AstronomyCatalogue(Protocol):
    def resolve(self,identifier: str) -> TargetDefinition | None: ...


class SolarSystemEphemerides(Protocol):
    def resolve(self,identifier: str,site: SiteCandidate,window: TimeWindow) -> TargetDefinition | None: ...


class WeatherProvider(Protocol):
    def snapshots(self,site: SiteCandidate,window: TimeWindow) -> list[WeatherSnapshot]: ...


class DarknessProvider(Protocol):
    def estimate(self,site: SiteCandidate,window: TimeWindow,as_of_utc) -> DarknessEstimate: ...


class SiteDiscoveryProvider(Protocol):
    def discover(self,request: PlanRequest) -> list[SiteCandidate]: ...


class RoutingProvider(Protocol):
    def route(self,origin: Origin,site: SiteCandidate,travel: TravelConstraints,as_of_utc) -> RouteEstimate: ...


class ElevationProvider(Protocol):
    def terrain(self,site: SiteCandidate,as_of_utc) -> dict: ...


class HorizonProvider(Protocol):
    def profile(self,site: SiteCandidate) -> HorizonProfile | None: ...
