from datetime import UTC, datetime, timedelta
from typing import Literal

import httpx
from pydantic import Field

from app.core.contracts import Contract, Coordinates


class Measurements(Contract):
    temperatureC: float | None = None
    dewPointC: float | None = None
    cloudCoverPct: float | None = None
    windSpeedKmh: float | None = Field(default=None, ge=0)
    gustSpeedKmh: float | None = Field(default=None, ge=0)
    humidityPct: float | None = None
    precipitationMm: float | None = None
    seeingArcsec: float | None = None
    transparency: float | None = None
    dustUgM3: float | None = None


class Conditions(Contract):
    status: Literal["available", "unavailable", "ambiguous"]
    sourceKind: Literal["organizerRecord", "liveForecast"]
    source: str
    validAt: datetime
    fetchedAt: datetime | None = None
    issuedAt: datetime | None = None
    regionId: str | None = None
    rawTime: str | None = None
    reason: str | None = None
    measurements: Measurements | None = None


VARIABLES = {
    "temperatureC": "temperature_2m",
    "dewPointC": "dew_point_2m",
    "windSpeedKmh": "wind_speed_10m",
    "gustSpeedKmh": "wind_gusts_10m",
    "humidityPct": "relative_humidity_2m",
    "cloudCoverPct": "cloud_cover",
    "precipitationMm": "precipitation",
}


def forecast(lat: float, lon: float, hour: datetime) -> Conditions:
    now = datetime.now(UTC)
    base = Conditions(
        status="unavailable",
        sourceKind="liveForecast",
        source="Open-Meteo",
        validAt=hour,
    )
    if not now.date() <= hour.date() < now.date() + timedelta(days=16):
        base.reason = "outsideForecastWindow"
        return base
    try:
        response = httpx.get(
            "https://api.open-meteo.com/v1/forecast",
            params={
                "latitude": lat,
                "longitude": lon,
                "start_date": hour.date().isoformat(),
                "end_date": hour.date().isoformat(),
                "timezone": "GMT",
                "wind_speed_unit": "kmh",
                "timeformat": "unixtime",
                "hourly": ",".join(VARIABLES.values()),
            },
            timeout=5,
        )
        response.raise_for_status()
        hourly = response.json()["hourly"]
        index = hourly["time"].index(int(hour.timestamp()))
        base.measurements = Measurements.model_validate(
            {k: hourly[v][index] for k, v in VARIABLES.items()}
        )
        if all(v is None for v in base.measurements.model_dump().values()):
            base.measurements = None
            base.reason = "noMeasurements"
        else:
            base.status = "available"
        base.fetchedAt = now
    except (
        httpx.HTTPError,
        ValueError,
        TypeError,
        KeyError,
        IndexError,
        AttributeError,
    ):
        base.reason = "forecastUnavailable"
    return base


class Route(Contract):
    status: Literal["available", "unavailable"]
    source: str
    durationSeconds: float | None = Field(default=None, ge=0)
    distanceMeters: float | None = Field(default=None, ge=0)
    fetchedAt: datetime | None = None
    reason: str | None = None


def drive(origin: Coordinates, access: Coordinates, endpoint: str | None) -> Route:
    if (origin.lat, origin.lon) == (access.lat, access.lon):
        return Route(
            status="available",
            source="coincidentCoordinates",
            durationSeconds=0,
            distanceMeters=0,
        )
    if not endpoint:
        return Route(
            status="unavailable", source="OSRM", reason="providerNotConfigured"
        )
    points = f"{origin.lon},{origin.lat};{access.lon},{access.lat}"
    try:
        response = httpx.get(
            f"{endpoint.rstrip('/')}/route/v1/driving/{points}",
            params={"overview": "false", "radiuses": "100;100"},
            timeout=5,
        )
        response.raise_for_status()
        data = response.json()
        if data["code"] != "Ok":
            raise ValueError("No route")
        route = data["routes"][0]
        if route["duration"] is None or route["distance"] is None:
            raise ValueError("Incomplete route")
        return Route(
            status="available",
            source="OSRM",
            durationSeconds=route["duration"],
            distanceMeters=route["distance"],
            fetchedAt=datetime.now(UTC),
        )
    except (httpx.HTTPError, KeyError, ValueError, IndexError, TypeError):
        return Route(status="unavailable", source="OSRM", reason="routeUnavailable")
