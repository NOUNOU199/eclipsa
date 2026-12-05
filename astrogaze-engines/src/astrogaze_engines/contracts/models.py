"""Versioned, unit-explicit contracts shared by exactly four decision engines."""
from datetime import datetime, timezone
from enum import StrEnum
from typing import Annotated, Any, Literal
from zoneinfo import ZoneInfo
from pydantic import BaseModel, ConfigDict, Field, AfterValidator, field_validator, model_validator


def utc(value: datetime) -> datetime:
    if value.tzinfo is None or value.utcoffset() is None:
        raise ValueError("An explicit timezone/offset is required; naive times are ambiguous")
    if isinstance(value.tzinfo, ZoneInfo):
        roundtrip = value.astimezone(timezone.utc).astimezone(value.tzinfo)
        if roundtrip.replace(tzinfo=None) != value.replace(tzinfo=None):
            raise ValueError("Nonexistent local wall time")
    return value.astimezone(timezone.utc)


UTCDate = Annotated[datetime, AfterValidator(utc)]
Nonnegative = Annotated[float, Field(ge=0)]
Positive = Annotated[float, Field(gt=0)]
Percent = Annotated[float, Field(ge=0, le=100)]


class Contract(BaseModel):
    model_config = ConfigDict(extra="forbid", allow_inf_nan=False, validate_assignment=True)

    @model_validator(mode="before")
    @classmethod
    def physical_numbers_are_not_booleans(cls,value):
        if isinstance(value,dict):
            for name,item in value.items():
                if isinstance(item,bool) and (name in {"latitude","longitude","priority"} or name.endswith(("_deg","_pct","_mps","_minutes","_seconds","_km","_mm","_m","_c","_arcsec2"))):
                    raise ValueError(f"{name} must be numeric, not boolean")
        return value


class QualityFlag(StrEnum):
    VALID = "VALID"
    PARTIAL = "PARTIAL"
    STALE = "STALE"
    UNKNOWN = "UNKNOWN"
    OUT_OF_DOMAIN = "OUT_OF_DOMAIN"
    UNAVAILABLE = "UNAVAILABLE"
    EXPERIMENTAL = "EXPERIMENTAL"


class EvidenceProvenance(Contract):
    source: str = Field(min_length=1)
    method: str
    issued_at_utc: UTCDate | None = None
    valid_from_utc: UTCDate | None = None
    valid_to_utc: UTCDate | None = None
    retrieved_at_utc: UTCDate | None = None
    units: dict[str, str] = Field(default_factory=dict)
    quality: QualityFlag = QualityFlag.UNKNOWN
    version: str = "unknown"
    synthetic: bool = False
    limitations: list[str] = Field(default_factory=list)

    @model_validator(mode="after")
    def interval(self):
        if self.valid_from_utc and self.valid_to_utc and self.valid_to_utc <= self.valid_from_utc:
            raise ValueError("Evidence interval must have positive duration")
        if self.issued_at_utc and self.retrieved_at_utc and self.issued_at_utc > self.retrieved_at_utc:
            raise ValueError("Evidence cannot be retrieved before issuance")
        return self


class TimeWindow(Contract):
    start_utc: UTCDate
    end_utc: UTCDate

    @model_validator(mode="after")
    def order(self):
        if self.end_utc <= self.start_utc:
            raise ValueError("Time window must have positive duration")
        return self


class Origin(Contract):
    latitude: float = Field(ge=-90, le=90)
    longitude: float = Field(ge=-180, le=180)
    elevation_m: float | None = None
    timezone: str = "UTC"
    observing_possible: bool = True
    observing_access: Literal["OPEN", "CLOSED", "PRIVATE", "UNKNOWN"] = "UNKNOWN"

    @field_validator("timezone")
    @classmethod
    def zone(cls, value):
        try: ZoneInfo(value)
        except (KeyError,ValueError) as error: raise ValueError("Unknown IANA timezone") from error
        return value


class TravelConstraints(Contract):
    """Drive limits apply per leg; total trip includes both legs and observation."""
    max_drive_minutes: Nonnegative | None = None
    max_drive_distance_km: Nonnegative | None = None
    max_walk_distance_m: Nonnegative | None = None
    max_total_trip_minutes: Nonnegative | None = None
    earliest_departure_utc: UTCDate
    latest_observation_finish_utc: UTCDate | None = None
    return_by_utc: UTCDate | None = None
    travel_mode: Literal["driving-car", "cycling-regular", "foot-walking"] = "driving-car"
    travel_buffer_minutes: Nonnegative = 0
    walking_speed_mps: Positive = 1.2
    setup_minutes: Nonnegative = 0
    packing_minutes: Nonnegative = 0

    @model_validator(mode="after")
    def deadlines(self):
        for value in (self.latest_observation_finish_utc, self.return_by_utc):
            if value is not None and value <= self.earliest_departure_utc:
                raise ValueError("Deadline must follow earliest departure")
        return self


class TargetCategory(StrEnum):
    SUN = "sun"
    MOON = "moon"
    PLANET = "planet"
    MINOR_PLANET = "minor_planet"
    COMET = "comet"
    STAR = "star"
    DOUBLE_STAR = "double_star"
    VARIABLE_STAR = "variable_star"
    OPEN_CLUSTER = "open_cluster"
    GLOBULAR_CLUSTER = "globular_cluster"
    NEBULA = "nebula"
    GALAXY = "galaxy"
    SOLAR_ECLIPSE = "solar_eclipse"
    LUNAR_ECLIPSE = "lunar_eclipse"
    OCCULTATION = "occultation"
    TRANSIT = "transit"
    METEOR_SHOWER = "meteor_shower"
    EVENT = "event"


class ObservingTechnique(StrEnum):
    NAKED_EYE = "naked_eye"
    BINOCULAR = "binocular"
    VISUAL_TELESCOPE = "visual_telescope"
    ASTROPHOTOGRAPHY = "astrophotography"


class ObserverProfile(Contract):
    name: str = "custom"
    technique: ObservingTechnique
    dark_adaptation_minutes: Nonnegative = 0
    notes: list[str] = Field(default_factory=list)


class EquipmentProfile(Contract):
    instrument_type: Literal["none", "binoculars", "telescope", "camera"]
    aperture_mm: Positive | None = None
    focal_length_mm: Positive | None = None
    mount_type: Literal["none", "altaz", "equatorial", "unknown"] = "unknown"
    tracking: bool | None = None
    slew_speed_deg_s: Positive | None = None
    settling_seconds: Nonnegative = 30
    meridian_flip_required: bool | None = None
    meridian_flip_minutes: Nonnegative = 0
    exposure_seconds: Positive | None = None
    filter_configuration: str | None = None
    dew_protection: bool | None = None
    setup_minutes: Nonnegative = 0
    packing_minutes: Nonnegative = 0
    max_wind_speed_mps: Positive | None = None
    max_gust_mps: Positive | None = None
    solar_protection_certified: bool | None = None
    solar_protection_instrument_compatible: bool | None = None


class EphemerisSample(Contract):
    time_utc: UTCDate
    ra_deg: float = Field(ge=0, lt=360)
    dec_deg: float = Field(ge=-90, le=90)


class TargetDefinition(Contract):
    id: str = Field(min_length=1)
    name: str
    category: TargetCategory
    ra_deg: float | None = Field(default=None, ge=0, lt=360)
    dec_deg: float | None = Field(default=None, ge=-90, le=90)
    body_name: str | None = None
    ephemeris: list[EphemerisSample] = Field(default_factory=list)
    ephemeris_site_id: str | None = None
    event_windows: list[TimeWindow] = Field(default_factory=list)
    event_site_ids: list[str] = Field(default_factory=list)
    solar_hazard: bool = False
    min_altitude_deg: float = Field(default=15, ge=0, le=90)
    max_sun_altitude_deg: float | None = Field(default=None, ge=-90, le=90)
    min_moon_separation_deg: float | None = Field(default=None, ge=0, le=180)
    min_sqm_mag_arcsec2: float | None = Field(default=None, ge=0, le=30)
    min_aperture_mm: Nonnegative = 0
    allowed_techniques: list[ObservingTechnique] = Field(default_factory=lambda:list(ObservingTechnique))
    provenance: EvidenceProvenance

    @model_validator(mode="after")
    def coordinates_and_samples(self):
        if (self.ra_deg is None) != (self.dec_deg is None):
            raise ValueError("RA and declination must be supplied together")
        times = [p.time_utc for p in self.ephemeris]
        if times != sorted(set(times)):
            raise ValueError("Ephemeris times must be unique and sorted")
        if self.ephemeris and (len(self.ephemeris)<2 or not self.ephemeris_site_id):
            raise ValueError("Topocentric TETE ephemeris requires at least two samples and site ID")
        return self


class TargetRequest(Contract):
    target: TargetDefinition
    duration_minutes: Positive
    priority: Positive = 1
    must_see: bool = False


class HorizonPoint(Contract):
    azimuth_deg: float = Field(ge=0, lt=360)
    elevation_deg: float = Field(ge=-5, le=90)


class HorizonProfile(Contract):
    points: list[HorizonPoint] = Field(default_factory=list)
    provenance: EvidenceProvenance
    confidence: Literal["VERIFIED", "REPORTED", "UNKNOWN"] = "UNKNOWN"

    @model_validator(mode="after")
    def distinct(self):
        if len({p.azimuth_deg for p in self.points}) != len(self.points):
            raise ValueError("Horizon azimuth samples must be unique")
        return self


class RouteEstimate(Contract):
    status: Literal["AVAILABLE", "ROUTE_UNAVAILABLE"]
    outbound_distance_km: Nonnegative | None = None
    outbound_minutes: Nonnegative | None = None
    return_distance_km: Nonnegative | None = None
    return_minutes: Nonnegative | None = None
    walking_distance_m: Nonnegative | None = None
    provenance: EvidenceProvenance

    @model_validator(mode="after")
    def available(self):
        if self.status == "AVAILABLE" and any(v is None for v in (self.outbound_distance_km,self.outbound_minutes,self.return_distance_km,self.return_minutes,self.walking_distance_m)):
            raise ValueError("Available routes need both legs and final walking distance; zero is valid")
        return self


class SiteCandidate(Origin):
    id: str
    name: str
    access_status: Literal["OPEN", "CLOSED", "PRIVATE", "UNKNOWN"] = "UNKNOWN"
    access_point: Origin | None = None
    walk_distance_m: Nonnegative | None = None
    opening_windows: list[TimeWindow] | None = None
    horizon: HorizonProfile | None = None
    slope_deg: float | None = Field(default=None, ge=0, le=90)
    provenance: EvidenceProvenance
    terrain_provenance: EvidenceProvenance | None = None
    route: RouteEstimate | None = None
    quality_flags: list[str] = Field(default_factory=list)


class GeographicSite(Contract):
    site: SiteCandidate
    feasible: bool
    hard_failures: list[str] = Field(default_factory=list)
    available_windows: list[TimeWindow] = Field(default_factory=list)
    departure_utc: UTCDate | None = None
    arrival_utc: UTCDate | None = None
    ready_utc: UTCDate | None = None
    latest_finish_utc: UTCDate | None = None
    return_duration_minutes: Nonnegative | None = None
    provisional: bool = False


class GeographicCandidates(Contract):
    sites: list[GeographicSite]
    quality_flags: list[str] = Field(default_factory=list)
    algorithm_version: str = "geography-0.1"


class AstronomyPoint(Contract):
    time_utc: UTCDate
    local_time: str
    ra_deg: float = Field(ge=0, lt=360)
    dec_deg: float = Field(ge=-90, le=90)
    altitude_deg: float = Field(ge=-90, le=90)
    azimuth_deg: float = Field(ge=0, lt=360)
    hour_angle_deg: float = Field(ge=-180, le=180)
    sun_altitude_deg: float = Field(ge=-90, le=90)
    moon_altitude_deg: float = Field(ge=-90, le=90)
    moon_azimuth_deg: float = Field(ge=0, lt=360)
    moon_illumination: float = Field(ge=0, le=1)
    moon_separation_deg: float = Field(ge=0, le=180)
    horizon_elevation_deg: float = Field(ge=-5, le=90)
    visible: bool
    reasons: list[str] = Field(default_factory=list)


class AstronomyResult(Contract):
    site_id: str
    target_id: str
    interval: TimeWindow
    capability: Literal["AVAILABLE", "BLOCKED_BY_PROVIDER", "BLOCKED_BY_DATA", "SOLAR_BLOCKED"]
    points: list[AstronomyPoint] = Field(default_factory=list)
    rise_utc: list[UTCDate] = Field(default_factory=list)
    set_utc: list[UTCDate] = Field(default_factory=list)
    transit_utc: list[UTCDate] = Field(default_factory=list)
    visibility_windows: list[TimeWindow] = Field(default_factory=list)
    twilight: dict[str,list[TimeWindow]] = Field(default_factory=dict)
    horizon_assessment: str
    provenance: EvidenceProvenance
    input_provenance: list[EvidenceProvenance] = Field(default_factory=list)
    quality_flags: list[str] = Field(default_factory=list)
    algorithm_version: str = "astronomy-0.1"

    @model_validator(mode="after")
    def time_alignment(self):
        times=[p.time_utc for p in self.points]
        if times!=sorted(set(times)) or any(not self.interval.start_utc<=t<=self.interval.end_utc for t in times):
            raise ValueError("Astronomy samples must be unique, ordered and inside the requested interval")
        if any(w.start_utc<self.interval.start_utc or w.end_utc>self.interval.end_utc for w in self.visibility_windows):
            raise ValueError("Visibility window outside calculation interval")
        return self


class WeatherSnapshot(Contract):
    site_id: str
    interval: TimeWindow
    weather_kind: Literal["OBSERVATION", "FORECAST", "ORGANIZER", "ESTIMATE", "UNKNOWN"] = "OBSERVATION"
    forecast_run_id: str | None = None
    temperature_c: float | None = Field(default=None, ge=-100, le=70)
    dew_point_c: float | None = Field(default=None, ge=-120, le=70)
    humidity_pct: Percent | None = None
    cloud_cover_pct: Percent | None = None
    precipitation_mm_1h: Nonnegative | None = None
    wind_speed_mps: Nonnegative | None = None
    wind_gust_mps: Nonnegative | None = None
    seeing_arcsec: Positive | None = None
    transparency_fraction: float | None = Field(default=None, ge=0, le=1)
    aerosol_optical_depth: Nonnegative | None = None
    provenance: EvidenceProvenance

    @model_validator(mode="after")
    def dew_consistency(self):
        if self.temperature_c is not None and self.dew_point_c is not None and self.dew_point_c > self.temperature_c:
            raise ValueError("Dew point cannot exceed air temperature")
        return self


class DarknessEstimate(Contract):
    """Wrap original Model 1 DarknessEstimate unmodified in domain_payload."""
    site_id: str
    brightness_mag_arcsec2: float | None = Field(default=None, ge=0, le=30)
    reference_date: str | None = None
    domain_payload: dict[str, Any] | None = None
    provenance: EvidenceProvenance


class ConditionRisk(Contract):
    risk: Literal["LOW", "MODERATE", "HIGH", "UNKNOWN"]
    value: float | None = None
    unit: str | None = None
    explanation: str


class ConditionRisks(Contract):
    cloud_cover: ConditionRisk
    precipitation: ConditionRisk
    temperature: ConditionRisk
    humidity: ConditionRisk
    dew: ConditionRisk
    wind: ConditionRisk


class ConditionDataQuality(Contract):
    status: Literal["COMPLETE", "INCOMPLETE", "INVALID", "UNKNOWN"]
    missing_fields: list[str] = Field(default_factory=list)
    invalid_fields: list[str] = Field(default_factory=list)
    warnings: list[str] = Field(default_factory=list)


class ConditionFreshness(Contract):
    status: Literal["FRESH", "STALE", "FUTURE", "UNKNOWN"] = "UNKNOWN"
    age_hours: float | None = None
    max_age_hours: float | None = Field(default=None, gt=0)
    as_of_utc: UTCDate | None = None
    issued_at_utc: UTCDate | None = None
    retrieved_at_utc: UTCDate | None = None


class ConditionCoverage(Contract):
    status: Literal["COVERED", "OUTSIDE", "UNKNOWN", "NOT_PROVIDED"] = "UNKNOWN"
    requested_observation_time_utc: UTCDate | None = None
    valid_from_utc: UTCDate | None = None
    valid_to_utc: UTCDate | None = None


class IndependentAtmosphericFactors(Contract):
    wind_gust_mps: Nonnegative | None = None
    seeing_arcsec: Positive | None = None
    transparency_fraction: float | None = Field(default=None,ge=0,le=1)
    aerosol_optical_depth: Nonnegative | None = None


class ConditionAssessment(Contract):
    """Typed extension of the original Model 2 response; JSON field names are retained."""
    method: Literal["RULE_BASED"]
    rule_version: str
    timestamp_utc: UTCDate | None = None
    weather_source: str | None = None
    weather_kind: Literal["OBSERVATION", "FORECAST", "ORGANIZER", "ESTIMATE", "UNKNOWN"] = "UNKNOWN"
    weather_suitability_status: Literal["CONFIRMED", "PROVISIONAL", "UNKNOWN"] = "UNKNOWN"
    overall_suitability: Literal["FAVORABLE", "MARGINAL", "UNFAVORABLE", "UNKNOWN"]
    explanation: str = "Operational conditions unavailable"
    risks: ConditionRisks
    data_quality: ConditionDataQuality
    freshness: ConditionFreshness = Field(default_factory=ConditionFreshness)
    coverage: ConditionCoverage = Field(default_factory=ConditionCoverage)
    thresholds: dict[str,list[float]] = Field(default_factory=dict)
    evidence_provenance: EvidenceProvenance
    independent_factors: IndependentAtmosphericFactors
    evidence_warning: str | None = None


class ConditionsPolicy(Contract):
    """Additional engine policy, separate from the unmodified Model 2 risk rules."""
    version: str = "conditions-policy-0.1"
    wind_gust_high_mps: Positive = 30 / 3.6


class ObservationSlot(Contract):
    site_id: str
    target_id: str
    start_utc: UTCDate
    end_utc: UTCDate
    duration_minutes: Positive
    on_target_minutes: Positive
    observing_segments: list[TimeWindow] = Field(default_factory=list)
    altitude_deg: float = Field(ge=-90, le=90)
    azimuth_deg: float = Field(ge=0, lt=360)
    transition_start_utc: UTCDate
    transition_minutes: Nonnegative
    quality: float = Field(ge=0, le=1)
    components: dict[str,float] = Field(default_factory=dict)
    instructions: list[str] = Field(default_factory=list)
    meridian_flip_utc: UTCDate | None = None
    status: Literal["EXPECTED", "COMPLETED", "IN_PROGRESS"] = "EXPECTED"
    quality_flags: list[str] = Field(default_factory=list)

    @model_validator(mode="after")
    def slot_order(self):
        if self.end_utc <= self.start_utc or self.transition_start_utc > self.start_utc:
            raise ValueError("Invalid slot interval")
        if abs((self.end_utc-self.start_utc).total_seconds()/60-self.duration_minutes) > 1e-6:
            raise ValueError("Slot duration must match actual endpoints")
        if abs((self.start_utc-self.transition_start_utc).total_seconds()/60-self.transition_minutes)>1e-6:
            raise ValueError("Transition must match endpoints")
        if self.on_target_minutes>self.duration_minutes:
            raise ValueError("On-target time cannot exceed wall-clock slot duration")
        if self.observing_segments:
            seconds=sum((w.end_utc-w.start_utc).total_seconds() for w in self.observing_segments)
            if abs(seconds/60-self.on_target_minutes)>1e-6:
                raise ValueError("Exposure segments must match on-target time")
            if any(w.start_utc<self.start_utc or w.end_utc>self.end_utc for w in self.observing_segments):
                raise ValueError("Exposure segments outside slot")
            ordered=sorted(self.observing_segments,key=lambda w:w.start_utc)
            if any(a.end_utc>b.start_utc for a,b in zip(ordered,ordered[1:])):
                raise ValueError("Exposure segments overlap")
        return self


class SiteScheduleDraft(Contract):
    site_id: str
    available_windows: list[TimeWindow]
    slots: list[ObservationSlot] = Field(default_factory=list)
    missed_targets: dict[str,list[str]] = Field(default_factory=dict)
    must_see_completed: int = 0
    priority_coverage: float = Field(default=0, ge=0, le=1)
    schedule_quality: float = Field(default=0, ge=0, le=1)
    evidence_quality: float = Field(default=0, ge=0, le=1)
    weather_provenance: list[EvidenceProvenance] = Field(default_factory=list)
    weather_snapshots: list[WeatherSnapshot] = Field(default_factory=list)
    condition_assessments: list[ConditionAssessment] = Field(default_factory=list)
    astronomy_provenance: list[EvidenceProvenance] = Field(default_factory=list)
    conditions_policy: ConditionsPolicy = Field(default_factory=ConditionsPolicy)
    darkness: DarknessEstimate
    quality_flags: list[str] = Field(default_factory=list)
    warnings: list[str] = Field(default_factory=list)
    scheduler_type: str = "deterministic greedy heuristic; no global optimality claim"
    algorithm_version: str = "scheduler-0.1"

    @model_validator(mode="after")
    def nonoverlap(self):
        slots = sorted(self.slots,key=lambda s:s.transition_start_utc)
        for left,right in zip(slots,slots[1:]):
            if left.end_utc > right.transition_start_utc:
                raise ValueError("Schedule slots/transitions overlap")
        if len({s.target_id for s in slots})!=len(slots):
            raise ValueError("Each target may be scheduled once")
        for slot in slots:
            if slot.status=="EXPECTED" and not any(w.start_utc<=slot.transition_start_utc and slot.end_utc<=w.end_utc for w in self.available_windows):
                raise ValueError("Expected slot/transition must fit an available interval")
        return self


class RankingPolicy(Contract):
    version: str = "balanced-0.1"
    quality_weight: Nonnegative = 0.60
    travel_weight: Nonnegative = 0.25
    evidence_weight: Nonnegative = 0.15

    @model_validator(mode="after")
    def weights(self):
        if abs(self.quality_weight+self.travel_weight+self.evidence_weight-1)>1e-9:
            raise ValueError("Balanced comparison weights must sum to one")
        return self


class PlanRequest(Contract):
    request_id: str
    created_at_utc: UTCDate
    origin: Origin
    available_windows: list[TimeWindow] = Field(min_length=1)
    travel: TravelConstraints
    targets: list[TargetRequest] = Field(min_length=1)
    observer: ObserverProfile
    equipment: EquipmentProfile
    candidates: list[SiteCandidate] = Field(default_factory=list)
    include_origin: bool = True
    fixed_site_id: str | None = None
    must_see_policy: Literal["REQUIRE_ALL", "BEST_EFFORT"] = "REQUIRE_ALL"
    step_minutes: Positive = 5
    boundary_check_seconds: Positive = 30
    policy: RankingPolicy = Field(default_factory=RankingPolicy)
    conditions_policy: ConditionsPolicy = Field(default_factory=ConditionsPolicy)
    synthetic_demo: bool = False

    @model_validator(mode="after")
    def identifiers(self):
        if len({t.target.id for t in self.targets}) != len(self.targets):
            raise ValueError("Duplicate target IDs")
        ids=[s.id for s in self.candidates]
        if len(set(ids))!=len(ids) or "origin" in ids:
            raise ValueError("Candidate IDs must be unique; origin is reserved")
        if self.fixed_site_id and self.fixed_site_id not in [*ids,"origin"]:
            raise ValueError("Fixed site ID not present")
        windows=sorted(self.available_windows,key=lambda w:w.start_utc)
        if any(a.end_utc>b.start_utc for a,b in zip(windows,windows[1:])):
            raise ValueError("Available windows must not overlap")
        if self.boundary_check_seconds>60 or self.step_minutes>30:
            raise ValueError("Resolution must be at most 30 minutes, boundary checks at most 60 seconds")
        return self


class RankedSitePlan(Contract):
    geography: GeographicSite
    schedule: SiteScheduleDraft | None = None
    hard_failures: list[str] = Field(default_factory=list)
    eligible: bool
    component_scores: dict[str,float] = Field(default_factory=dict)
    overall_score: float | None = None
    explanations: list[str]
    return_home_utc: UTCDate | None = None


class BestObservationPlan(Contract):
    recommendation_id: str
    selected: RankedSitePlan | None
    alternatives: list[RankedSitePlan]
    explanations: list[str]
    data_sources: list[str]
    quality_flags: list[str]
    confidence_limitations: list[str]
    policy_version: str
    engine_versions: dict[str,str]
    created_at_utc: UTCDate
    synthetic_demo: bool


class PlanRevision(Contract):
    previous_site_id: str
    proposed: SiteScheduleDraft
    preserved_slots: list[ObservationSlot]
    differences: list[str]
    warnings: list[str]
    requires_acceptance: bool = True
