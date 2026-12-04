"""Schedule whole observations in the usable intervals for one candidate."""

from datetime import datetime, timedelta
from math import ceil
from uuid import UUID

from app.catalog import Target
from app.environment.limits import Limits, assess
from app.environment.providers import Conditions
from app.equipment import Gear
from app.plans.schemas import SavedTarget

from .geometry import MINUTE, NightSky
from .schemas import Assessment, Interval, Option, Slot


def minute_ceiling(at: datetime) -> datetime:
    floor = at.replace(second=0, microsecond=0)
    return floor if at == floor else floor + MINUTE


def intervals(start: datetime, issues: list[str | None]) -> list[Interval]:
    windows = []
    opened = None
    for index, reason in enumerate([*issues, "end"]):
        at = start + index * MINUTE
        if reason is None and opened is None:
            opened = at
        elif reason is not None and opened is not None:
            windows.append(Interval(startsAt=opened, endsAt=at))
            opened = None
    return windows


def first_fit(
    windows: list[Interval],
    taken: list[Slot],
    ready: datetime,
    preparation: timedelta,
    duration: timedelta,
) -> datetime | None:
    # Reserve the prep interval as well as the observation when filling a gap.
    for window in windows:
        start = max(ready, window.startsAt - preparation)
        for slot in taken:
            if slot.endsAt <= start:
                continue
            if start + preparation + duration <= slot.startsAt:
                break
            start = slot.endsAt
        if start + preparation + duration <= window.endsAt:
            return start
    return None


def weather_block(limits: Limits, conditions: Conditions) -> str | None:
    if limits.wind == "exceedsLimit":
        return "windLimit"
    values = conditions.measurements
    if values and (values.precipitationMm or 0) > 0:
        return "precipitation"
    if values and (values.cloudCoverPct or 0) >= 85:
        return "cloudCover"
    return None


def schedule(
    option: Option,
    targets: list[SavedTarget],
    catalogue: dict[UUID, Target],
    gear: Gear,
) -> None:
    assert option.readyAt and option.finishBy
    start = minute_ceiling(option.readyAt)
    count = max(0, int((option.finishBy - start) // MINUTE))
    sky = NightSky(option.site)
    weather = {}
    warnings = set(option.warnings)
    for hour in option.conditions:
        limits = assess(gear, hour.measurements, [], None, None)
        weather[hour.validAt] = weather_block(limits, hour)
        if hour.sourceKind != "liveForecast" or hour.status != "available":
            warnings.add("provisionalWeather")
        if limits.wind == "incomplete":
            warnings.add("windUncertain")
        if limits.condensationWatch:
            warnings.add("dewWatch")
    flip = (
        gear.flipRequired
        if gear.instrumentType not in ("binoculars", "nakedEye")
        else False
    )
    if flip is None:
        warnings.add("mountFlipUnverified")
    if any(t.technique == "photo" for t in targets) and gear.tracking is None:
        warnings.add("trackingUnverified")
    if option.site.skylineCoverage != "complete":
        warnings.add("partialOrUnknownSkyline")
    if option.baseline.status == "unknown":
        warnings.add("unknownBaseline")
    option.warnings = sorted(warnings)
    # Earliest expiring targets break ties within a priority class.
    ordered = sorted(
        targets,
        key=lambda t: (
            not t.mustSee,
            -(t.priority or 1),
            t.eventWindowEnd or option.finishBy,
            str(t.id),
        ),
    )
    for t in ordered:
        assert t.requiredMinutes
        assessment = Assessment(planTargetId=t.id)
        option.assessments.append(assessment)
        if t.technique == "photo" and (
            gear.instrumentType == "nakedEye" or gear.tracking is False
        ):
            assessment.reasons = ["imagingSetupUnsupported"]
            continue
        if flip and gear.flipMinutes is None:
            assessment.reasons = ["unknownFlipDuration"]
            continue
        issues = []
        for i, reason in enumerate(
            sky.cells(
                catalogue[t.targetId],
                start,
                count,
                t.technique == "photo",
                gear.flipMinutes if flip else None,
            )
        ):
            cell_start = start + i * MINUTE
            if (t.eventWindowStart and cell_start < t.eventWindowStart) or (
                t.eventWindowEnd and cell_start + MINUTE > t.eventWindowEnd
            ):
                reason = "outsideEventWindow"
            issues.append(reason or weather.get(cell_start.replace(minute=0)))
        assessment.usable = intervals(start, issues)
        slew = timedelta(seconds=ceil(gear.slewSeconds or 0))
        # Reserve repositioning on each new pointing for a flip-capable mount.
        mount = timedelta(minutes=gear.flipMinutes or 0) if flip else timedelta()
        duration = t.requiredMinutes * MINUTE
        at = first_fit(assessment.usable, option.slots, start, slew + mount, duration)
        if at is None:
            assessment.reasons = sorted({s for s in issues if s})
            fits = any(w.endsAt - w.startsAt >= duration for w in assessment.usable)
            assessment.reasons.append(
                "occupiedOrTransitionTime" if fits else "noContinuousWindow"
            )
            continue
        for kind, length in (("slew", slew), ("flip", mount), ("observe", duration)):
            if length:
                option.slots.append(
                    Slot(kind=kind, startsAt=at, endsAt=at + length, planTargetId=t.id)
                )
                at += length
        option.slots.sort(key=lambda s: s.startsAt)
        assessment.outcome = "scheduled"
        option.mustSeeScheduled += int(bool(t.mustSee))
        option.priorityCovered += t.priority or 1
        option.observedMinutes += t.requiredMinutes


def rank_key(option: Option):
    travel = option.outbound.durationSeconds if option.outbound else None
    return (
        -option.mustSeeScheduled,
        -option.priorityCovered,
        -option.observedMinutes,
        len(option.warnings),
        option.baseline.estimatedBortle
        if option.baseline.estimatedBortle is not None
        else 10,
        travel if travel is not None else float("inf"),
        str(option.site.id),
    )
