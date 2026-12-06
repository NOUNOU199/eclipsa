from datetime import UTC, datetime, timedelta
from uuid import UUID, uuid4

from fastapi import APIRouter, HTTPException
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.auth import Owner
from app.core.contracts import Limit, Offset
from app.db import DB
from app.notifications import enqueue, schedule_departure, withdraw
from app.plans.service import plan_row
from app.scheduling.schemas import Comparison, Option, Slot

from .execution import apply_event
from .field import flight_deck, replan, snapshot
from .schemas import (
    Decision,
    DemoSelection,
    Event,
    FieldInstant,
    Live,
    Revise,
    Revision,
    Selection,
    Summary,
    Trip,
)

router = APIRouter(
    responses={409: {"description": "Trip, event or schedule version conflict"}}
)


def load(
    db: Session, owner: UUID, trip_id: UUID, *, editing: bool = False
) -> tuple[Trip, Option, Comparison]:
    lock = "UPDATE" if editing else "SHARE"
    row = db.execute(
        text(f"""
        SELECT t.progress, t.accepted, c.result FROM trips t
        JOIN plans p ON p.id=t.plan_id JOIN comparisons c ON c.id=t.comparison_id
        WHERE t.id=:id AND p.owner_id=:owner FOR {lock} OF t"""),
        {"id": trip_id, "owner": owner},
    ).one_or_none()
    if row is None:
        raise HTTPException(404, "Trip not found")
    return (
        Trip.model_validate(row.progress),
        Option.model_validate(row.accepted),
        Comparison.model_validate(row.result),
    )


def revisions(
    db: Session, trip_id: UUID, *, pending_only: bool = False
) -> list[Revision]:
    condition = "AND decision='pending'" if pending_only else ""
    rows = db.execute(
        text(f"""SELECT proposal,decision FROM trip_revisions WHERE trip_id=:id
                              {condition} ORDER BY version"""),
        {"id": trip_id},
    )
    return [Revision.model_validate({**r.proposal, "status": r.decision}) for r in rows]


def supersede(db: Session, trip_id: UUID) -> None:
    db.execute(
        text("""UPDATE trip_revisions SET decision='superseded'
                       WHERE trip_id=:id AND decision='pending'"""),
        {"id": trip_id},
    )


@router.get("/plans/{planId}/trips")
def open_trip(planId: UUID, owner: Owner, db: DB) -> Trip | None:
    plan_row(db, owner, planId)
    progress = db.scalar(
        text("SELECT progress FROM trips WHERE plan_id=:id AND finished_at IS NULL"),
        {"id": planId},
    )
    return Trip.model_validate(progress) if progress is not None else None


@router.post("/plans/{planId}/trips", status_code=201)
def select(planId: UUID, request: Selection, owner: Owner, db: DB) -> Trip:
    with db.begin():
        plan = plan_row(db, owner, planId, editing=True)
        raw = db.scalar(
            text("SELECT result FROM comparisons WHERE id=:id AND plan_id=:plan"),
            {"id": request.comparisonId, "plan": planId},
        )
        if raw is None:
            raise HTTPException(404, "Comparison not found")
        run = Comparison.model_validate(raw)
        opt = next((o for o in run.options if o.id == request.optionId), None)
        if opt is None:
            raise HTTPException(404, "Site option not found")
        if (
            plan["input_version"] != request.expectedVersion
            or request.expectedVersion != run.plan.inputVersion
        ):
            raise HTTPException(409, "Run a comparison for the current plan version")
        if not opt.observedMinutes:
            raise HTTPException(422, "Selected option has no feasible observation")
        if db.scalar(
            text("SELECT id FROM trips WHERE plan_id=:id AND finished_at IS NULL"),
            {"id": planId},
        ):
            raise HTTPException(409, "Plan already has an open trip")
        assert run.plan.timeZone
        trip = Trip(
            planId=planId,
            comparisonId=run.id,
            optionId=opt.id,
            timeZone=run.plan.timeZone,
            gearSnapshotId=opt.gearSnapshotId,
            createdAt=datetime.now(UTC),
        )
        db.execute(
            text("""INSERT INTO trips(id,plan_id,comparison_id,created_at,progress,accepted)
           VALUES(:id,:plan,:run,:at,CAST(:trip AS jsonb),CAST(:opt AS jsonb))"""),
            {
                "id": trip.id,
                "plan": planId,
                "run": run.id,
                "at": trip.createdAt,
                "trip": trip.model_dump_json(),
                "opt": opt.model_dump_json(),
            },
        )
        if run.plan.earliestDepartureAt:
            schedule_departure(
                db, owner, trip.id, run.plan.earliestDepartureAt, trip.createdAt
            )
    return trip


@router.post("/plans/{planId}/demo-trips", status_code=201)
def start_demo(planId: UUID, request: DemoSelection, owner: Owner, db: DB) -> Trip:
    """Create an explicitly illustrative live session without a model or scheduler run."""
    with db.begin():
        plan = plan_row(db, owner, planId, editing=True)
        if plan["input_version"] != request.expectedVersion:
            raise HTTPException(409, "Plan version changed. Retrieve the plan first.")
        raw = db.scalar(
            text("SELECT result FROM comparisons WHERE id=:id AND plan_id=:plan"),
            {"id": request.comparisonId, "plan": planId},
        )
        if raw is None:
            raise HTTPException(404, "Comparison not found")
        run = Comparison.model_validate(raw)
        if run.plan.inputVersion != request.expectedVersion:
            raise HTTPException(409, "Run a comparison for the current plan version")
        original = next((o for o in run.options if o.id == request.optionId), None)
        if original is None:
            raise HTTPException(404, "Site option not found")
        if not run.plan.targets:
            raise HTTPException(422, "Add at least one target before starting the demo")
        if db.scalar(
            text("SELECT id FROM trips WHERE plan_id=:id AND finished_at IS NULL"),
            {"id": planId},
        ):
            raise HTTPException(409, "Plan already has an open trip")

        now = datetime.now(UTC).replace(microsecond=0)
        demo = run.model_copy(deep=True)
        demo.id = uuid4()
        demo.createdAt = now
        demo.reasons = list(dict.fromkeys([*demo.reasons, "demoScheduleNotValidated"]))
        option = next(o for o in demo.options if o.id == request.optionId)
        option.scheduleId = uuid4()
        option.readyAt = now
        option.finishBy = now + timedelta(hours=4)
        option.conditions = []
        option.slots = []
        option.assessments = []
        option.reasons = []
        option.warnings = list(
            dict.fromkeys([*option.warnings, "demoScheduleNotValidated"])
        )
        option.mustSeeScheduled = 0
        option.priorityCovered = 0
        option.observedMinutes = 0
        cursor = now
        for target in demo.plan.targets:
            minutes = target.requiredMinutes or 15
            option.slots.append(
                Slot(
                    kind="slew",
                    planTargetId=target.id,
                    startsAt=cursor,
                    endsAt=cursor + timedelta(minutes=2),
                )
            )
            cursor += timedelta(minutes=2)
            option.slots.append(
                Slot(
                    kind="observe",
                    planTargetId=target.id,
                    startsAt=cursor,
                    endsAt=cursor + timedelta(minutes=minutes),
                )
            )
            cursor += timedelta(minutes=minutes)
            option.observedMinutes += minutes
            option.priorityCovered += target.priority or 1
            option.mustSeeScheduled += int(bool(target.mustSee))
        demo.status = "optionsAvailable"
        db.execute(
            text("""INSERT INTO comparisons(id,plan_id,gear_id,input_version,created_at,result)
                   VALUES(:id,:plan,:gear,:version,:at,CAST(:result AS jsonb))"""),
            {
                "id": demo.id,
                "plan": planId,
                "gear": option.gearSnapshotId,
                "version": request.expectedVersion,
                "at": now,
                "result": demo.model_dump_json(),
            },
        )
        trip = Trip(
            planId=planId,
            comparisonId=demo.id,
            optionId=option.id,
            timeZone=demo.plan.timeZone or "UTC",
            gearSnapshotId=option.gearSnapshotId,
            createdAt=now,
        )
        events = [
            Event(
                clientEventId=uuid4(),
                kind="depart",
                occurredAt=now - timedelta(minutes=15),
            ),
            Event(
                clientEventId=uuid4(),
                kind="arrive",
                occurredAt=now - timedelta(minutes=5),
            ),
            Event(clientEventId=uuid4(), kind="ready", occurredAt=now),
        ]
        targets = {target.id: target for target in demo.plan.targets}
        for event in events:
            apply_event(trip, event, targets, option)
        db.execute(
            text("""INSERT INTO trips(id,plan_id,comparison_id,created_at,progress,accepted,
                       session_id,session_started_at)
                   VALUES(:id,:plan,:run,:at,CAST(:trip AS jsonb),CAST(:option AS jsonb),:session,:start)"""),
            {
                "id": trip.id,
                "plan": planId,
                "run": demo.id,
                "at": now,
                "trip": trip.model_dump_json(),
                "option": option.model_dump_json(),
                "session": trip.session.id if trip.session else None,
                "start": trip.session.startedAt if trip.session else None,
            },
        )
        for sequence, event in enumerate(events, start=1):
            db.execute(
                text("""INSERT INTO trip_events(trip_id,client_id,sequence,event)
                       VALUES(:id,:client,:seq,CAST(:event AS jsonb))"""),
                {
                    "id": trip.id,
                    "client": event.clientEventId,
                    "seq": sequence,
                    "event": event.model_dump_json(),
                },
            )
    return trip


@router.post("/trips/{tripId}/events")
def record(tripId: UUID, event: Event, owner: Owner, db: DB) -> Trip:
    with db.begin():
        trip, opt, run = load(db, owner, tripId, editing=True)
        key = {"id": tripId, "client": event.clientEventId}
        prior = db.scalar(
            text(
                "SELECT event FROM trip_events WHERE trip_id=:id AND client_id=:client"
            ),
            key,
        )
        if prior is not None:
            if Event.model_validate(prior) != event:
                raise HTTPException(
                    409, "Client event ID already used for a different action"
                )
            return trip
        apply_event(trip, event, {t.id: t for t in run.plan.targets}, opt)
        db.execute(
            text("""INSERT INTO trip_events(trip_id,client_id,sequence,event)
            VALUES(:id,:client,:seq,CAST(:event AS jsonb))"""),
            {**key, "seq": trip.eventCount, "event": event.model_dump_json()},
        )
        db.execute(
            text("""UPDATE trips SET progress=CAST(:trip AS jsonb),finished_at=:end,
            session_id=:session,session_started_at=:start WHERE id=:id"""),
            {
                "id": tripId,
                "trip": trip.model_dump_json(),
                "end": trip.finishedAt,
                "session": trip.session.id if trip.session else None,
                "start": trip.session.startedAt if trip.session else None,
            },
        )
        supersede(db, tripId)
        withdraw(db, owner, tripId, "scheduleRevisionReady")
        if trip.phase != "saved":
            withdraw(db, owner, tripId, "departureReminder")
        if event.kind == "finish" and trip.session:
            enqueue(
                db,
                owner,
                tripId,
                "sessionCompleted",
                session=trip.session.id,
            )
    return trip


@router.get("/trips/{tripId}/live")
def live(tripId: UUID, owner: Owner, db: DB, at: FieldInstant | None = None) -> Live:
    with db.begin():
        trip, opt, run = load(db, owner, tripId)
        pending = revisions(db, tripId, pending_only=True)
    return flight_deck(
        trip,
        run,
        opt,
        at or trip.finishedAt or datetime.now(UTC),
        next(iter(pending), None),
    )


def check_version(trip: Trip, version: int) -> None:
    if trip.finishedAt or trip.scheduleVersion != version:
        raise HTTPException(409, "Trip closed or accepted schedule version changed")


@router.post("/trips/{tripId}/revisions", status_code=201)
def propose(tripId: UUID, request: Revise, owner: Owner, db: DB) -> Revision:
    with db.begin():
        trip, opt, run = load(db, owner, tripId)
        check_version(trip, request.expectedScheduleVersion)
        if trip.phase not in ("observing", "paused"):
            raise HTTPException(409, "Mark ready to observe before replanning")
        if trip.lastEventAt and request.fromAt < trip.lastEventAt:
            raise HTTPException(409, "Revision precedes a recorded action")
        if trip.exposure and trip.exposure.endsAt <= request.fromAt:
            raise HTTPException(409, "Record the outcome of the overdue exposure first")
    proposed = replan(trip, run, opt, request.fromAt)
    with db.begin():
        current, _, _ = load(db, owner, tripId, editing=True)
        check_version(current, trip.scheduleVersion)
        if current.eventCount != trip.eventCount:
            raise HTTPException(409, "Progress changed during replanning")
        version = db.scalar(
            text(
                "SELECT COALESCE(MAX(version),1)+1 FROM trip_revisions WHERE trip_id=:id"
            ),
            {"id": tripId},
        )
        rev = Revision(
            version=version,
            baseVersion=trip.scheduleVersion,
            eventCount=trip.eventCount,
            reason=request.reason,
            fromAt=request.fromAt,
            schedule=proposed,
        )
        supersede(db, tripId)
        db.execute(
            text("""INSERT INTO trip_revisions(trip_id,version,decision,proposal)
               VALUES(:id,:v,'pending',CAST(:r AS jsonb))"""),
            {"id": tripId, "v": version, "r": rev.model_dump_json()},
        )
        withdraw(db, owner, tripId, "scheduleRevisionReady")
        enqueue(
            db,
            owner,
            tripId,
            "scheduleRevisionReady",
            revision=rev.version,
        )
    return rev


@router.post("/trips/{tripId}/revisions/{version}/decision")
def decide(
    tripId: UUID, version: int, request: Decision, owner: Owner, db: DB
) -> Revision:
    with db.begin():
        trip, _, _ = load(db, owner, tripId, editing=True)
        key = {"id": tripId, "v": version}
        row = db.execute(
            text(
                "SELECT decision,proposal FROM trip_revisions WHERE trip_id=:id AND version=:v"
            ),
            key,
        ).one_or_none()
        if row is None:
            raise HTTPException(404, "Revision not found")
        rev = Revision.model_validate(row.proposal)
        check_version(trip, request.expectedScheduleVersion)
        if (
            row.decision != "pending"
            or rev.baseVersion != trip.scheduleVersion
            or rev.eventCount != trip.eventCount
        ):
            raise HTTPException(409, "Proposal is no longer current")
        if request.decision == "accept":
            trip.scheduleVersion = version
            db.execute(
                text(
                    "UPDATE trips SET accepted=CAST(:opt AS jsonb),progress=CAST(:trip AS jsonb) WHERE id=:id"
                ),
                {
                    **key,
                    "opt": rev.schedule.model_dump_json(),
                    "trip": trip.model_dump_json(),
                },
            )
            rev.status = "accepted"
        else:
            rev.status = "declined"
        db.execute(
            text(
                "UPDATE trip_revisions SET decision=:status WHERE trip_id=:id AND version=:v"
            ),
            {**key, "status": rev.status},
        )
        withdraw(db, owner, tripId, "scheduleRevisionReady")
    return rev


@router.get("/trips/{tripId}/summary")
def summary(tripId: UUID, owner: Owner, db: DB) -> Summary:
    trip, opt, run = load(db, owner, tripId)
    original = next(o for o in run.options if o.id == trip.optionId)
    events = db.scalars(
        text("SELECT event FROM trip_events WHERE trip_id=:id ORDER BY sequence"),
        {"id": tripId},
    )
    return Summary(
        trip=trip,
        targets=run.plan.targets,
        catalogue=run.catalogue,
        gear=snapshot(run, trip),
        original=original,
        accepted=opt,
        events=[Event.model_validate(e) for e in events],
        revisions=revisions(db, tripId),
    )


def history(
    db: Session, owner: UUID, limit: int, offset: int, *, sessions: bool
) -> list[Trip]:
    where = "AND t.session_id IS NOT NULL" if sessions else ""
    order = (
        "t.session_started_at" if sessions else "COALESCE(t.finished_at,t.created_at)"
    )
    rows = db.scalars(
        text(f"""SELECT t.progress FROM trips t JOIN plans p ON p.id=t.plan_id
        WHERE p.owner_id=:owner {where} ORDER BY {order} DESC,t.id DESC LIMIT :lim OFFSET :off"""),
        {"owner": owner, "lim": limit, "off": offset},
    )
    return [Trip.model_validate(r) for r in rows]


@router.get("/me/trips")
def trips(owner: Owner, db: DB, limit: Limit = 50, offset: Offset = 0) -> list[Trip]:
    return history(db, owner, limit, offset, sessions=False)


@router.get("/me/sessions")
def sessions(owner: Owner, db: DB, limit: Limit = 50, offset: Offset = 0) -> list[Trip]:
    return history(db, owner, limit, offset, sessions=True)


def owned_session_trip(sessionId: UUID, owner: UUID, db: Session) -> UUID:
    trip_id = db.scalar(
        text("""SELECT t.id FROM trips t JOIN plans p ON p.id=t.plan_id
                              WHERE p.owner_id=:owner AND t.session_id=:id"""),
        {"owner": owner, "id": sessionId},
    )
    if trip_id is None:
        raise HTTPException(404, "Observing session not found")
    return trip_id


@router.get("/me/sessions/{sessionId}")
def session_detail(sessionId: UUID, owner: Owner, db: DB) -> Summary:
    return summary(owned_session_trip(sessionId, owner, db), owner, db)
