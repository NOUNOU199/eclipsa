from datetime import UTC, datetime
from typing import Annotated, Literal, Self
from uuid import UUID
from zoneinfo import ZoneInfo, ZoneInfoNotFoundError

from pydantic import (
    AfterValidator,
    AwareDatetime,
    Field,
    field_validator,
    model_validator,
)

from ..core.contracts import Contract, Coordinates, Label, Minutes
from ..equipment import Gear
from ..sites import AccessPoint


def in_utc(value: datetime) -> datetime:
    return value.astimezone(UTC)


Instant = Annotated[AwareDatetime, AfterValidator(in_utc)]
Duration = Annotated[int, Field(gt=0, le=525600)]
Priority = Annotated[int, Field(ge=1, le=5)]


class SearchArea(Coordinates):
    radiusKm: Annotated[float, Field(gt=0, le=20040)]


class Nearby(Contract):
    areas: list[SearchArea] = Field(default_factory=list, max_length=8)
    mode: Literal["nearby"]
    radiusKm: Annotated[float, Field(gt=0, le=20040)] | None = None


class Fixed(Contract):
    mode: Literal["fixed"]
    siteId: UUID


class Pin(Coordinates):
    mode: Literal["privatePin"]
    name: Label = "Private pin"
    accessPoints: list[AccessPoint] = Field(default_factory=list)


SiteSelection = Annotated[Nearby | Fixed | Pin, Field(discriminator="mode")]


class CandidateNight(Contract):
    earliestDepartureAt: Instant
    latestReturnAt: Instant | None = None
    latestFinishAt: Instant | None = None

    @model_validator(mode="after")
    def valid_window(self) -> Self:
        deadlines = [d for d in (self.latestReturnAt, self.latestFinishAt) if d]
        if not deadlines or any(
            not 0 < (d - self.earliestDepartureAt).total_seconds() <= 86400
            for d in deadlines
        ):
            raise ValueError("Each candidate night needs a deadline within 24 hours")
        if (
            self.latestReturnAt
            and self.latestFinishAt
            and self.latestReturnAt < self.latestFinishAt
        ):
            raise ValueError("Return deadline precedes finish")
        return self


class PlanInputs(Contract):
    candidateNights: list[CandidateNight] = Field(default_factory=list, max_length=7)
    editorState: Annotated[str, Field(max_length=65536)] | None = None
    origin: Coordinates | None = None
    timeZone: str | None = None
    earliestDepartureAt: Instant | None = None
    latestFinishAt: Instant | None = None
    latestReturnAt: Instant | None = None
    maxTravelMinutes: Minutes | None = None
    accessNeeds: Annotated[str, Field(max_length=2000)] | None = None

    @field_validator("timeZone")
    @classmethod
    def known_zone(cls, value):
        if value is not None:
            try:
                ZoneInfo(value)
            except (ZoneInfoNotFoundError, ValueError):
                raise ValueError("Use an IANA time zone, e.g. Africa/Algiers") from None
        return value

    @model_validator(mode="after")
    def ordered_window(self) -> Self:
        if self.candidateNights and self.timeZone:
            dates = [
                n.earliestDepartureAt.astimezone(ZoneInfo(self.timeZone)).date()
                for n in self.candidateNights
            ]
            if len(dates) != len(set(dates)):
                raise ValueError("Candidate nights must use distinct local dates")
        for deadline in (self.latestFinishAt, self.latestReturnAt):
            if (
                deadline
                and self.earliestDepartureAt
                and deadline <= self.earliestDepartureAt
            ):
                raise ValueError("Deadline must follow earliest departure")
        if (
            self.latestFinishAt
            and self.latestReturnAt
            and self.latestReturnAt < self.latestFinishAt
        ):
            raise ValueError("Home-by deadline precedes finish time")
        return self


class Observation(Contract):
    technique: Literal["visual", "photo"] | None = None
    requiredMinutes: Duration | None = None
    priority: Priority | None = None
    mustSee: bool | None = None
    eventWindowStart: Instant | None = None
    eventWindowEnd: Instant | None = None

    @model_validator(mode="after")
    def ordered_window(self) -> Self:
        if (
            self.eventWindowStart
            and self.eventWindowEnd
            and self.eventWindowEnd <= self.eventWindowStart
        ):
            raise ValueError("Event window end must follow start")
        return self


class NewTarget(Observation):
    targetId: UUID


class SavedTarget(NewTarget):
    id: UUID


class TargetEdit(Observation):
    id: UUID


class TargetChanges(Contract):
    add: list[NewTarget] = Field(default_factory=list)
    edit: list[TargetEdit] = Field(default_factory=list)
    remove: list[UUID] = Field(default_factory=list)

    @model_validator(mode="after")
    def distinct_ids(self) -> Self:
        ids = [t.id for t in self.edit] + self.remove
        if len(ids) != len(set(ids)):
            raise ValueError("Each saved target can be changed once per request")
        return self


class FromProfile(Contract):
    profileId: UUID


class FromPreset(Contract):
    presetId: UUID


class OneOff(Contract):
    configuration: Gear


class Snapshot(Contract):
    id: UUID
    profileId: UUID | None = None
    capturedAt: Instant
    presetId: UUID | None
    configuration: Gear


class PlanCreate(PlanInputs):
    clientId: UUID | None = None
    siteSelection: SiteSelection | None = None
    gear: FromProfile | FromPreset | OneOff | None = None
    targets: list[NewTarget] = Field(default_factory=list)


class PlanPatch(PlanInputs):
    expectedVersion: Annotated[int, Field(ge=1)]
    siteSelection: SiteSelection | None = None
    gear: FromProfile | FromPreset | OneOff | None = None
    targets: TargetChanges = Field(default_factory=TargetChanges)


class PlanSummary(Contract):
    id: UUID
    createdAt: Instant
    inputVersion: int


class SavedPlan(PlanInputs, PlanSummary):
    siteSelection: Fixed | Nearby | None
    targets: list[SavedTarget]
    currentGearId: UUID | None
    gearSnapshots: list[Snapshot]
