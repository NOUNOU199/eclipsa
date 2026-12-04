from uuid import UUID, uuid4
from zoneinfo import ZoneInfo

from fastapi import APIRouter, HTTPException, Response
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.auth import Owner
from app.db import DB
from app.scheduling.schemas import Comparison
from app.trips.field import snapshot
from app.trips.routes import load, owned_session_trip
from app.trips.schemas import Trip

from .activities import activity, detail
from .profiles import own_profile
from .schemas import Activity, Card, ObservedTarget, Preview, Publish, ShareOptions

router = APIRouter(prefix="/me/sessions/{sessionId}")


def card_for(trip: Trip, run: Comparison, options: ShareOptions) -> Card:
    session = trip.session
    if trip.phase != "finished" or not session or not session.endedAt:
        raise HTTPException(409, "Sync the finish event before sharing a session")
    requested = {t.id: t.targetId for t in run.plan.targets}
    catalogue = {t.id: t for t in run.catalogue}
    targets = []
    for target_id in dict.fromkeys(requested[key] for key in trip.completed):
        t = catalogue[target_id]
        targets.append(
            ObservedTarget(
                targetId=t.id, name=t.commonName or t.name, sourceId=t.sourceId
            )
        )
    return Card(
        title=options.title,
        observingDate=session.startedAt.astimezone(ZoneInfo(trip.timeZone)).date(),
        activeSeconds=session.recordedActiveSeconds,
        observedTargets=targets,
        caption=options.caption,
        gear=snapshot(run, trip).configuration.instrumentType
        if options.includeGear
        else None,
        broadRegion=options.broadRegion,
    )


def prepare(
    db: Session, owner: UUID, session_id: UUID, options: ShareOptions | None
) -> Preview:
    with db.begin():
        own_profile(db, owner, editing=True)
        row = db.execute(
            text(
                "SELECT preview_id,card FROM share_previews WHERE session_id=:id AND author_id=:owner"
            ),
            {"id": session_id, "owner": owner},
        ).one_or_none()
        if row and options is None:
            return Preview(previewId=row.preview_id, card=row.card)
        trip_id = owned_session_trip(session_id, owner, db)
        trip, _, run = load(db, owner, trip_id)
        card = card_for(trip, run, options or ShareOptions())
        if row and row.card == card.model_dump(mode="json"):
            return Preview(previewId=row.preview_id, card=card)
        preview = Preview(previewId=uuid4(), card=card)
        db.execute(
            text("""INSERT INTO share_previews(session_id,author_id,preview_id,card)
                   VALUES(:id,:owner,:preview,CAST(:card AS jsonb)) ON CONFLICT(session_id)
                   DO UPDATE SET preview_id=EXCLUDED.preview_id,card=EXCLUDED.card"""),
            {
                "id": session_id,
                "owner": owner,
                "preview": preview.previewId,
                "card": card.model_dump_json(),
            },
        )
    return preview


@router.get("/share-preview")
def preview(sessionId: UUID, owner: Owner, db: DB) -> Preview:
    return prepare(db, owner, sessionId, None)


@router.post("/share-preview")
def customize(sessionId: UUID, options: ShareOptions, owner: Owner, db: DB) -> Preview:
    return prepare(db, owner, sessionId, options)


@router.put("/publication")
def publish(sessionId: UUID, body: Publish, owner: Owner, db: DB) -> Activity:
    with db.begin():
        profile = own_profile(db, owner, editing=True)
        params = {
            "id": sessionId,
            "owner": owner,
            "preview": body.previewId,
            "activity": uuid4(),
        }
        owned_session_trip(sessionId, owner, db)
        if not profile.discoverable:
            raise HTTPException(409, "Enable profile discovery before publishing")
        activity_id = db.scalar(
            text("""INSERT INTO publications(id,session_id,author_id,preview_id,card)
            SELECT :activity,session_id,author_id,preview_id,card FROM share_previews
            WHERE session_id=:id AND author_id=:owner AND preview_id=:preview
            ON CONFLICT(session_id) DO UPDATE SET preview_id=EXCLUDED.preview_id,card=EXCLUDED.card
            RETURNING id"""),
            params,
        )
        if activity_id is None:
            raise HTTPException(409, "Review the current preview before publishing")
        return detail(activity_id, owner, db)


@router.get("/publication")
def publication(sessionId: UUID, owner: Owner, db: DB) -> Activity | None:
    owned_session_trip(sessionId, owner, db)
    row = db.execute(
        text("""SELECT v.* FROM visible_activities v JOIN publications p ON p.id=v.id
        WHERE p.session_id=:id AND v.author_id=:owner"""),
        {"id": sessionId, "owner": owner},
    ).one_or_none()
    return activity(row) if row else None


@router.delete("/publication", status_code=204)
def unpublish(sessionId: UUID, owner: Owner, db: DB) -> Response:
    with db.begin():
        own_profile(db, owner, editing=True)
        owned_session_trip(sessionId, owner, db)
        for table in ("share_previews", "publications"):
            db.execute(
                text(f"DELETE FROM {table} WHERE session_id=:id AND author_id=:owner"),
                {"id": sessionId, "owner": owner},
            )
    return Response(status_code=204)
