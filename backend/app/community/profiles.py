from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, HTTPException, Query, Response
from sqlalchemy import text
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.core.auth import Owner
from app.core.contracts import Limit, Offset
from app.db import DB

from .schemas import Handle, MyProfile, Observer, ObserverDetail, ProfileEdit

router = APIRouter()
PUBLIC_FIELDS = 'handle,display_name AS "displayName",avatar_url AS "avatarUrl",bio'


def own_profile(db: Session, owner: UUID, *, editing: bool = False) -> MyProfile:
    if editing:
        db.execute(
            text("INSERT INTO observers(owner_id) VALUES(:id) ON CONFLICT DO NOTHING"),
            {"id": owner},
        )
    lock = "FOR UPDATE" if editing else ""
    row = (
        db.execute(
            text(
                f"SELECT {PUBLIC_FIELDS},discoverable FROM observers WHERE owner_id=:id {lock}"
            ),
            {"id": owner},
        )
        .mappings()
        .one_or_none()
    )
    return MyProfile.model_validate(row) if row else MyProfile()


@router.get("/me/profile")
def mine(owner: Owner, db: DB) -> MyProfile:
    return own_profile(db, owner)


@router.patch("/me/profile")
def edit(body: ProfileEdit, owner: Owner, db: DB) -> MyProfile:
    try:
        with db.begin():
            previous = own_profile(db, owner, editing=True)
            profile = MyProfile.model_validate(
                {**previous.model_dump(), **body.model_dump(exclude_unset=True)}
            )
            if profile.discoverable and not (profile.handle and profile.displayName):
                raise HTTPException(
                    422, "Choose a handle and display name to enable discovery"
                )
            db.execute(
                text("""UPDATE observers SET handle=:handle,display_name=:displayName,
                avatar_url=:avatarUrl,bio=:bio,discoverable=:discoverable WHERE owner_id=:owner"""),
                {**profile.model_dump(mode="json"), "owner": owner},
            )
            if previous.discoverable and not profile.discoverable:
                for table in ("publications", "share_previews"):
                    db.execute(
                        text(f"DELETE FROM {table} WHERE author_id=:owner"),
                        {"owner": owner},
                    )
    except IntegrityError as exc:
        if getattr(exc.orig, "sqlstate", None) == "23505":
            raise HTTPException(409, "Handle already in use") from None
        raise
    return profile


@router.get("/observers")
def search(
    owner: Owner,
    db: DB,
    q: Annotated[str, Query(max_length=80)] = "",
    limit: Limit = 25,
    offset: Offset = 0,
) -> list[Observer]:
    rows = db.execute(
        text(f"""SELECT {PUBLIC_FIELDS} FROM observers WHERE discoverable
        AND (strpos(handle,lower(:q))>0 OR strpos(lower(display_name),lower(:q))>0)
        ORDER BY handle LIMIT :lim OFFSET :off"""),
        {"q": q, "lim": limit, "off": offset},
    ).mappings()
    return [Observer.model_validate(r) for r in rows]


@router.get("/observers/{handle}")
def observer(handle: Handle, owner: Owner, db: DB) -> ObserverDetail:
    row = (
        db.execute(
            text(f"""SELECT {PUBLIC_FIELDS}, EXISTS(SELECT 1 FROM follows
        WHERE author_id=owner_id AND follower_id=:owner) AS following
        FROM observers WHERE handle=:handle AND discoverable"""),
            {"owner": owner, "handle": handle},
        )
        .mappings()
        .one_or_none()
    )
    if row is None:
        raise HTTPException(404, "Observer unavailable")
    return ObserverDetail.model_validate(row)


@router.put("/me/following/{handle}", status_code=204)
def follow(handle: Handle, owner: Owner, db: DB) -> Response:
    with db.begin():
        author = db.scalar(
            text(
                "SELECT owner_id FROM observers WHERE handle=:handle AND discoverable FOR SHARE"
            ),
            {"handle": handle},
        )
        if author is None:
            raise HTTPException(404, "Observer unavailable")
        if author == owner:
            raise HTTPException(422, "Choose another observer to follow")
        db.execute(
            text("INSERT INTO follows VALUES(:owner,:author) ON CONFLICT DO NOTHING"),
            {"owner": owner, "author": author},
        )
    return Response(status_code=204)


@router.delete("/me/following/{handle}", status_code=204)
def unfollow(handle: Handle, owner: Owner, db: DB) -> Response:
    with db.begin():
        db.execute(
            text("""DELETE FROM follows USING observers WHERE follower_id=:owner
                       AND author_id=owner_id AND handle=:handle"""),
            {"owner": owner, "handle": handle},
        )
    return Response(status_code=204)
