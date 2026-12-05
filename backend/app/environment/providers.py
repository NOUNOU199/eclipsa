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
    forecastRunId: str | None = None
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
    return forecast_hours(lat, lon, [hour])[0]


def forecast_hours(lat: float, lon: float, hours: list[datetime]) -> list[Conditions]:
    """Fetch a site's hourly series in one request, retaining gaps as unknown."""
    now = datetime.now(UTC)
    results = [
        Conditions(
            status="unavailable",
            sourceKind="liveForecast",
            source="Open-Meteo",
            validAt=h,
            reason="outsideForecastWindow",
        )
        for h in hours
    ]
    eligible = [
        r
        for r in results
        if now.date() <= r.validAt.date() < now.date() + timedelta(days=16)
    ]
    if not eligible:
        return results
    for item in eligible:
        item.reason = "forecastUnavailable"
    try:
        response = httpx.get(
            "https://api.open-meteo.com/v1/forecast",
            params={
                "latitude": lat,
                "longitude": lon,
                "start_date": min(r.validAt for r in eligible).date().isoformat(),
                "end_date": max(r.validAt for r in eligible).date().isoformat(),
                "timezone": "GMT",
                "wind_speed_unit": "kmh",
                "timeformat": "unixtime",
                "hourly": ",".join(VARIABLES.values()),
            },
            timeout=5,
        )
        response.raise_for_status()
        hourly = response.json()["hourly"]
        indexes = {stamp: i for i, stamp in enumerate(hourly["time"])}
        for item in eligible:
            idx = indexes.get(int(item.validAt.timestamp()))
            if idx is None:
                continue
            measurements = Measurements.model_validate(
                {k: hourly[v][idx] for k, v in VARIABLES.items()}
            )
            item.fetchedAt = now
            if any(v is not None for v in measurements.model_dump().values()):
                item.measurements = measurements
                item.status = "available"
                item.reason = None
            else:
                item.reason = "noMeasurements"
    except (
        httpx.HTTPError,
        ValueError,
        TypeError,
        KeyError,
        IndexError,
        AttributeError,
    ):
        pass
    return results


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
