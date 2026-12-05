"""Typed boundary contracts for the backend/engine integration spike.

``Engine*`` models are a read-only mirror of the fields the backend consumes
from ``astrogaze_engines.BestObservationPlan``. They are intentionally
permissive (``extra="ignore"``) because the engine owns that contract. They
validate that the subprocess returned the expected shape without redefining
engine algorithms.
"""

from datetime import datetime
from typing import Any, Literal
from uuid import UUID

from pydantic import BaseModel, ConfigDict, Field

from ..core.contracts import Contract
from ..plans.schemas import Instant


class _EngineModel(BaseModel):
    model_config = ConfigDict(extra="ignore", allow_inf_nan=False)


class EngineProvenance(_EngineModel):
    source: str
    method: str = ""
    retrieved_at_utc: datetime | None = None
    issued_at_utc: datetime | None = None
    quality: str = "UNKNOWN"
    version: str = "unknown"
    units: dict[str, str] = Field(default_factory=dict)
    synthetic: bool = False
    limitations: list[str] = Field(default_factory=list)


class EngineWindow(_EngineModel):
    start_utc: datetime
    end_utc: datetime


class EngineRoute(_EngineModel):
    status: Literal["AVAILABLE", "ROUTE_UNAVAILABLE"]
    outbound_distance_km: float | None = None
    outbound_minutes: float | None = None
    return_distance_km: float | None = None
    return_minutes: float | None = None
    walking_distance_m: float | None = None
    provenance: EngineProvenance


class EngineSite(_EngineModel):
    id: str
    name: str = ""
    latitude: float
    longitude: float
    elevation_m: float | None = None
    access_status: str = "UNKNOWN"
    route: EngineRoute | None = None
    provenance: EngineProvenance
    quality_flags: list[str] = Field(default_factory=list)


class EngineGeography(_EngineModel):
    site: EngineSite
    feasible: bool
    hard_failures: list[str] = Field(default_factory=list)
    available_windows: list[EngineWindow] = Field(default_factory=list)
    departure_utc: datetime | None = None
    arrival_utc: datetime | None = None
    ready_utc: datetime | None = None
    latest_finish_utc: datetime | None = None
    return_duration_minutes: float | None = None
    provisional: bool = False


class EngineRisk(_EngineModel):
    risk: str
    value: float | None = None
    unit: str | None = None
    explanation: str = ""


class EngineRisks(_EngineModel):
    cloud_cover: EngineRisk
    precipitation: EngineRisk
    temperature: EngineRisk
    humidity: EngineRisk
    dew: EngineRisk
    wind: EngineRisk


class EngineDataQuality(_EngineModel):
    status: str
    missing_fields: list[str] = Field(default_factory=list)
    invalid_fields: list[str] = Field(default_factory=list)
    warnings: list[str] = Field(default_factory=list)


class EngineIndependentFactors(_EngineModel):
    wind_gust_mps: float | None = None
    seeing_arcsec: float | None = None
    transparency_fraction: float | None = None
    aerosol_optical_depth: float | None = None


class EngineConditionAssessment(_EngineModel):
    method: str = "RULE_BASED"
    rule_version: str = "unknown"
    timestamp_utc: datetime | None = None
    weather_source: str | None = None
    overall_suitability: str = "UNKNOWN"
    explanation: str = ""
    risks: EngineRisks
    data_quality: EngineDataQuality
    thresholds: dict[str, list[float]] = Field(default_factory=dict)
    evidence_provenance: EngineProvenance
    independent_factors: EngineIndependentFactors
    evidence_warning: str | None = None


class EngineDarkness(_EngineModel):
    site_id: str
    brightness_mag_arcsec2: float | None = None
    reference_date: str | None = None
    provenance: EngineProvenance


class EngineSlot(_EngineModel):
    site_id: str
    target_id: str
    start_utc: datetime
    end_utc: datetime
    duration_minutes: float
    on_target_minutes: float
    observing_segments: list[EngineWindow] = Field(default_factory=list)
    altitude_deg: float
    azimuth_deg: float
    transition_start_utc: datetime
    transition_minutes: float
    quality: float
    components: dict[str, float] = Field(default_factory=dict)
    instructions: list[str] = Field(default_factory=list)
    meridian_flip_utc: datetime | None = None
    status: str = "EXPECTED"
    quality_flags: list[str] = Field(default_factory=list)


class EngineSchedule(_EngineModel):
    site_id: str
    available_windows: list[EngineWindow] = Field(default_factory=list)
    slots: list[EngineSlot] = Field(default_factory=list)
    missed_targets: dict[str, list[str]] = Field(default_factory=dict)
    must_see_completed: int = 0
    priority_coverage: float = 0
    schedule_quality: float = 0
    evidence_quality: float = 0
    weather_provenance: list[EngineProvenance] = Field(default_factory=list)
    condition_assessments: list[EngineConditionAssessment] = Field(default_factory=list)
    astronomy_provenance: list[EngineProvenance] = Field(default_factory=list)
    conditions_policy: dict[str, Any] = Field(default_factory=dict)
    darkness: EngineDarkness
    quality_flags: list[str] = Field(default_factory=list)
    warnings: list[str] = Field(default_factory=list)


class EngineRankedPlan(_EngineModel):
    geography: EngineGeography
    schedule: EngineSchedule | None = None
    hard_failures: list[str] = Field(default_factory=list)
    eligible: bool
    component_scores: dict[str, float] = Field(default_factory=dict)
    overall_score: float | None = None
    explanations: list[str] = Field(default_factory=list)
    return_home_utc: datetime | None = None


class EngineBestPlan(_EngineModel):
    recommendation_id: str
    selected: EngineRankedPlan | None
    alternatives: list[EngineRankedPlan] = Field(default_factory=list)
    explanations: list[str] = Field(default_factory=list)
    data_sources: list[str] = Field(default_factory=list)
    quality_flags: list[str] = Field(default_factory=list)
    confidence_limitations: list[str] = Field(default_factory=list)
    policy_version: str
    engine_versions: dict[str, str] = Field(default_factory=dict)
    created_at_utc: datetime
    synthetic_demo: bool = False


class ModelStatus(Contract):
    """Capability status, never a calibrated confidence claim."""

    model1: Literal["EXPERIMENTAL", "DISABLED", "UNAVAILABLE"]
    model2Conditions: Literal["RULE_BASED", "UNAVAILABLE"]
    model2Lightgbm: Literal["MODEL_UNAVAILABLE"] = "MODEL_UNAVAILABLE"


class WindowView(Contract):
    startsAt: Instant
    endsAt: Instant


class RouteView(Contract):
    status: Literal["AVAILABLE", "ROUTE_UNAVAILABLE"]
    outboundMinutes: float | None = None
    outboundDistanceKm: float | None = None
    returnMinutes: float | None = None
    returnDistanceKm: float | None = None
    walkingDistanceM: float | None = None
    source: str
    method: str
    quality: str
    retrievedAt: datetime | None = None
    limitations: list[str] = Field(default_factory=list)


class SiteView(Contract):
    id: str
    name: str
    latitude: float
    longitude: float
    elevationM: float | None = None
    accessStatus: str
    provisional: bool
    qualityFlags: list[str] = Field(default_factory=list)
    provenanceSource: str
    provenanceQuality: str
    limitations: list[str] = Field(default_factory=list)


class DarknessView(Contract):
    brightnessMagArcsec2: float | None = None
    referenceDate: str | None = None
    source: str
    method: str
    quality: str
    experimental: bool
    limitations: list[str] = Field(default_factory=list)


class RiskView(Contract):
    risk: str
    value: float | None = None
    unit: str | None = None
    explanation: str = ""


class ConditionsView(Contract):
    method: str
    ruleVersion: str
    assessedAt: datetime | None = None
    weatherSource: str | None = None
    overallSuitability: str
    explanation: str
    risks: dict[str, RiskView]
    dataQualityStatus: str
    dataQualityWarnings: list[str] = Field(default_factory=list)
    source: str
    quality: str
    windGustMps: float | None = None
    seeingArcsec: float | None = None
    transparencyFraction: float | None = None
    aerosolOpticalDepth: float | None = None
    evidenceWarning: str | None = None


class SlotView(Contract):
    planTargetId: UUID
    targetId: str
    targetName: str | None = None
    startsAt: Instant
    endsAt: Instant
    durationMinutes: float
    onTargetMinutes: float
    altitudeDeg: float
    azimuthDeg: float
    quality: float
    status: str
    instructions: list[str] = Field(default_factory=list)
    qualityFlags: list[str] = Field(default_factory=list)
    meridianFlipAt: datetime | None = None
    observingWindows: list[WindowView] = Field(default_factory=list)


class TravelView(Contract):
    departureAt: datetime | None = None
    arrivalAt: datetime | None = None
    readyAt: datetime | None = None
    latestFinishAt: datetime | None = None
    returnHomeAt: datetime | None = None
    returnDeadlineFeasible: bool
    route: RouteView


class SelectedPlanView(Contract):
    site: SiteView
    travel: TravelView
    observationWindows: list[WindowView] = Field(default_factory=list)
    slots: list[SlotView] = Field(default_factory=list)
    missedTargets: dict[str, list[str]] = Field(default_factory=dict)
    darkness: DarknessView
    conditions: list[ConditionsView] = Field(default_factory=list)
    mustSeeCompleted: int
    priorityCoverage: float
    scheduleQuality: float
    evidenceQuality: float
    componentScores: dict[str, float] = Field(default_factory=dict)
    overallScore: float | None = None
    explanations: list[str] = Field(default_factory=list)
    qualityFlags: list[str] = Field(default_factory=list)
    warnings: list[str] = Field(default_factory=list)


class AlternativePlanView(Contract):
    site: SiteView
    eligible: bool
    hardFailures: list[str] = Field(default_factory=list)
    overallScore: float | None = None
    componentScores: dict[str, float] = Field(default_factory=dict)
    explanations: list[str] = Field(default_factory=list)
    slots: list[SlotView] = Field(default_factory=list)
    missedTargets: dict[str, list[str]] = Field(default_factory=dict)
    qualityFlags: list[str] = Field(default_factory=list)


class BestPlanResponse(Contract):
    comparisonId: UUID | None = None
    optionIds: dict[str, UUID] = Field(default_factory=dict)
    planId: UUID
    inputVersion: int
    requestId: str
    recommendationId: str
    selected: SelectedPlanView | None
    alternatives: list[AlternativePlanView] = Field(default_factory=list)
    explanations: list[str] = Field(default_factory=list)
    dataSources: list[str] = Field(default_factory=list)
    qualityFlags: list[str] = Field(default_factory=list)
    confidenceLimitations: list[str] = Field(default_factory=list)
    warnings: list[str] = Field(default_factory=list)
    modelStatus: ModelStatus
    engineVersions: dict[str, str] = Field(default_factory=dict)
    policyVersion: str
    createdAt: Instant
    syntheticDemo: bool
