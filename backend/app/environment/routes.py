from datetime import UTC, datetime
from typing import Annotated, Literal, Self
from uuid import UUID

from fastapi import APIRouter, HTTPException
from pydantic import Field, model_validator
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.catalog import catalog_target
from app.core.auth import Owner
from app.core.contracts import Contract, Coordinates
from app.core.settings import settings
from app.db import DB
from app.equipment import Gear
from app.plans.schemas import Instant
from app.sites import Site, visible_site

from .astronomy import Body, Sky, sky_at
from .darkness import Baseline, baseline_at
from .import_data import WEATHER_FILE
from .limits import Limits, assess
from .providers import Conditions, Measurements, Route, drive, forecast

router = APIRouter()


class EvidenceRequest(Contract):
    at: Instant
    targetId: UUID | None = None
    body: Body | None = None
    gear: Gear | None = None
    weather: Literal["organizer", "live"] = "organizer"

    @model_validator(mode="after")
    def valid_request(self) -> Self:
        if self.targetId and self.body:
            raise ValueError("Select a catalogue target or a solar system body")
        if not 1900 <= self.at.year <= 2100:
            raise ValueError("Supported ephemeris years are 1900–2100")
        return self


class Evidence(Contract):
    siteId: UUID
    baseline: Baseline
    sky: Sky
    conditions: Conditions
    provisional: bool
    equipment: Limits | None
    elevationAssumedMeters: float | None
    catalogueEpochAssumption: str | None


def organizer_weather(db: Session, site: Site, hour: datetime) -> Conditions:
    rows = (
        db.execute(
            text("""SELECT region_id,raw_time,measurements FROM weather_samples
        WHERE lat=:lat AND lon=:lon AND (region_name=:name OR :private) AND valid_at=:hour LIMIT 2"""),
            {
                "lat": site.lat,
                "lon": site.lon,
                "name": site.name,
                "private": site.private,
                "hour": hour,
            },
        )
        .mappings()
        .all()
    )
    result = Conditions(
        status="unavailable",
        sourceKind="organizerRecord",
        source=WEATHER_FILE,
        validAt=hour,
    )
    if len(rows) > 1:
        result.status = "ambiguous"
        result.reason = "multipleMatchingRecords"
    elif not rows:
        result.reason = "noMatchingRecord"
    else:
        row = rows[0]
        data = row["measurements"]
        result.measurements = Measurements.model_validate(
            {k: data[k] for k in Measurements.model_fields if k in data}
        )
        result.status = "available"
        result.regionId = row["region_id"]
        result.rawTime = row["raw_time"]
    return result


@router.post("/sites/{siteId}/evidence")
def evidence(siteId: UUID, request: EvidenceRequest, owner: Owner, db: DB) -> Evidence:
    site = visible_site(db, siteId, owner)
    fixed = None
    if request.targetId:
        obj = catalog_target(request.targetId, db)
        fixed = (obj.raDegrees, obj.decDegrees)
    sky = sky_at(
        site.lat,
        site.lon,
        site.elevationMeters or 0,
        request.at,
        fixed=fixed,
        body=request.body,
    )
    hour = request.at.astimezone(UTC).replace(minute=0, second=0, microsecond=0)
    if request.weather == "live":
        conditions = forecast(site.lat, site.lon, hour)
    else:
        conditions = organizer_weather(db, site, hour)
    limits = (
        assess(
            request.gear,
            conditions.measurements,
            site.horizonSectors,
            sky.targetAltitudeDeg,
            sky.targetAzimuthDeg,
        )
        if request.gear
        else None
    )
    return Evidence(
        siteId=siteId,
        sky=sky,
        baseline=baseline_at(db, site.lat, site.lon),
        conditions=conditions,
        provisional=conditions.sourceKind != "liveForecast"
        or conditions.status != "available",
        equipment=limits,
        elevationAssumedMeters=0 if site.elevationMeters is None else None,
        catalogueEpochAssumption="J2000" if fixed else None,
    )


class Approach(Contract):
    origin: Coordinates
    accessPointIndex: Annotated[int, Field(ge=0)] | None = None
    accessPoint: Coordinates | None = None

    @model_validator(mode="after")
    def one_endpoint(self) -> Self:
        if self.accessPoint is not None and self.accessPointIndex is not None:
            raise ValueError("Select one driving destination")
        return self


@router.post("/sites/{siteId}/route")
def route(siteId: UUID, body: Approach, owner: Owner, db: DB) -> Route:
    site = visible_site(db, siteId, owner)
    point = body.accessPoint
    if body.accessPointIndex is not None:
        if body.accessPointIndex >= len(site.accessPoints):
            raise HTTPException(422, "Unknown access point index")
        point = site.accessPoints[body.accessPointIndex]
    if point is None:
        return Route(
            status="unavailable", source="siteAccess", reason="unknownAccessPoint"
        )
    return drive(body.origin, point, settings().routing_base_url)
