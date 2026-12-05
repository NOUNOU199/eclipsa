from datetime import datetime, timedelta
from typing import Literal
from uuid import UUID, uuid4

from fastapi import APIRouter, HTTPException
from sqlalchemy import text
from sqlalchemy.orm import Session

from .core.auth import Owner
from .core.contracts import Contract, Limit, Offset
from .db import DB

Kind = Literal["departureReminder", "scheduleRevisionReady", "sessionCompleted"]


class Notice(Contract):
    id: UUID
    kind: Kind
    tripId: UUID
    revisionVersion: int | None
    sessionId: UUID | None
    availableAt: datetime
    readAt: datetime | None


class Inbox(Contract):
    items: list[Notice]
    unreadCount: int


class ReadCount(Contract):
    markedRead: int


router = APIRouter(prefix="/me/notifications")

ACTIVE = """
    owner_id=:owner AND withdrawn_at IS NULL
    AND available_at <= transaction_timestamp()
    AND (expires_at IS NULL OR expires_at > transaction_timestamp())
"""
FIELDS = """id, kind, trip_id AS "tripId", revision_version AS "revisionVersion",
    session_id AS "sessionId", available_at AS "availableAt", read_at AS "readAt"
"""


def enqueue(
    db: Session,
    owner: UUID,
    trip: UUID,
    kind: Kind,
    at: datetime | None = None,
    *,
    expires: datetime | None = None,
    revision: int | None = None,
    session: UUID | None = None,
) -> None:
    event_key = kind if revision is None else f"{kind}:{revision}"
    db.execute(
        text("""
            INSERT INTO notifications
                (id, owner_id, trip_id, kind, revision_version, session_id,
                 event_key, available_at, expires_at)
            VALUES (:id, :owner, :trip, :kind, :revision, :session,
                    :key, COALESCE(:at, transaction_timestamp()), :expires)
            ON CONFLICT (trip_id, event_key) DO NOTHING
        """),
        {
            "id": uuid4(),
            "owner": owner,
            "trip": trip,
            "kind": kind,
            "revision": revision,
            "session": session,
            "key": event_key,
            "at": at,
            "expires": expires,
        },
    )


def schedule_departure(
    db: Session, owner: UUID, trip: UUID, departure: datetime, created: datetime
) -> None:
    if departure > created:
        enqueue(
            db,
            owner,
            trip,
            "departureReminder",
            max(created, departure - timedelta(minutes=30)),
            expires=departure + timedelta(hours=1),
        )


def withdraw(db: Session, owner: UUID, trip: UUID, kind: Kind) -> None:
    db.execute(
        text("""
            UPDATE notifications SET withdrawn_at=transaction_timestamp()
            WHERE owner_id=:owner AND trip_id=:trip AND kind=:kind
            AND withdrawn_at IS NULL
        """),
        {"owner": owner, "trip": trip, "kind": kind},
    )


@router.get("")
def inbox(
    owner: Owner,
    db: DB,
    limit: Limit = 50,
    offset: Offset = 0,
    unreadOnly: bool = False,
) -> Inbox:
    params = {"owner": owner, "limit": limit, "offset": offset, "unread": unreadOnly}
    # Both queries in this statement read the same snapshot, including when the page is empty.
    row = db.execute(
        text(f"""
            WITH active AS (
                SELECT {FIELDS} FROM notifications WHERE {ACTIVE}
            ), page AS (
                SELECT * FROM active WHERE NOT :unread OR "readAt" IS NULL
                ORDER BY "availableAt" DESC, id DESC LIMIT :limit OFFSET :offset
            )
            SELECT (SELECT count(*) FROM active WHERE "readAt" IS NULL) AS unread,
                (SELECT COALESCE(jsonb_agg(to_jsonb(page)
                    ORDER BY "availableAt" DESC, id DESC), '[]'::jsonb) FROM page)
                    AS items
        """),
        params,
    ).one()
    return Inbox(
        items=[Notice.model_validate(item) for item in row.items],
        unreadCount=row.unread,
    )


@router.post("/read-all")
def read_all(owner: Owner, db: DB) -> ReadCount:
    with db.begin():
        n = db.scalar(
            text(f"""
                WITH changed AS (
                    UPDATE notifications SET read_at=transaction_timestamp()
                    WHERE {ACTIVE} AND read_at IS NULL RETURNING id
                )
                SELECT count(*) FROM changed
            """),
            {"owner": owner},
        )
    return ReadCount(markedRead=n or 0)


@router.put("/{notificationId}/read")
def mark_read(notificationId: UUID, owner: Owner, db: DB) -> Notice:
    with db.begin():
        row = (
            db.execute(
                text(f"""
                UPDATE notifications SET read_at=COALESCE(read_at, transaction_timestamp())
                WHERE {ACTIVE} AND id=:id RETURNING {FIELDS}
            """),
                {"owner": owner, "id": notificationId},
            )
            .mappings()
            .one_or_none()
        )
        if row is None:
            raise HTTPException(404, "Notification not found")
        return Notice.model_validate(dict(row))
