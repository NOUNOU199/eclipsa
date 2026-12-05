from datetime import datetime
from typing import Annotated, Literal
from uuid import UUID, uuid4

from pydantic import Field

from app.catalog import Target
from app.core.contracts import Contract, Coordinates
from app.environment.darkness import Baseline
from app.environment.providers import Conditions, Route
from app.plans.schemas import SavedPlan
from app.sites import Site

Allowance = Annotated[int, Field(ge=0, le=1440)]


class Access(Contract):
    point: Coordinates
    walkMinutes: Allowance


class Compare(Contract):
    expectedVersion: Annotated[int, Field(ge=1)]
    weather: Literal["live", "organizer"] = "live"
    setupMinutes: Allowance | None = None
    packMinutes: Allowance | None = None
    access: dict[UUID, Access] = Field(default_factory=dict, max_length=6)
    candidateLimit: Annotated[int, Field(ge=1, le=6)] = 3


class Interval(Contract):
    startsAt: datetime
    endsAt: datetime


class Slot(Interval):
    kind: Literal["setup", "slew", "flip", "observe"]
    planTargetId: UUID | None = None


class Assessment(Contract):
    planTargetId: UUID
    outcome: Literal["scheduled", "missed"] = "missed"
    usable: list[Interval] = Field(default_factory=list)
    reasons: list[str] = Field(default_factory=list)


class Option(Contract):
    id: UUID = Field(default_factory=uuid4)
    scheduleId: UUID = Field(default_factory=uuid4)
    evidenceVersion: str = ""
    gearSnapshotId: UUID
    site: Site
    baseline: Baseline
    outbound: Route | None = None
    inbound: Route | None = None
    accessPoint: Coordinates | None = None
    walkMinutes: int | None = None
    readyAt: datetime | None = None
    finishBy: datetime | None = None
    conditions: list[Conditions] = Field(default_factory=list)
    slots: list[Slot] = Field(default_factory=list)
    assessments: list[Assessment] = Field(default_factory=list)
    reasons: list[str] = Field(default_factory=list)
    warnings: list[str] = Field(default_factory=list)
    mustSeeScheduled: int = 0
    priorityCovered: int = 0
    moonIlluminationPct: float | None = None
    observedMinutes: int = 0
    rank: int = 0


class Comparison(Contract):
    engineResult: dict[str, object] | None = None
    id: UUID = Field(default_factory=uuid4)
    createdAt: datetime
    algorithmVersion: str
    ephemerisVersion: str
    plan: SavedPlan
    request: Compare
    catalogueVersion: str
    catalogue: list[Target]
    options: list[Option]
    status: Literal["optionsAvailable", "noFit"]
    reasons: list[str]
