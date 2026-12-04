from datetime import datetime
from uuid import UUID

from fastapi import APIRouter, HTTPException
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.auth import Owner
from app.core.contracts import Limit
from app.db import DB

from .profiles import observer
from .schemas import Activity, ActivityPage, Handle, Observer

router = APIRouter()


def activity(row) -> Activity:
    return Activity(
        id=row.id,
        publishedAt=row.published_at,
        card=row.card,
        author=Observer(
            handle=row.handle,
            displayName=row.display_name,
            avatarUrl=row.avatar_url,
            bio=row.bio,
        ),
    )


def page(
    db: Session, owner: UUID, limit: int, cursor: str | None, handle: str | None = None
) -> ActivityPage:
    if handle is None:
        scope = "EXISTS(SELECT 1 FROM follows f WHERE f.follower_id=:owner AND f.author_id=v.author_id)"
    else:
        scope = "v.handle=:handle"
    params: dict[str, object] = {"owner": owner, "handle": handle, "lim": limit + 1}
    boundary = ""
    if cursor is not None:
        try:
            stamp, key = cursor.split("~")
            at = datetime.fromisoformat(stamp)
            if at.tzinfo is None:
                raise ValueError
            params.update(stamp=at, key=UUID(key))
        except (ValueError, OverflowError):
            raise HTTPException(422, "Invalid activity cursor") from None
        boundary = "AND (v.published_at,v.id)<(:stamp,:key)"
    rows = db.execute(
        text(f"""SELECT v.* FROM visible_activities v WHERE {scope} {boundary}
        ORDER BY v.published_at DESC,v.id DESC LIMIT :lim"""),
        params,
    ).all()
    items = [activity(r) for r in rows[:limit]]
    after = (
        f"{items[-1].publishedAt.isoformat()}~{items[-1].id}"
        if len(rows) > limit
        else None
    )
    return ActivityPage(items=items, nextCursor=after)


@router.get("/feed")
def feed(
    owner: Owner, db: DB, limit: Limit = 25, cursor: str | None = None
) -> ActivityPage:
    return page(db, owner, limit, cursor)


@router.get("/observers/{handle}/activities")
def author_activity(
    handle: Handle, owner: Owner, db: DB, limit: Limit = 25, cursor: str | None = None
) -> ActivityPage:
    observer(handle, owner, db)
    return page(db, owner, limit, cursor, handle)


@router.get("/activities/{activityId}")
def detail(activityId: UUID, owner: Owner, db: DB) -> Activity:
    row = db.execute(
        text("SELECT * FROM visible_activities WHERE id=:id"), {"id": activityId}
    ).one_or_none()
    if row is None:
        raise HTTPException(404, "Activity unavailable")
    return activity(row)
