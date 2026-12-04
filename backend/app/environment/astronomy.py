from datetime import UTC, datetime
from math import degrees, radians
from typing import Literal

import ephem  # type: ignore[import-untyped]

from app.core.contracts import Contract

Body = Literal[
    "Moon", "Mercury", "Venus", "Mars", "Jupiter", "Saturn", "Uranus", "Neptune"
]
Twilight = Literal["day", "civil", "nautical", "astronomical", "night"]


class Sky(Contract):
    at: datetime
    source: str
    sunAltitudeDeg: float
    twilight: Twilight
    nextAstronomicalDusk: datetime | None
    nextAstronomicalDawn: datetime | None
    moonAltitudeDeg: float
    moonAzimuthDeg: float
    moonIlluminationPct: float
    targetAltitudeDeg: float | None = None
    targetAzimuthDeg: float | None = None
    moonSeparationDeg: float | None = None


def twilight(alt: float) -> Twilight:
    if alt >= 0:
        return "day"
    if alt >= -6:
        return "civil"
    if alt >= -12:
        return "nautical"
    if alt >= -18:
        return "astronomical"
    return "night"


def sky_at(
    lat: float,
    lon: float,
    elevation: float,
    at: datetime,
    *,
    fixed: tuple[float, float] | None = None,
    body: Body | None = None,
) -> Sky:
    observer = ephem.Observer()
    observer.lat = radians(lat)
    observer.lon = radians(lon)
    observer.elevation = elevation
    observer.pressure = 0
    observer.date = at.astimezone(UTC).replace(tzinfo=None)
    observer.horizon = "-18"
    moon = ephem.Moon(observer)
    sun = ephem.Sun(observer)

    def crossing(method):
        try:
            return method(ephem.Sun(), use_center=True).datetime().replace(tzinfo=UTC)
        except (ephem.AlwaysUpError, ephem.NeverUpError):
            return None

    altitude = degrees(sun.alt)
    result = Sky(
        at=at,
        source=f"PyEphem {ephem.__version__}",
        sunAltitudeDeg=altitude,
        twilight=twilight(altitude),
        nextAstronomicalDusk=crossing(observer.next_setting),
        nextAstronomicalDawn=crossing(observer.next_rising),
        moonAltitudeDeg=degrees(moon.alt),
        moonAzimuthDeg=degrees(moon.az),
        moonIlluminationPct=moon.phase,
    )
    if fixed:
        target = ephem.FixedBody()
        target._ra, target._dec = map(radians, fixed)
        target._epoch = ephem.J2000
    elif body:
        target = getattr(ephem, body)()
    else:
        return result
    target.compute(observer)
    result.targetAltitudeDeg = degrees(target.alt)
    result.targetAzimuthDeg = degrees(target.az)
    result.moonSeparationDeg = degrees(
        ephem.separation((target.az, target.alt), (moon.az, moon.alt))
    )
    return result
