import json
from datetime import date
from math import isfinite
from typing import Annotated, Literal
from uuid import UUID, uuid4

import rasterio
from fastapi import APIRouter, HTTPException
from pydantic import Field
from rasterio.errors import RasterioError
from rasterio.warp import transform
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.core.auth import Owner
from app.core.contracts import Contract, Coordinates, Latitude, Limit, Longitude, Offset
from app.core.settings import DarknessMap, settings
from app.db import DB
from app.plans.schemas import Instant

router = APIRouter()


class Baseline(Contract):
    status: Literal["organizerEstimate", "atlasEstimate", "unknown"]
    estimatedBortle: int | None = None
    source: str | None = None
    siteId: UUID | None = None
    brightnessMagPerArcsec2: float | None = None
    viewingDirection: Literal["zenith"] | None = None
    reason: str | None = None
    referenceDate: date | None = None
    uncertainty: float | None = None


def atlas_baseline(atlas: DarknessMap, lat: float, lon: float) -> Baseline:
    # Band 1 must already express calibrated zenith sky brightness in mag/arcsec².
    try:
        with rasterio.open(atlas.path) as raster:
            xs, ys = transform("EPSG:4326", raster.crs, [lon], [lat])
            if isfinite(xs[0]) and isfinite(ys[0]):
                row, col = raster.index(xs[0], ys[0])
                if 0 <= row < raster.height and 0 <= col < raster.width:
                    pixel = next(
                        raster.sample([(xs[0], ys[0])], indexes=1, masked=True)
                    )[0]
                    if not getattr(pixel, "mask", False):
                        value = float(pixel) * raster.scales[0] + raster.offsets[0]
                        if isfinite(value):
                            return Baseline(
                                status="atlasEstimate",
                                source=atlas.source,
                                referenceDate=atlas.reference_date,
                                brightnessMagPerArcsec2=value,
                                viewingDirection="zenith",
                            )
        reason = "outsideMapCoverage"
    except (RasterioError, ValueError, OSError):
        reason = "mapUnavailable"
    return Baseline(
        status="unknown",
        source=atlas.source,
        referenceDate=atlas.reference_date,
        reason=reason,
    )


def baseline_at(db: Session, lat: float, lon: float) -> Baseline:
    rows = (
        db.execute(
            text(
                """SELECT id,source,data FROM sites WHERE owner_id IS NULL AND lat=:lat AND lon=:lon ORDER BY id LIMIT 2"""
            ),
            {"lat": lat, "lon": lon},
        )
        .mappings()
        .all()
    )
    if len(rows) != 1 or rows[0]["data"]["estimatedBortle"] is None:
        atlas = settings().darkness_map
        return (
            atlas_baseline(atlas, lat, lon)
            if atlas
            else Baseline(status="unknown", reason="noBaselineCoverage")
        )
    row = rows[0]
    return Baseline(
        status="organizerEstimate",
        siteId=row["id"],
        source=row["source"],
        estimatedBortle=row["data"]["estimatedBortle"],
    )


@router.get("/darkness")
def darkness(lat: Latitude, lon: Longitude, db: DB) -> Baseline:
    return baseline_at(db, lat, lon)


class Option(Contract):
    text: str
    bortle_score: int


class Question(Contract):
    q_id: str
    question: str
    options: list[Option]


class Quiz(Contract):
    version: str
    questions: list[Question]


class Answers(Coordinates):
    version: str
    observedAt: Instant
    answers: dict[str, Annotated[int, Field(ge=0, strict=True)]]


class Report(Answers):
    id: UUID
    low: int
    high: int
    sourceKind: Literal["observerFieldReport"] = "observerFieldReport"


@router.get("/darkness/quiz")
def quiz(db: DB) -> Quiz:
    row = (
        db.execute(text("SELECT version,questions FROM quizzes WHERE active"))
        .mappings()
        .one_or_none()
    )
    if row is None:
        raise HTTPException(503, "Organizer quiz has not been imported")
    return Quiz.model_validate(row)


@router.post("/darkness/reports", status_code=201)
def report(body: Answers, owner: Owner, db: DB) -> Report:
    with db.begin():
        questions = db.scalar(
            text("SELECT questions FROM quizzes WHERE version=:version"),
            {"version": body.version},
        )
        if questions is None:
            raise HTTPException(422, "Unknown quiz version")
        if set(body.answers) != {q["q_id"] for q in questions}:
            raise HTTPException(422, "Answer every question in the selected quiz")
        try:
            scores = [
                q["options"][body.answers[q["q_id"]]]["bortle_score"] for q in questions
            ]
        except IndexError:
            raise HTTPException(422, "Invalid option index") from None
        result = Report(
            **body.model_dump(), id=uuid4(), low=min(scores), high=max(scores)
        )
        db.execute(
            text(
                "INSERT INTO visual_reports VALUES (:id,:owner,:observedAt,:lat,:lon,:version,CAST(:answers AS jsonb),:low,:high)"
            ),
            {
                **result.model_dump(),
                "owner": owner,
                "answers": json.dumps(body.answers),
            },
        )
        return result


@router.get("/me/darkness-reports")
def reports(
    owner: Owner, db: DB, limit: Limit = 50, offset: Offset = 0
) -> list[Report]:
    rows = db.execute(
        text(
            'SELECT id,observed_at AS "observedAt",lat,lon,version,answers,low,high FROM visual_reports WHERE owner_id=:owner ORDER BY observed_at DESC,id LIMIT :limit OFFSET :offset'
        ),
        {"owner": owner, "limit": limit, "offset": offset},
    ).mappings()
    return [Report.model_validate(row) for row in rows]
