"""Apply one validated observer action to the private trip record."""

from datetime import timedelta
from uuid import UUID

from fastapi import HTTPException

from app.plans.schemas import SavedTarget
from app.scheduling.schemas import Option, Slot

from .schemas import Event, ObservingSession, Phase, Trip

TRANSITIONS: dict[str, tuple[set[Phase], Phase]] = {
    "depart": ({"saved"}, "traveling"),
    "reachParking": ({"traveling"}, "walking"),
    "arrive": ({"saved", "traveling", "walking"}, "arrived"),
    "ready": ({"arrived"}, "observing"),
    "pause": ({"observing"}, "paused"),
    "resume": ({"paused"}, "observing"),
}


def apply_event(
    trip: Trip, event: Event, targets: dict[UUID, SavedTarget], accepted: Option
) -> None:
    at, kind, target = event.occurredAt, event.kind, event.planTargetId
    if trip.finishedAt or (trip.lastEventAt and at < trip.lastEventAt):
        raise HTTPException(
            409, "Trip closed or event predates the latest recorded action"
        )
    if target and target not in targets:
        raise HTTPException(422, "Unknown plan target")
    if target and (target in trip.completed or target in trip.skipped):
        raise HTTPException(409, "Target already recorded")
    if trip.exposure:
        closing = (
            kind in ("interruptExposure", "complete")
            and target == trip.exposure.planTargetId
        )
        if closing:
            trip.exposure = None
        elif kind in (
            "pause",
            "finish",
            "cancel",
            "startExposure",
            "interruptExposure",
            "complete",
            "skip",
        ):
            raise HTTPException(
                409, "Complete or explicitly interrupt the running exposure first"
            )
    elif kind == "interruptExposure":
        raise HTTPException(409, "No running exposure")
    if kind in TRANSITIONS:
        allowed, destination = TRANSITIONS[kind]
        if trip.phase not in allowed:
            raise HTTPException(409, f"Cannot {kind} while {trip.phase}")
        trip.phase = destination
    elif kind in ("finish", "cancel"):
        trip.phase = "finished" if kind == "finish" else "cancelled"
        trip.finishedAt = at
    elif kind != "note" and trip.phase != "observing":
        raise HTTPException(409, "Start or resume observing first")
    if kind == "ready":
        trip.session = ObservingSession(startedAt=at, activeSince=at)
    session = trip.session
    if session:
        if kind == "resume":
            session.activeSince = at
        if kind in ("pause", "finish", "cancel") and session.activeSince:
            session.recordedActiveSeconds += (at - session.activeSince).total_seconds()
            session.activeSince = None
        if trip.finishedAt:
            session.endedAt = at
    if kind == "reportObstruction":
        assert event.sector
        trip.obstructions.append(event.sector)
    if target:
        if kind == "complete":
            trip.completed.append(target)
        elif kind == "skip":
            trip.skipped.append(target)
        elif kind == "startExposure":
            if not any(
                s.planTargetId == target and s.kind == "observe" for s in accepted.slots
            ):
                raise HTTPException(409, "Target has no accepted observation slot")
            minutes = targets[target].requiredMinutes
            assert minutes
            trip.exposure = Slot(
                kind="observe",
                startsAt=at,
                endsAt=at + timedelta(minutes=minutes),
                planTargetId=target,
            )
    trip.eventCount += 1
    trip.lastEventAt = at
