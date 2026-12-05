from typing import Annotated
from uuid import UUID

from fastapi import APIRouter, HTTPException, Query
from sqlalchemy import text
from sqlalchemy.orm import Session

from .core.contracts import Contract, Limit, Offset
from .db import DB, unpack_catalog_data


class Target(Contract):
    id: UUID
    source: str
    sourceId: str
    name: str
    commonName: str | None
    objectType: str
    raDegrees: float
    decDegrees: float
    apparentMagnitude: float | None
    spectralType: str | None = None
    angularSizeArcmin: float | None = None
    recommendedExposureMinutes: int | None = None


router = APIRouter()


@router.get("/targets")
def targets(
    db: DB,
    q: Annotated[str, Query(max_length=200)] = "",
    category: Annotated[str, Query(max_length=30)] = "",
    bright: bool = False,
    limit: Limit = 50,
    offset: Offset = 0,
) -> list[Target]:
    rows = db.execute(
        text("""SELECT id,name,source,source_id AS "sourceId",data FROM targets
        WHERE (strpos(lower(name),lower(:q))>0 OR strpos(lower(source_id),lower(:q))>0 OR strpos(lower(data->>'commonName'),lower(:q))>0)
        AND (:category='' OR CASE WHEN :category IN ('planet','moon') THEN lower(data->>'objectType')=:category
             ELSE strpos(lower(data->>'objectType'),:category)>0 END)
        AND (NOT :bright OR (data->>'apparentMagnitude')::float <= 6)
        ORDER BY name,id LIMIT :limit OFFSET :offset"""),
        {
            "q": q,
            "category": category.lower(),
            "bright": bright,
            "limit": limit,
            "offset": offset,
        },
    ).mappings()
    return [Target(**unpack_catalog_data(row)) for row in rows]


def catalog_target(target_id: UUID, db: Session) -> Target:
    row = (
        db.execute(
            text(
                'SELECT id,name,source,source_id AS "sourceId",data FROM targets WHERE id=:id'
            ),
            {"id": target_id},
        )
        .mappings()
        .one_or_none()
    )
    if row is None:
        raise HTTPException(404, "Target not found")
    return Target(**unpack_catalog_data(row))


@router.get("/targets/{targetId}")
def target(targetId: UUID, db: DB) -> Target:
    return catalog_target(targetId, db)
