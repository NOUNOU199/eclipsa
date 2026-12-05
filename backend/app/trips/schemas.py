from datetime import UTC, datetime
from typing import Annotated, Literal, Self
from uuid import UUID, uuid4

from pydantic import Field, model_validator

from app.catalog import Target
from app.core.contracts import Contract, Label
from app.environment.limits import Limits
from app.environment.providers import Conditions
from app.plans.schemas import Instant, SavedTarget, Snapshot
from app.scheduling.schemas import Option, Slot
from app.sites import HorizonSector

FieldInstant = Annotated[
    Instant,
    Field(ge=datetime(1900, 1, 1, tzinfo=UTC), lt=datetime(2101, 1, 1, tzinfo=UTC)),
]
Version = Annotated[int, Field(ge=1)]
Phase = Literal[
    "saved",
    "traveling",
    "walking",
    "arrived",
    "observing",
    "paused",
    "finished",
    "cancelled",
]


class Selection(Contract):
    comparisonId: UUID
    optionId: UUID
    expectedVersion: Version


class DemoSelection(Selection):
    """Explicitly request a persisted, non-validated demo schedule."""


class Event(Contract):
    clientEventId: UUID
    kind: Literal[
        "depart",
        "reachParking",
        "arrive",
        "ready",
        "pause",
        "resume",
        "finish",
        "cancel",
        "startExposure",
        "interruptExposure",
        "complete",
        "skip",
        "reportObstruction",
        "note",
    ]
    occurredAt: FieldInstant
    planTargetId: UUID | None = None
    sector: HorizonSector | None = None
    note: Annotated[str, Field(min_length=1, max_length=2000)] | None = None

    @model_validator(mode="after")
    def check_fields(self) -> Self:
        target_event = self.kind in (
            "startExposure",
            "interruptExposure",
            "complete",
            "skip",
        )
        if target_event != (self.planTargetId is not None):
            raise ValueError("Supply planTargetId for target events only")
        if (self.kind == "reportObstruction") != (self.sector is not None):
            raise ValueError("Supply a sector for reportObstruction only")
        if self.kind == "note" and self.note is None:
            raise ValueError("Supply the note text")
        return self


class ObservingSession(Contract):
    id: UUID = Field(default_factory=uuid4)
    startedAt: Instant
    endedAt: Instant | None = None
    activeSince: Instant | None
    recordedActiveSeconds: float = 0


class Trip(Contract):
    id: UUID = Field(default_factory=uuid4)
    planId: UUID
    comparisonId: UUID
    optionId: UUID
    gearSnapshotId: UUID
    timeZone: str
    createdAt: Instant
    phase: Phase = "saved"
    scheduleVersion: int = 1
    eventCount: int = 0
    lastEventAt: Instant | None = None
    finishedAt: Instant | None = None
    session: ObservingSession | None = None
    completed: list[UUID] = Field(default_factory=list)
    skipped: list[UUID] = Field(default_factory=list)
    exposure: Slot | None = None
    obstructions: list[HorizonSector] = Field(default_factory=list)


class Revise(Contract):
    expectedScheduleVersion: Version
    fromAt: FieldInstant
    reason: Label


class Decision(Contract):
    expectedScheduleVersion: Version
    decision: Literal["accept", "decline"]


class Revision(Contract):
    version: int
    baseVersion: int
    eventCount: int
    reason: str
    fromAt: FieldInstant
    status: Literal["pending", "accepted", "declined", "superseded"] = "pending"
    schedule: Option


class Pointing(Contract):
    planTargetId: UUID
    altitudeDeg: float
    azimuthDeg: float


class Live(Contract):
    at: Instant
    trip: Trip
    accepted: Option
    now: Slot | None
    next: Slot | None
    pointing: Pointing | None
    usableMinutes: int
    weather: Conditions | None
    weatherAgeSeconds: int | None
    weatherAgeBasis: Literal["issuedAt", "fetchedAt", "validAt"] | None
    equipment: Limits
    equipmentActions: list[str]
    warnings: list[str]
    pending: Revision | None


class Summary(Contract):
    trip: Trip
    targets: list[SavedTarget]
    catalogue: list[Target]
    gear: Snapshot
    original: Option
    accepted: Option
    events: list[Event]
    revisions: list[Revision]
