import json
from typing import Annotated
from uuid import UUID, uuid4

from fastapi import APIRouter, HTTPException
from pydantic import Field
from sqlalchemy import text
from sqlalchemy.orm import Session

from .core.auth import Owner
from .core.contracts import Contract, Label, Limit, Offset
from .db import DB
from .equipment import Gear

router = APIRouter(prefix="/me/equipment")
COLUMNS = 'id,name,configuration,preset_id AS "presetId",version'


class NewProfile(Contract):
    name: Label
    presetId: UUID | None = None
    configuration: Gear | None = None


class ProfileEdit(Contract):
    expectedVersion: Annotated[int, Field(ge=1)]
    name: Label
    configuration: Gear


class Profile(Contract):
    id: UUID
    name: str
    configuration: Gear
    presetId: UUID | None
    version: int


def owned_profile(
    db: Session, owner: UUID, profile_id: UUID, *, lock: bool = False
) -> Profile:
    row = (
        db.execute(
            text(
                f"SELECT {COLUMNS} FROM equipment_profiles WHERE owner_id=:owner AND id=:id"
                + (" FOR UPDATE" if lock else "")
            ),
            {"owner": owner, "id": profile_id},
        )
        .mappings()
        .one_or_none()
    )
    if row is None:
        raise HTTPException(404, "Equipment profile not found")
    return Profile.model_validate(row)


@router.post("", status_code=201)
def create_profile(body: NewProfile, owner: Owner, db: DB) -> Profile:
    with db.begin():
        config = None
        if body.presetId:
            config = db.scalar(
                text("SELECT data FROM presets WHERE id=:id"), {"id": body.presetId}
            )
            if config is None:
                raise HTTPException(404, "Preset not found")
        if body.configuration:
            config = body.configuration.model_dump()
        if config is None:
            raise HTTPException(422, "Supply configuration or presetId")
        key = uuid4()
        db.execute(
            text(
                "INSERT INTO equipment_profiles(id,owner_id,name,configuration,preset_id) VALUES(:id,:owner,:name,CAST(:config AS jsonb),:preset)"
            ),
            {
                "id": key,
                "owner": owner,
                "name": body.name,
                "config": json.dumps(config),
                "preset": body.presetId,
            },
        )
        return owned_profile(db, owner, key)


@router.get("")
def list_profiles(
    owner: Owner, db: DB, limit: Limit = 50, offset: Offset = 0
) -> list[Profile]:
    rows = db.execute(
        text(
            f"SELECT {COLUMNS} FROM equipment_profiles WHERE owner_id=:owner ORDER BY id LIMIT :limit OFFSET :offset"
        ),
        {"owner": owner, "limit": limit, "offset": offset},
    ).mappings()
    return [Profile.model_validate(r) for r in rows]


@router.get("/{profileId}")
def get_profile(profileId: UUID, owner: Owner, db: DB) -> Profile:
    return owned_profile(db, owner, profileId)


@router.put("/{profileId}")
def edit_profile(profileId: UUID, body: ProfileEdit, owner: Owner, db: DB) -> Profile:
    with db.begin():
        if (
            owned_profile(db, owner, profileId, lock=True).version
            != body.expectedVersion
        ):
            raise HTTPException(409, "Equipment profile version changed")
        db.execute(
            text(
                "UPDATE equipment_profiles SET name=:name,configuration=CAST(:config AS jsonb),version=version+1 WHERE id=:id"
            ),
            {
                "name": body.name,
                "config": body.configuration.model_dump_json(),
                "id": profileId,
            },
        )
        return owned_profile(db, owner, profileId)
