from datetime import datetime, timedelta
from uuid import uuid4

from app.environment.astronomy import sky_at
from app.environment.limits import assess
from app.environment.providers import Conditions, forecast_hours
from app.plans.schemas import Snapshot
from app.scheduling.geometry import MINUTE, NightSky
from app.scheduling.planner import schedule, weather_block
from app.scheduling.schemas import Comparison, Option
from app.scheduling.service import content_version

from .schemas import Live, Pointing, Revision, Trip


def snapshot(run: Comparison, trip: Trip) -> Snapshot:
    return next(g for g in run.plan.gearSnapshots if g.id == trip.gearSnapshotId)


def weather(run: Comparison, option: Option, hours: list[datetime]) -> list[Conditions]:
    if run.request.weather == "live":
        return forecast_hours(option.site.lat, option.site.lon, hours)
    return [c for c in option.conditions if c.validAt in hours]


def hours_between(start: datetime, end: datetime) -> list[datetime]:
    hour = start.replace(minute=0, second=0, microsecond=0)
    hours = []
    while hour < end:
        hours.append(hour)
        hour += timedelta(hours=1)
    return hours


def replan(trip: Trip, run: Comparison, accepted: Option, at: datetime) -> Option:
    assert accepted.finishBy and run.plan.earliestDepartureAt
    start = max(at, run.plan.earliestDepartureAt)
    frozen = next(o for o in run.options if o.id == trip.optionId)
    option = frozen.model_copy(deep=True)
    option.site.horizonSectors.extend(trip.obstructions)
    option.scheduleId = uuid4()
    option.readyAt = start
    option.slots = []
    option.assessments = []
    option.reasons = []
    option.mustSeeScheduled = option.priorityCovered = option.observedMinutes = 0
    excluded = set(trip.completed + trip.skipped)
    if trip.exposure:
        option.slots.append(trip.exposure)
        assert trip.exposure.planTargetId
        excluded.add(trip.exposure.planTargetId)
    remaining = [t for t in run.plan.targets if t.id not in excluded]
    option.conditions = weather(run, frozen, hours_between(start, accepted.finishBy))
    option.warnings = [
        w for w in frozen.warnings if w == "accessNeedsRequireConfirmation"
    ]
    schedule(
        option,
        remaining,
        {t.id: t for t in run.catalogue},
        snapshot(run, trip).configuration,
    )
    if remaining and not option.observedMinutes:
        option.reasons.append("noRequestedBlockFits")

    option.evidenceVersion = content_version(
        option.model_dump(
            mode="json",
            include={
                "conditions",
                "site",
                "baseline",
                "outbound",
                "inbound",
                "walkMinutes",
                "accessPoint",
            },
        )
    )
    return option


def flight_deck(
    trip: Trip, run: Comparison, opt: Option, at: datetime, pending: Revision | None
) -> Live:
    done = set(trip.completed + trip.skipped)
    slots = [s for s in opt.slots if s.planTargetId not in done]
    now = upcoming = None
    if trip.phase == "observing":
        now = trip.exposure or next(
            (s for s in slots if s.startsAt <= at < s.endsAt), None
        )
    if not trip.finishedAt:
        after = max(at, now.endsAt) if now else at
        upcoming = next(
            (
                s
                for s in slots
                if s.startsAt >= after
                and (not now or s != now)
                and (not trip.exposure or s.planTargetId != trip.exposure.planTargetId)
            ),
            None,
        )
    # Start from the comparison's skyline because a revision already includes reports.
    site = next(o.site for o in run.options if o.id == trip.optionId).model_copy(
        deep=True
    )
    site.horizonSectors.extend(trip.obstructions)
    hour = at.replace(minute=0, second=0, microsecond=0)
    hours = [hour]
    if opt.readyAt and opt.finishBy and opt.readyAt <= at < opt.finishBy:
        hours = hours_between(at, opt.finishBy)
    evidence = (
        [c for c in opt.conditions if c.validAt in hours]
        if trip.finishedAt
        else weather(run, opt, hours)
    )
    cond = next((c for c in evidence if c.validAt == hour), None)
    age = None
    basis = None
    if cond and cond.status == "available":
        if cond.issuedAt:
            stamp, basis = cond.issuedAt, "issuedAt"
        elif cond.fetchedAt:
            stamp, basis = cond.fetchedAt, "fetchedAt"
        else:
            stamp, basis = cond.validAt, "validAt"
        age = max(0, int((at - stamp).total_seconds()))
    gear = snapshot(run, trip).configuration
    point = None
    usable = 0
    warnings = set(opt.warnings)
    if cond is None or cond.status != "available":
        warnings.add("weatherUnavailable")
    elif cond.sourceKind == "organizerRecord":
        warnings.add("provisionalWeather")
    action = now or upcoming
    alt = az = None
    if action and action.planTargetId:
        req = next(t for t in run.plan.targets if t.id == action.planTargetId)
        obj = next(t for t in run.catalogue if t.id == req.targetId)
        sky = sky_at(
            site.lat,
            site.lon,
            site.elevationMeters or 0,
            at,
            fixed=(obj.raDegrees, obj.decDegrees),
        )
        alt, az = sky.targetAltitudeDeg, sky.targetAzimuthDeg
        assert alt is not None and az is not None
        point = Pointing(planTargetId=req.id, altitudeDeg=alt, azimuthDeg=az)
        if (
            opt.finishBy
            and opt.readyAt
            and opt.readyAt <= at < opt.finishBy
            and (req.eventWindowStart is None or req.eventWindowStart <= at)
        ):
            end = min(opt.finishBy, req.eventWindowEnd or opt.finishBy)
            count = max(0, int((end - at) // MINUTE))
            blocked = {
                c.validAt
                for c in evidence
                if weather_block(assess(gear, c.measurements, [], None, None), c)
            }
            for index, reason in enumerate(
                NightSky(site).cells(
                    obj,
                    at,
                    count,
                    req.technique == "photo",
                    gear.flipMinutes if gear.flipRequired else None,
                )
            ):
                cell = at + index * MINUTE
                last = cell + MINUTE - timedelta(microseconds=1)
                if reason or any(
                    t.replace(minute=0, second=0, microsecond=0) in blocked
                    for t in (cell, last)
                ):
                    break
                usable += 1
    limits = assess(
        gear, cond.measurements if cond else None, site.horizonSectors, alt, az
    )
    actions = []
    if limits.condensationWatch:
        actions.append("checkOpticsForDew")
    if now and now.kind == "slew":
        actions.append("pointInstrumentAtTarget")
    if now and now.kind == "flip":
        actions.append("performMeridianFlip")
    if limits.wind == "exceedsLimit":
        actions.append("secureInstrument")
    if limits.targetSkyline in ("blocked", "belowHorizon") or (
        cond and weather_block(limits, cond)
    ):
        usable = 0
        if now:
            warnings.add("currentSlotUnusable")
    if now and now.kind == "observe" and not usable:
        warnings.add("currentSlotUnusable")
    if trip.exposure and at >= trip.exposure.endsAt:
        warnings.add("confirmExposureOutcome")
    return Live(
        at=at,
        trip=trip,
        accepted=opt,
        now=now,
        next=upcoming,
        pointing=point,
        usableMinutes=usable,
        weather=cond,
        weatherAgeSeconds=age,
        weatherAgeBasis=basis,
        equipment=limits,
        equipmentActions=actions,
        warnings=sorted(warnings),
        pending=pending,
    )
