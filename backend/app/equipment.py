from typing import Annotated, Literal
from uuid import UUID

from fastapi import APIRouter
from pydantic import Field, PositiveFloat
from sqlalchemy import text

from .core.contracts import Contract, Label, Minutes
from .db import DB


class Gear(Contract):
    instrumentTypes: list[
        Literal["nakedEye", "binoculars", "telescope", "camera", "other"]
    ] = Field(default_factory=list, max_length=5)
    instrumentType: Literal["nakedEye", "binoculars", "telescope", "camera", "other"]
    apertureMm: PositiveFloat | None = None
    exposureSeconds: PositiveFloat | None = None
    focalLengthMm: PositiveFloat | None = None
    mountType: Label | None = None
    tracking: bool | None = None
    slewSeconds: Annotated[float, Field(ge=0)] | None = None
    setupMinutes: Minutes | None = None
    windThresholdKmh: Annotated[float, Field(ge=0)] | None = None
    flipRequired: bool | None = None
    flipMinutes: Minutes | None = None
    accessories: list[Label] | None = None


class Preset(Contract):
    id: UUID
    source: str
    sourceId: str
    name: str
    configuration: Gear


router = APIRouter()


@router.get("/equipment/presets")
def presets(db: DB) -> list[Preset]:
    rows = db.execute(
        text(
            'SELECT id,name,source,source_id AS "sourceId",data AS configuration FROM presets ORDER BY source_id'
        )
    ).mappings()
    return [Preset.model_validate(row) for row in rows]
