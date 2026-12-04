from typing import Annotated, Literal
from uuid import UUID

from fastapi import APIRouter, HTTPException, Query
from pydantic import Field
from sqlalchemy import text
from sqlalchemy.orm import Session

from .core.auth import Owner
from .core.contracts import (
    Contract,
    Coordinates,
    Label,
    Latitude,
    Limit,
    Longitude,
    Offset,
)
from .db import DB, unpack_catalog_data


class HorizonSector(Contract):
    azimuthFromDeg: Annotated[float, Field(ge=0, le=360)]
    azimuthToDeg: Annotated[float, Field(ge=0, le=360)]
    minimumClearAltitudeDeg: Annotated[float, Field(ge=-90, le=90)]


class AccessPoint(Coordinates):
    kind: Label
    notes: Label | None = None


class SiteData(Contract):
    elevationMeters: float | None = None
    estimatedBortle: Annotated[int, Field(ge=1, le=9)] | None = None
    bortleSource: str | None = None
    roadAccess: str | None = None
    groundType: str | None = None
    safetyRating: str | None = None
    notes: str | None = None
    horizonSectors: list[HorizonSector] = Field(default_factory=list)
    skylineCoverage: Literal["unknown", "partial"] = "unknown"
    accessPoints: list[AccessPoint] = Field(default_factory=list)


class Site(SiteData, Coordinates):
    id: UUID
    name: str
    source: str | None
    sourceId: str | None
    private: bool


class NearbySite(Site):
    distanceKm: float


router = APIRouter()
VISIBLE = "(owner_id IS NULL OR owner_id = :owner)"
SITE_COLUMNS = 'id, name, source, source_id AS "sourceId", lat, lon, owner_id IS NOT NULL AS private, data'


def visible_site(db: Session, site_id: UUID, owner: UUID) -> Site:
    row = (
        db.execute(
            text(f"SELECT {SITE_COLUMNS} FROM sites WHERE id=:id AND {VISIBLE}"),
            {"id": site_id, "owner": owner},
        )
        .mappings()
        .one_or_none()
    )
    if row is None:
        raise HTTPException(404, "Site not found")
    return Site(**unpack_catalog_data(row))


@router.get("/sites")
def sites(
    lat: Latitude,
    lon: Longitude,
    radiusKm: Annotated[float, Query(gt=0, le=20040)],
    owner: Owner,
    db: DB,
    limit: Limit = 50,
    offset: Offset = 0,
) -> list[NearbySite]:
    return nearby_sites(db, owner, lat, lon, radiusKm, limit, offset)


def nearby_sites(
    db: Session,
    owner: UUID,
    lat: float,
    lon: float,
    radiusKm: float,
    limit: int,
    offset: int = 0,
) -> list[NearbySite]:
    point = "ST_SetSRID(ST_MakePoint(:lon,:lat),4326)::geography"
    rows = db.execute(
        text(f"""SELECT {SITE_COLUMNS}, ST_Distance(position,{point})/1000 AS "distanceKm"
        FROM sites WHERE {VISIBLE} AND ST_DWithin(position,{point},:radius)
        ORDER BY "distanceKm", id LIMIT :limit OFFSET :offset"""),
        {
            "lat": lat,
            "lon": lon,
            "radius": radiusKm * 1000,
            "owner": owner,
            "limit": limit,
            "offset": offset,
        },
    ).mappings()
    return [NearbySite(**unpack_catalog_data(row)) for row in rows]


@router.get("/sites/{siteId}")
def site(siteId: UUID, owner: Owner, db: DB) -> Site:
    return visible_site(db, siteId, owner)
