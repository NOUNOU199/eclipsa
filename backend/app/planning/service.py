"""Best observation plan orchestration for the engine integration spike.

The existing scheduling/comparison pipeline is untouched. This service loads a
saved plan, translates real backend evidence, calls the existing engine process,
and returns a typed response without persisting engine output.
"""

from __future__ import annotations

from datetime import UTC, datetime, timedelta
from uuid import UUID

from fastapi import HTTPException
from sqlalchemy import text
from sqlalchemy.orm import Session

from ..catalog import Target, catalog_target
from ..core.settings import settings
from ..environment.darkness import Baseline, baseline_at
from ..environment.providers import forecast_hours
from ..environment.routes import organizer_weather
from ..plans.schemas import Fixed, Nearby, SavedPlan
from ..plans.service import saved_plan
from ..scheduling.schemas import Compare
from ..scheduling.service import validate
from ..sites import Site, nearby_sites, visible_site
from . import mappers
from .contracts import (
    AlternativePlanView,
    BestPlanResponse,
    ConditionsView,
    DarknessView,
    EngineBestPlan,
    EngineConditionAssessment,
    EngineRankedPlan,
    ModelStatus,
    RiskView,
    RouteView,
    SelectedPlanView,
    SiteView,
    SlotView,
    TravelView,
    WindowView,
)
from .engine_client import EngineClientError, run_engine


def _mapping_error(error: mappers.MappingError) -> HTTPException:
    return HTTPException(422, detail={"code": error.code, "message": error.message})


def _hourly(start: datetime, end: datetime) -> list[datetime]:
    hour = start.replace(minute=0, second=0, microsecond=0)
    hours: list[datetime] = []
    while hour < end:
        hours.append(hour)
        hour += timedelta(hours=1)
    return hours


def best_plan(
    db: Session, owner: UUID, plan_id: UUID, request: Compare
) -> BestPlanResponse:
    cfg = settings()
    if not cfg.astrogaze_engine_integration_enabled:
        raise HTTPException(
            503,
            detail={
                "code": "ENGINE_INTEGRATION_DISABLED",
                "message": (
                    "Set ASTROGAZE_ENGINE_INTEGRATION_ENABLED=true to use the "
                    "best observation plan engine"
                ),
            },
        )
    now = datetime.now(UTC)

    with db.begin():
        db.execute(text("SET TRANSACTION ISOLATION LEVEL REPEATABLE READ, READ ONLY"))
        row = (
            db.execute(
                text("SELECT * FROM plans WHERE id=:id AND owner_id=:owner"),
                {"id": plan_id, "owner": owner},
            )
            .mappings()
            .one_or_none()
        )
        if row is None:
            raise HTTPException(404, "Plan not found")
        plan = saved_plan(db, row)
        start, end, gear, setup = validate(plan, request)
        assert plan.origin is not None
        catalogue: dict[UUID, Target] = {
            key: catalog_target(key, db)
            for key in sorted({item.targetId for item in plan.targets})
        }
        if isinstance(plan.siteSelection, Fixed):
            candidates: list[Site] = [
                visible_site(db, plan.siteSelection.siteId, owner)
            ]
        else:
            assert (
                isinstance(plan.siteSelection, Nearby) and plan.siteSelection.radiusKm
            )
            nearby = nearby_sites(
                db,
                owner,
                plan.origin.lat,
                plan.origin.lon,
                plan.siteSelection.radiusKm,
                request.candidateLimit,
            )
            candidates = [
                Site.model_validate(site.model_dump(exclude={"distanceKm"}))
                for site in nearby
            ]
        if request.access.keys() - {site.id for site in candidates}:
            raise HTTPException(
                422, "Access overrides must belong to the candidate shortlist"
            )
        baselines: dict[UUID, Baseline] = {
            site.id: baseline_at(db, site.lat, site.lon) for site in candidates
        }
        hours = _hourly(start, end)
        conditions_by_site = (
            {
                site.id: [organizer_weather(db, site, hour) for hour in hours]
                for site in candidates
            }
            if request.weather == "organizer"
            else {}
        )

    if request.weather == "live":
        conditions_by_site = {
            site.id: forecast_hours(site.lat, site.lon, hours) for site in candidates
        }

    try:
        technique, techniques = mappers.plan_technique(plan, gear.configuration)
        weather = [
            mappers.weather_snapshot(str(site.id), condition, now)
            for site in candidates
            for condition in conditions_by_site.get(site.id, [])
        ]
        darkness = [
            mappers.darkness_estimate(str(site.id), baselines[site.id], now)
            for site in candidates
        ]
        candidate_payloads = []
        for site in candidates:
            route, point, _, _ = mappers.route_for(
                site,
                request,
                plan,
                routing_base_url=cfg.routing_base_url,
                now=now,
            )
            candidate_payloads.append(
                mappers.site_candidate(
                    site,
                    timezone=plan.timeZone or "UTC",
                    route=route,
                    horizon=mappers.horizon_profile(site, now),
                    access_point=point,
                    now=now,
                )
            )
        targets = [
            mappers.target_request(
                saved,
                catalogue[saved.targetId],
                technique=techniques[saved.id],
                now=now,
            )
            for saved in plan.targets
        ]
        plan_payload = mappers.plan_request(
            plan,
            request,
            gear=gear.configuration,
            setup_minutes=setup,
            candidates=candidate_payloads,
            targets=targets,
            technique=technique,
            now=now,
        )
    except mappers.MappingError as error:
        raise _mapping_error(error) from None

    packet = mappers.scenario_packet(
        plan,
        plan_payload,
        weather,
        darkness,
        allow_experimental_model1=cfg.astrogaze_model1_allow_experimental,
    )
    try:
        result = run_engine(packet)
    except EngineClientError as error:
        raise HTTPException(
            error.status_code,
            detail={"code": error.code, "message": error.message},
        ) from None

    current = db.scalar(
        text("SELECT input_version FROM plans WHERE id=:id AND owner_id=:owner"),
        {"id": plan_id, "owner": owner},
    )
    if current is None:
        raise HTTPException(404, "Plan not found")
    if current != plan.inputVersion:
        raise HTTPException(409, "Plan changed during best-plan calculation")

    return _response(plan, result, catalogue, gear.configuration)


def _route_view(route) -> RouteView:
    if route is None:
        return RouteView(
            status="ROUTE_UNAVAILABLE",
            source="No engine route",
            method="Not provided",
            quality="UNAVAILABLE",
            limitations=["Engine returned no route evidence"],
        )
    provenance = route.provenance
    return RouteView(
        status=route.status,
        outboundMinutes=route.outbound_minutes,
        outboundDistanceKm=route.outbound_distance_km,
        returnMinutes=route.return_minutes,
        returnDistanceKm=route.return_distance_km,
        walkingDistanceM=route.walking_distance_m,
        source=provenance.source,
        method=provenance.method,
        quality=provenance.quality,
        retrievedAt=provenance.retrieved_at_utc,
        limitations=provenance.limitations,
    )


def _site_view(ranked: EngineRankedPlan) -> SiteView:
    geography = ranked.geography
    site = geography.site
    return SiteView(
        id=site.id,
        name=site.name,
        latitude=site.latitude,
        longitude=site.longitude,
        elevationM=site.elevation_m,
        accessStatus=site.access_status,
        provisional=geography.provisional,
        qualityFlags=site.quality_flags,
        provenanceSource=site.provenance.source,
        provenanceQuality=site.provenance.quality,
        limitations=site.provenance.limitations,
    )


def _window_view(window) -> WindowView:
    return WindowView(startsAt=window.start_utc, endsAt=window.end_utc)


def _darkness_view(darkness) -> DarknessView:
    provenance = darkness.provenance
    return DarknessView(
        brightnessMagArcsec2=darkness.brightness_mag_arcsec2,
        referenceDate=darkness.reference_date,
        source=provenance.source,
        method=provenance.method,
        quality=provenance.quality,
        experimental=provenance.quality == "EXPERIMENTAL",
        limitations=provenance.limitations,
    )


def _condition_view(assessment: EngineConditionAssessment) -> ConditionsView:
    risks = {
        name: RiskView(
            risk=getattr(assessment.risks, name).risk,
            value=getattr(assessment.risks, name).value,
            unit=getattr(assessment.risks, name).unit,
            explanation=getattr(assessment.risks, name).explanation,
        )
        for name in (
            "cloud_cover",
            "precipitation",
            "temperature",
            "humidity",
            "dew",
            "wind",
        )
    }
    provenance = assessment.evidence_provenance
    independent = assessment.independent_factors
    return ConditionsView(
        method=assessment.method,
        ruleVersion=assessment.rule_version,
        assessedAt=assessment.timestamp_utc,
        weatherSource=assessment.weather_source,
        overallSuitability=assessment.overall_suitability,
        explanation=assessment.explanation,
        risks=risks,
        dataQualityStatus=assessment.data_quality.status,
        dataQualityWarnings=assessment.data_quality.warnings,
        source=provenance.source,
        quality=provenance.quality,
        windGustMps=independent.wind_gust_mps,
        seeingArcsec=independent.seeing_arcsec,
        transparencyFraction=independent.transparency_fraction,
        aerosolOpticalDepth=independent.aerosol_optical_depth,
        evidenceWarning=assessment.evidence_warning,
    )


def _slots(
    ranked: EngineRankedPlan,
    plan: SavedPlan,
    catalogue: dict[UUID, Target],
) -> list[SlotView]:
    if ranked.schedule is None:
        return []
    requested = {str(item.id): item for item in plan.targets}
    views: list[SlotView] = []
    for slot in ranked.schedule.slots:
        saved = requested.get(slot.target_id)
        if saved is None:
            raise HTTPException(
                502,
                detail={
                    "code": "ENGINE_INVALID_RESPONSE",
                    "message": "Engine scheduled a target that was not requested",
                },
            )
        target = catalogue.get(saved.targetId)
        views.append(
            SlotView(
                planTargetId=saved.id,
                targetId=str(saved.targetId),
                targetName=(target.commonName or target.name) if target else None,
                startsAt=slot.start_utc,
                endsAt=slot.end_utc,
                durationMinutes=slot.duration_minutes,
                onTargetMinutes=slot.on_target_minutes,
                altitudeDeg=slot.altitude_deg,
                azimuthDeg=slot.azimuth_deg,
                quality=slot.quality,
                status=slot.status,
                instructions=slot.instructions,
                qualityFlags=slot.quality_flags,
                meridianFlipAt=slot.meridian_flip_utc,
                observingWindows=[
                    _window_view(window) for window in slot.observing_segments
                ],
            )
        )
    return views


def _travel_view(ranked: EngineRankedPlan, plan: SavedPlan) -> TravelView:
    return_home = ranked.return_home_utc
    feasible = not any(
        failure.startswith("RETURN_DEADLINE") for failure in ranked.hard_failures
    )
    if feasible and return_home is not None and plan.latestReturnAt is not None:
        feasible = return_home <= plan.latestReturnAt
    geography = ranked.geography
    return TravelView(
        departureAt=geography.departure_utc,
        arrivalAt=geography.arrival_utc,
        readyAt=geography.ready_utc,
        latestFinishAt=geography.latest_finish_utc,
        returnHomeAt=return_home,
        returnDeadlineFeasible=feasible,
        route=_route_view(geography.site.route),
    )


def _selected_view(
    ranked: EngineRankedPlan, plan: SavedPlan, catalogue: dict[UUID, Target]
) -> SelectedPlanView:
    if ranked.schedule is None:
        raise HTTPException(
            502,
            detail={
                "code": "ENGINE_INVALID_RESPONSE",
                "message": "Engine selected a site without a schedule",
            },
        )
    schedule = ranked.schedule
    return SelectedPlanView(
        site=_site_view(ranked),
        travel=_travel_view(ranked, plan),
        observationWindows=[
            _window_view(window) for window in ranked.geography.available_windows
        ],
        slots=_slots(ranked, plan, catalogue),
        missedTargets=schedule.missed_targets,
        darkness=_darkness_view(schedule.darkness),
        conditions=[
            _condition_view(assessment) for assessment in schedule.condition_assessments
        ],
        mustSeeCompleted=schedule.must_see_completed,
        priorityCoverage=schedule.priority_coverage,
        scheduleQuality=schedule.schedule_quality,
        evidenceQuality=schedule.evidence_quality,
        componentScores=ranked.component_scores,
        overallScore=ranked.overall_score,
        explanations=ranked.explanations,
        qualityFlags=schedule.quality_flags,
        warnings=schedule.warnings,
    )


def _alternative_view(
    ranked: EngineRankedPlan, plan: SavedPlan, catalogue: dict[UUID, Target]
) -> AlternativePlanView:
    schedule = ranked.schedule
    return AlternativePlanView(
        site=_site_view(ranked),
        eligible=ranked.eligible,
        hardFailures=ranked.hard_failures,
        overallScore=ranked.overall_score,
        componentScores=ranked.component_scores,
        explanations=ranked.explanations,
        slots=_slots(ranked, plan, catalogue),
        missedTargets=schedule.missed_targets if schedule else {},
        qualityFlags=schedule.quality_flags if schedule else [],
    )


def _model_status(result: EngineBestPlan, allow_experimental: bool) -> ModelStatus:
    selected = result.selected
    darkness_quality = (
        selected.schedule.darkness.provenance.quality
        if selected and selected.schedule
        else None
    )
    assessments = (
        selected.schedule.condition_assessments
        if selected and selected.schedule
        else []
    )
    if darkness_quality == "EXPERIMENTAL":
        model1 = "EXPERIMENTAL"
    elif allow_experimental:
        model1 = "UNAVAILABLE"
    else:
        model1 = "DISABLED"
    return ModelStatus(
        model1=model1,
        model2Conditions="RULE_BASED" if assessments else "UNAVAILABLE",
    )


def _dedupe(values: list[str]) -> list[str]:
    seen: set[str] = set()
    unique: list[str] = []
    for value in values:
        if value not in seen:
            seen.add(value)
            unique.append(value)
    return unique


def _response(
    plan: SavedPlan,
    result: EngineBestPlan,
    catalogue: dict[UUID, Target],
    gear,
) -> BestPlanResponse:
    status = _model_status(result, settings().astrogaze_model1_allow_experimental)
    warnings: list[str] = list(mappers.equipment_limitations(gear))
    quality_flags = list(result.quality_flags)
    selected = None
    if result.selected is not None:
        selected = _selected_view(result.selected, plan, catalogue)
        warnings.extend(selected.warnings)
        quality_flags.extend(selected.qualityFlags)
        if selected.site.provisional:
            warnings.append("PROVISIONAL_ACCESS_OR_HOURS")
        if not selected.conditions:
            warnings.append("WEATHER_UNAVAILABLE")
        if selected.darkness.brightnessMagArcsec2 is None:
            warnings.append("DARKNESS_UNKNOWN")
        if selected.travel.route.status != "AVAILABLE":
            warnings.append("ROUTE_UNAVAILABLE")
    else:
        warnings.append("NO_FEASIBLE_PLAN")

    warnings.extend(
        [
            (
                "Model 1 darkness: EXPERIMENTAL (not scientifically validated)"
                if status.model1 == "EXPERIMENTAL"
                else "Model 1 darkness: DISABLED (experimental adapter not enabled)"
                if status.model1 == "DISABLED"
                else "Model 1 darkness: UNAVAILABLE (experimental adapter failed)"
            ),
            (
                "Model 2 conditions: RULE_BASED hourly rules"
                if status.model2Conditions == "RULE_BASED"
                else "Model 2 conditions: UNAVAILABLE (no weather evidence)"
            ),
            (
                "Model 2 LightGBM: MODEL_UNAVAILABLE "
                "(no trained artifact; supervised inference not used)"
            ),
        ]
    )
    limitations = list(result.confidence_limitations)
    limitations.append(
        "The engine overall score is an engineering summary, not a probability "
        "or calibrated confidence"
    )
    limitations.extend(mappers.equipment_limitations(gear))
    if status.model1 == "EXPERIMENTAL":
        limitations.append(
            "Model 1 darkness output is EXPERIMENTAL and not scientifically validated"
        )
    if status.model2Conditions == "UNAVAILABLE":
        limitations.append(
            "No hourly weather was available; Model 2 conditions are UNAVAILABLE"
        )
    return BestPlanResponse(
        planId=plan.id,
        inputVersion=plan.inputVersion,
        requestId=f"plan:{plan.id}:v{plan.inputVersion}",
        recommendationId=result.recommendation_id,
        selected=selected,
        alternatives=[
            _alternative_view(ranked, plan, catalogue) for ranked in result.alternatives
        ],
        explanations=result.explanations,
        dataSources=result.data_sources,
        qualityFlags=_dedupe(quality_flags),
        confidenceLimitations=_dedupe(limitations),
        warnings=_dedupe(warnings),
        modelStatus=status,
        engineVersions=result.engine_versions,
        policyVersion=result.policy_version,
        createdAt=result.created_at_utc,
        syntheticDemo=result.synthetic_demo,
    )
