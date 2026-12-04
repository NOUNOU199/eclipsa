from typing import Literal

from app.core.contracts import Contract
from app.equipment import Gear
from app.sites import HorizonSector

from .providers import Measurements


class Limits(Contract):
    wind: Literal["exceedsLimit", "withinReportedLimit", "incomplete"] = "incomplete"
    dewSpreadC: float | None = None
    condensationWatch: bool | None = None
    trackingAvailable: bool | None
    flipRequired: bool | None
    flipMinutes: int | None
    setupMinutes: int | None
    slewSeconds: float | None
    targetSkyline: Literal[
        "belowHorizon", "blocked", "aboveReportedSector", "unknown"
    ] = "unknown"


def assess(
    gear: Gear,
    weather: Measurements | None,
    sectors: list[HorizonSector],
    alt: float | None,
    az: float | None,
) -> Limits:
    flip = (
        False
        if gear.instrumentType in ("nakedEye", "binoculars")
        else gear.flipRequired
    )
    result = Limits(
        trackingAvailable=gear.tracking,
        flipRequired=flip,
        flipMinutes=gear.flipMinutes if flip else None,
        setupMinutes=gear.setupMinutes,
        slewSeconds=gear.slewSeconds,
    )
    if weather:
        winds = [
            v for v in (weather.windSpeedKmh, weather.gustSpeedKmh) if v is not None
        ]
        if gear.windThresholdKmh is not None and winds:
            if max(winds) > gear.windThresholdKmh:
                result.wind = "exceedsLimit"
            elif len(winds) == 2:
                result.wind = "withinReportedLimit"
        if weather.temperatureC is not None and weather.dewPointC is not None:
            result.dewSpreadC = round(weather.temperatureC - weather.dewPointC, 2)
            result.condensationWatch = result.dewSpreadC <= 2
    if alt is not None and az is not None:
        matches = [
            s
            for s in sectors
            if (az - s.azimuthFromDeg) % 360
            <= (s.azimuthToDeg - s.azimuthFromDeg) % 360
            or s.azimuthToDeg - s.azimuthFromDeg == 360
        ]
        if alt <= 0:
            result.targetSkyline = "belowHorizon"
        elif matches:
            result.targetSkyline = (
                "blocked"
                if alt <= max(s.minimumClearAltitudeDeg for s in matches)
                else "aboveReportedSector"
            )
    return result
