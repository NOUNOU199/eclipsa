import hashlib
import json
from datetime import UTC, date, datetime, timedelta
from uuid import UUID
from zoneinfo import ZoneInfo

import ephem  # type: ignore[import-untyped]
from fastapi import HTTPException
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.catalog import catalog_target
from app.core.contracts import Coordinates
from app.core.settings import settings
from app.environment.darkness import baseline_at
from app.environment.providers import drive, forecast_hours
from app.environment.routes import organizer_weather
from app.plans.schemas import Fixed, Nearby, SavedPlan, SearchArea, Snapshot
from app.plans.service import plan_row, saved_plan
from app.sites import NearbySite, Site, nearby_sites, visible_site

from .geometry import MINUTE
from .planner import rank_key, schedule
from .schemas import Assessment, Compare, Comparison, Option, Slot


def content_version(value: object) -> str:
    encoded = json.dumps(value, sort_keys=True, separators=(",", ":"), allow_nan=False)
    return "sha256:" + hashlib.sha256(encoded.encode()).hexdigest()


def candidate_sites(
    db: Session, owner: UUID, plan: SavedPlan, limit: int
) -> list[Site]:
    selection = plan.siteSelection
    if isinstance(selection, Fixed):
        return [visible_site(db, selection.siteId, owner)]
    assert isinstance(selection, Nearby) and plan.origin is not None
    areas = selection.areas
    if not areas:
        assert selection.radiusKm is not None
        areas = [SearchArea(**plan.origin.model_dump(), radiusKm=selection.radiusKm)]
    closest: dict[UUID, NearbySite] = {}
    for area in areas:
        for site in nearby_sites(db, owner, area.lat, area.lon, area.radiusKm, limit):
            if site.id not in closest or site.distanceKm < closest[site.id].distanceKm:
                closest[site.id] = site
    ordered = sorted(closest.values(), key=lambda site: (site.distanceKm, site.id))
    return [
        Site.model_validate(s.model_dump(exclude={"distanceKm"}))
        for s in ordered[:limit]
    ]


def validate(
    plan: SavedPlan, request: Compare
) -> tuple[datetime, datetime, Snapshot, int]:
    if plan.inputVersion != request.expectedVersion:
        raise HTTPException(409, "Plan version changed")
    missing = [
        k
        for k in (
            "origin",
            "timeZone",
            "earliestDepartureAt",
            "siteSelection",
            "currentGearId",
        )
        if getattr(plan, k) is None
    ]
    if not plan.latestFinishAt and not plan.latestReturnAt:
        missing.append("latestFinishAt or latestReturnAt")
    if plan.latestReturnAt and request.packMinutes is None:
        missing.append("packMinutes")
    if isinstance(plan.siteSelection, Nearby):
        if not plan.siteSelection.areas and plan.siteSelection.radiusKm is None:
            missing.append("siteSelection.radiusKm")
        if plan.maxTravelMinutes is None and not (
            plan.siteSelection.areas and plan.latestReturnAt
        ):
            missing.append("maxTravelMinutes")
    if not plan.targets:
        missing.append("targets")
    for target in plan.targets:
        for k in ("requiredMinutes", "technique", "priority", "mustSee"):
            if getattr(target, k) is None:
                missing.append(f"targets.{target.id}.{k}")
    if missing:
        raise HTTPException(422, "Complete comparison inputs: " + ", ".join(missing))
    gear = next(g for g in plan.gearSnapshots if g.id == plan.currentGearId)
    setup = (
        request.setupMinutes
        if request.setupMinutes is not None
        else gear.configuration.setupMinutes
    )
    if setup is None and gear.configuration.instrumentType != "nakedEye":
        raise HTTPException(422, "Supply setupMinutes")
    if (
        gear.configuration.slewSeconds is None
        and gear.configuration.instrumentType != "nakedEye"
    ):
        raise HTTPException(422, "Supply gear.slewSeconds before comparing")
    start = plan.earliestDepartureAt
    end = plan.latestFinishAt or plan.latestReturnAt
    assert start and end
    if (
        end - start > timedelta(days=1)
        or len(plan.targets) > 20
        or start.year < 1900
        or end.year > 2100
    ):
        raise HTTPException(
            422,
            "Compare up to 20 targets over one night (24 hours maximum), in years 1900–2100",
        )
    return start, end, gear, setup or 0


def travel(
    option: Option,
    plan: SavedPlan,
    request: Compare,
    start: datetime,
    end: datetime,
    setup: int,
) -> None:
    assert plan.origin
    site = option.site
    point = Coordinates(lat=site.lat, lon=site.lon)
    approach = request.access.get(site.id)
    walk = None
    if approach:
        parking = approach.point
        walk = approach.walkMinutes
    elif plan.origin == point:
        parking = point
        walk = 0
    elif site.accessPoints:
        parking = Coordinates(
            lat=site.accessPoints[0].lat, lon=site.accessPoints[0].lon
        )
        if parking == point:
            walk = 0
    else:
        option.reasons.append("unknownAccessPoint")
        return
    option.accessPoint = parking
    option.walkMinutes = walk
    if walk is None:
        option.reasons.append("unknownWalkDuration")
        return
    endpoint = settings().routing_base_url
    option.outbound = drive(plan.origin, parking, endpoint)
    seconds = option.outbound.durationSeconds
    if seconds is None:
        option.reasons.append("outboundRouteUnavailable")
        return
    if (
        plan.maxTravelMinutes is not None
        and seconds + walk * 60 > plan.maxTravelMinutes * 60
    ):
        option.reasons.append("travelBudgetExceeded")
        return
    arrival = start + timedelta(seconds=seconds, minutes=walk)
    option.readyAt = arrival + setup * MINUTE
    if plan.latestReturnAt:
        option.inbound = drive(parking, plan.origin, endpoint)
        if option.inbound.durationSeconds is None:
            option.reasons.append("returnRouteUnavailable")
            return
        end = min(
            end,
            plan.latestReturnAt
            - timedelta(
                seconds=option.inbound.durationSeconds,
                minutes=walk + (request.packMinutes or 0),
            ),
        )
    option.finishBy = end
    if option.readyAt >= end:
        option.reasons.append("noTimeAfterTravelAndSetup")
    elif setup:
        option.slots.append(Slot(kind="setup", startsAt=arrival, endsAt=option.readyAt))


def select_night(plan: SavedPlan, night: date | None) -> SavedPlan:
    if night is None:
        return plan
    zone = ZoneInfo(plan.timeZone or "UTC")
    window = next(
        (
            n
            for n in plan.candidateNights
            if n.earliestDepartureAt.astimezone(zone).date() == night
        ),
        None,
    )
    if window:
        return plan.model_copy(update=window.model_dump())
    if (
        not plan.candidateNights
        and plan.earliestDepartureAt
        and (plan.earliestDepartureAt.astimezone(zone).date() == night)
    ):
        return plan
    raise HTTPException(422, "Choose a date saved on this plan")


def compare(
    db: Session, owner: UUID, plan_id: UUID, request: Compare, night: date | None = None
) -> Comparison:
    created = datetime.now(UTC)
    with db.begin():
        # One MVCC snapshot for plan, children, catalogue, skyline and organizer observations.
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
        plan = select_night(saved_plan(db, row), night)
        start, end, gear, setup = validate(plan, request)
        assert plan.origin
        catalogue = {
            key: catalog_target(key, db)
            for key in sorted({t.targetId for t in plan.targets})
        }
        candidates = candidate_sites(db, owner, plan, request.candidateLimit)
        if request.access.keys() - {s.id for s in candidates}:
            raise HTTPException(
                422, "Access overrides must belong to the candidate shortlist"
            )
        hour = start.replace(minute=0, second=0, microsecond=0)
        hours = []
        while hour < end:
            hours.append(hour)
            hour += timedelta(hours=1)
        options = [
            Option(
                site=s,
                gearSnapshotId=gear.id,
                baseline=baseline_at(db, s.lat, s.lon),
                conditions=[organizer_weather(db, s, h) for h in hours]
                if request.weather == "organizer"
                else [],
            )
            for s in candidates
        ]
    for option in options:
        travel(option, plan, request, start, end, setup)
        if option.reasons:
            option.assessments = [
                Assessment(planTargetId=t.id, reasons=list(option.reasons))
                for t in plan.targets
            ]
            continue
        if request.weather == "live":
            option.conditions = forecast_hours(option.site.lat, option.site.lon, hours)
        if plan.accessNeeds:
            option.warnings.append("accessNeedsRequireConfirmation")
        schedule(option, plan.targets, catalogue, gear.configuration)
        if not option.observedMinutes:
            option.reasons.append("noRequestedBlockFits")
    options.sort(key=rank_key)
    for rank, option in enumerate(options, 1):
        option.rank = rank
        option.evidenceVersion = content_version(
            option.model_dump(
                mode="json",
                include={
                    "site",
                    "baseline",
                    "conditions",
                    "outbound",
                    "inbound",
                    "accessPoint",
                    "walkMinutes",
                },
            )
        )
    fits = any(option.observedMinutes for option in options)
    result = Comparison(
        createdAt=created,
        algorithmVersion="fixed-sky-minute-v1",
        ephemerisVersion=f"PyEphem {ephem.__version__}; J2000; geometric",
        plan=plan,
        request=request,
        catalogueVersion=content_version(
            [t.model_dump(mode="json") for t in catalogue.values()]
        ),
        catalogue=list(catalogue.values()),
        options=options,
        status="optionsAvailable" if fits else "noFit",
        reasons=[]
        if fits
        else ["noCandidateInRadius" if not options else "noRequestedBlockFits"],
    )
    with db.begin():
        # Reject stale work if the plan changed while routing or scheduling.
        if plan_row(db, owner, plan_id)["input_version"] != request.expectedVersion:
            raise HTTPException(409, "Plan changed during comparison")
        db.execute(
            text("""INSERT INTO comparisons(id,plan_id,gear_id,input_version,created_at,result)
                           VALUES(:id,:plan,:gear,:version,:at,CAST(:result AS jsonb))"""),
            {
                "id": result.id,
                "plan": plan_id,
                "gear": gear.id,
                "version": plan.inputVersion,
                "at": created,
                "result": result.model_dump_json(),
            },
        )
    return result
