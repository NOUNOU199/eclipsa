from datetime import date, datetime
from typing import Annotated, Literal
from uuid import UUID

from pydantic import Field, HttpUrl, StringConstraints, model_validator

from app.core.contracts import Contract
from app.plans.schemas import PlanSummary
from app.trips.schemas import Trip

Handle = Annotated[
    str, StringConstraints(to_lower=True, pattern=r"^[a-zA-Z0-9_]{3,32}$")
]
Name = Annotated[str, Field(min_length=1, max_length=80)]
Bio = Annotated[str, Field(max_length=500)]


class ProfileEdit(Contract):
    handle: Handle | None = None
    displayName: Name | None = None
    avatarUrl: HttpUrl | None = None
    bio: Bio | None = None
    discoverable: bool | None = None

    @model_validator(mode="after")
    def visibility_value(self):
        if "discoverable" in self.model_fields_set and self.discoverable is None:
            raise ValueError("discoverable requires true or false")
        return self


class MyProfile(Contract):
    handle: Handle | None = None
    displayName: Name | None = None
    avatarUrl: HttpUrl | None = None
    bio: Bio | None = None
    discoverable: bool = False


class Observer(Contract):
    handle: str
    displayName: str
    avatarUrl: HttpUrl | None
    bio: str | None


class ObserverDetail(Observer):
    following: bool


class ShareOptions(Contract):
    title: Annotated[str, Field(min_length=1, max_length=120)] = "Observing session"
    caption: Annotated[str, Field(max_length=500)] | None = None
    includeGear: bool = False
    # Regional MVP choices; no site label, coordinates or free-form address is copied.
    broadRegion: (
        Literal[
            "Algeria", "Algiers", "Blida", "Bouira", "Laghouat", "M'Sila", "Tamanrasset"
        ]
        | None
    ) = None


class ObservedTarget(Contract):
    targetId: UUID
    name: str
    sourceId: str


class Card(Contract):
    title: str
    observingDate: date
    activeSeconds: float
    observedTargets: list[ObservedTarget]
    caption: str | None
    gear: str | None
    broadRegion: str | None


class Preview(Contract):
    previewId: UUID
    audience: Literal["signedInObservers"] = "signedInObservers"
    card: Card


class Publish(Contract):
    previewId: UUID
    confirmed: Literal[True]


class Activity(Contract):
    id: UUID
    author: Observer
    publishedAt: datetime
    card: Card


class ActivityPage(Contract):
    items: list[Activity]
    nextCursor: str | None


class Dashboard(Contract):
    activePlan: PlanSummary | None
    activeTrip: Trip | None
    savedPlans: list[PlanSummary]
    latestTrip: Trip | None
    latestSession: Trip | None
    followedActivity: ActivityPage
