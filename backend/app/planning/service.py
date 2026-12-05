"""Build and optionally persist engine-ranked schedules for an owner-scoped observing plan."""

from __future__ import annotations

from datetime import UTC, datetime, timedelta
from uuid import UUID, uuid5
from zoneinfo import ZoneInfo

from fastapi import HTTPException
from sqlalchemy import text
from sqlalchemy.orm import Session

from ..catalog import Target, catalog_target
from ..core.contracts import Coordinates
from ..core.settings import settings
from ..environment.astronomy import sky_at
from ..environment.darkness import Baseline, baseline_at
from ..environment.providers import Route, forecast_hours
from ..environment.routes import organizer_weather
from ..plans.schemas import Nearby, SavedPlan
from ..plans.service import plan_row, saved_plan
from ..scheduling.schemas import Assessment, Compare, Comparison, Interval, Option, Slot
from ..scheduling.service import candidate_sites, content_version, validate
from ..sites import Site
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
    db: Session,
    owner: UUID,
    plan_id: UUID,
    request: Compare,
    *,
    save: bool = False,
    night_date: str | None = None,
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
        if night_date is not None:
            zone = ZoneInfo(plan.timeZone or "UTC")
            window = next(
                (
                    n
                    for n in plan.candidateNights
                    if n.earliestDepartureAt.astimezone(zone).date().isoformat()
                    == night_date
                ),
                None,
            )
            if window:
                plan = plan.model_copy(update=window.model_dump())
            elif (
                plan.candidateNights
                or not plan.earliestDepartureAt
                or plan.earliestDepartureAt.astimezone(zone).date().isoformat()
                != night_date
            ):
                raise HTTPException(422, "Choose a date saved on this plan")
        start, end, gear, setup = validate(plan, request)
        assert plan.origin is not None
        catalogue: dict[UUID, Target] = {
            key: catalog_target(key, db)
            for key in sorted({item.targetId for item in plan.targets})
        }
        candidates = candidate_sites(db, owner, plan, request.candidateLimit)
        if request.access.keys() - {site.id for site in candidates}:
            raise HTTPException(
                422, "Access overrides must belong to the candidate shortlist"
            )
        # The engine's implicit "origin" ID cannot identify a saved site option.
        # Supply the origin as a private candidate so it has the same evidence
        # and persistence path as the other options.
        if isinstance(plan.siteSelection, Nearby) and not any(
            mappers.coincident(plan.origin, Coordinates(lat=site.lat, lon=site.lon))
            for site in candidates
        ):
            candidates.append(
                Site(
                    id=uuid5(plan.id, f"origin:{plan.origin.lat},{plan.origin.lon}"),
                    name="Departure location",
                    source="user origin",
                    sourceId=None,
                    private=True,
                    lat=plan.origin.lat,
                    lon=plan.origin.lon,
                )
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
            route_packet, point, _, _ = mappers.route_for(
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
                    route=route_packet,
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

    response = _response(plan, result, catalogue, gear.configuration)
    with db.begin():
        if plan_row(db, owner, plan_id)["input_version"] != plan.inputVersion:
            raise HTTPException(409, "Plan changed during best-plan calculation")
        if save:
            choices = (
                [result.selected] if result.selected else []
            ) + result.alternatives
            sites = {str(site.id): site for site in candidates}
            options = []
            for rank, choice in enumerate(choices, 1):
                site_id = choice.geography.site.id
                if site_id not in sites or site_id in response.optionIds:
                    raise HTTPException(502, "Unexpected or repeated engine site")
                site = sites[site_id]
                point, walk, _ = mappers.access_choice(site, request, plan.origin)
                option = Option(
                    site=site,
                    baseline=baselines[site.id],
                    gearSnapshotId=gear.id,
                    conditions=conditions_by_site.get(site.id, []),
                    readyAt=choice.geography.ready_utc,
                    finishBy=choice.geography.latest_finish_utc,
                    accessPoint=point,
                    walkMinutes=walk,
                    rank=rank,
                    reasons=choice.hard_failures,
                    warnings=response.warnings,
                )
                route = choice.geography.site.route
                if route and route.status == "AVAILABLE":
                    for field, minutes, km in (
                        (
                            "outbound",
                            route.outbound_minutes,
                            route.outbound_distance_km,
                        ),
                        ("inbound", route.return_minutes, route.return_distance_km),
                    ):
                        setattr(
                            option,
                            field,
                            Route(
                                status="available",
                                source=route.provenance.source,
                                durationSeconds=minutes * 60
                                if minutes is not None
                                else None,
                                distanceMeters=km * 1000 if km is not None else None,
                            ),
                        )
                if choice.schedule and choice.eligible and not choice.hard_failures:
                    for item in choice.schedule.slots:
                        intervals = [
                            Interval(startsAt=w.start_utc, endsAt=w.end_utc)
                            for w in item.observing_segments
                        ]
                        if not intervals:
                            intervals = [
                                Interval(startsAt=item.start_utc, endsAt=item.end_utc)
                            ]
                        target_id = UUID(item.target_id)
                        if item.transition_start_utc < item.start_utc:
                            option.slots.append(
                                Slot(
                                    kind="slew",
                                    planTargetId=target_id,
                                    startsAt=item.transition_start_utc,
                                    endsAt=item.start_utc,
                                )
                            )
                        for index, interval in enumerate(intervals):
                            if (
                                index
                                and intervals[index - 1].endsAt < interval.startsAt
                            ):
                                option.slots.append(
                                    Slot(
                                        kind="flip",
                                        planTargetId=target_id,
                                        startsAt=intervals[index - 1].endsAt,
                                        endsAt=interval.startsAt,
                                    )
                                )
                            option.slots.append(
                                Slot(
                                    kind="observe",
                                    planTargetId=target_id,
                                    **interval.model_dump(),
                                )
                            )
                        option.assessments.append(
                            Assessment(
                                planTargetId=target_id,
                                outcome="scheduled",
                                usable=intervals,
                            )
                        )
                    if choice.schedule.slots:
                        option.moonIlluminationPct = sky_at(
                            site.lat,
                            site.lon,
                            site.elevationMeters or 0.0,
                            choice.schedule.slots[0].start_utc,
                        ).moonIlluminationPct
                    visited = {a.planTargetId for a in option.assessments}
                    option.observedMinutes = round(
                        sum(
                            (s.endsAt - s.startsAt).total_seconds()
                            for s in option.slots
                            if s.kind == "observe"
                        )
                        / 60
                    )
                    option.mustSeeScheduled = sum(
                        bool(t.mustSee) for t in plan.targets if t.id in visited
                    )
                    option.priorityCovered = sum(
                        t.priority or 0 for t in plan.targets if t.id in visited
                    )
                option.evidenceVersion = content_version(
                    option.model_dump(
                        mode="json",
                        include={
                            "site",
                            "baseline",
                            "conditions",
                            "outbound",
                            "inbound",
                        },
                    )
                )
                response.optionIds[str(site.id)] = option.id
                options.append(option)
            comparison = Comparison(
                createdAt=response.createdAt,
                algorithmVersion=result.policy_version,
                ephemerisVersion=str(result.engine_versions),
                plan=plan,
                request=request,
                catalogueVersion=content_version(
                    [t.model_dump(mode="json") for t in catalogue.values()]
                ),
                catalogue=list(catalogue.values()),
                options=options,
                status="optionsAvailable"
                if any(o.observedMinutes for o in options)
                else "noFit",
                reasons=result.explanations,
            )
            response.comparisonId = comparison.id
            comparison.engineResult = response.model_dump(mode="json")
            db.execute(
                text("""INSERT INTO comparisons(id,plan_id,gear_id,input_version,created_at,result)
                        VALUES(:id,:plan,:gear,:version,:at,CAST(:result AS jsonb))"""),
                {
                    "id": comparison.id,
                    "plan": plan.id,
                    "gear": gear.id,
                    "version": plan.inputVersion,
                    "at": comparison.createdAt,
                    "result": comparison.model_dump_json(),
                },
            )
    return response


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
