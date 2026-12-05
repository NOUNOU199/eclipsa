"""Explicit backend -> engine contract translation.

Every conversion preserves the backend's meaning. Missing or ambiguous data is
never replaced by an invented value: unsupported inputs raise ``MappingError``
and unavailable evidence is represented as UNKNOWN/UNAVAILABLE.
"""

from datetime import UTC, datetime, timedelta
from math import asin, cos, radians, sin, sqrt
from typing import Any
from uuid import UUID

from ..catalog import Target
from ..core.contracts import Coordinates
from ..environment.darkness import Baseline
from ..environment.providers import Conditions, drive
from ..equipment import Gear
from ..plans.schemas import Fixed, Nearby, SavedPlan, SavedTarget
from ..scheduling.schemas import Compare
from ..sites import Site

WALKING_SPEED_MPS = 1.2
GUST_POLICY_MPS = 30 / 3.6

INSTRUMENT_TYPES = {
    "nakedEye": "none",
    "binoculars": "binoculars",
    "telescope": "telescope",
    "camera": "camera",
}

TECHNIQUE_BY_INSTRUMENT = {
    "nakedEye": "naked_eye",
    "binoculars": "binocular",
    "telescope": "visual_telescope",
}


class MappingError(ValueError):
    """Structured translation failure safe to expose as an API error code."""

    def __init__(self, code: str, message: str):
        super().__init__(message)
        self.code = code
        self.message = message


def utc(value: datetime, field: str) -> datetime:
    """Require an aware timestamp and normalise it to UTC; reject naive input."""
    if value.tzinfo is None or value.utcoffset() is None:
        raise MappingError(
            "NAIVE_TIMESTAMP", f"{field} must include an explicit UTC offset"
        )
    return value.astimezone(UTC)


def iso(value: datetime, field: str) -> str:
    return utc(value, field).isoformat()


def identifier(value: UUID) -> str:
    return str(value)


def observation_technique(technique: str | None, instrument_type: str | None) -> str:
    """Map one backend observation technique to the engine enum."""
    if technique == "photo":
        return "astrophotography"
    if technique == "visual":
        mapped = TECHNIQUE_BY_INSTRUMENT.get(instrument_type or "")
        if mapped:
            return mapped
        if instrument_type == "camera":
            raise MappingError(
                "UNSUPPORTED_TECHNIQUE",
                "A visual observation with camera equipment is ambiguous; "
                "use photo or choose a visual instrument",
            )
        raise MappingError(
            "UNSUPPORTED_TECHNIQUE",
            f"Cannot map visual observation with instrument {instrument_type!r}",
        )
    raise MappingError(
        "UNSUPPORTED_TECHNIQUE", f"Unknown observation technique {technique!r}"
    )


def target_category(object_type: str) -> str:
    """Normalise an organizer object type to the engine's category enum."""
    key = " ".join(
        (object_type or "").lower().replace("_", " ").replace("-", " ").split()
    )
    if not key:
        raise MappingError("UNSUPPORTED_TARGET_CATEGORY", "Object type is empty")
    if "solar eclipse" in key:
        return "solar_eclipse"
    if "lunar eclipse" in key:
        return "lunar_eclipse"
    if "occultation" in key:
        return "occultation"
    if "transit" in key:
        return "transit"
    if "meteor" in key:
        return "meteor_shower"
    if "globular" in key:
        return "globular_cluster"
    if (
        "open cluster" in key
        or "cluster of stars" in key
        or "star cluster" in key
        or ("cluster" in key and "galaxy" not in key)
    ):
        return "open_cluster"
    if "galaxy" in key or "quasar" in key or "seyfert" in key:
        return "galaxy"
    if "nebula" in key or "supernova remnant" in key or "hii" in key:
        return "nebula"
    if "double star" in key or "binary" in key:
        return "double_star"
    if "variable" in key:
        return "variable_star"
    if "minor planet" in key or "asteroid" in key or "dwarf planet" in key:
        return "minor_planet"
    if "comet" in key:
        return "comet"
    if "planet" in key:
        return "planet"
    if "moon" in key or "lunar" in key:
        return "moon"
    if "sun" in key or "solar" in key:
        return "sun"
    if "star" in key:
        return "star"
    raise MappingError(
        "UNSUPPORTED_TARGET_CATEGORY", f"Cannot map object type {object_type!r}"
    )


def wind_kmh_to_mps(value: float | None) -> float | None:
    return None if value is None else value / 3.6


def mount_type(value: str | None) -> str:
    if not value:
        return "unknown"
    key = " ".join(value.lower().replace("_", " ").replace("-", " ").split())
    if key in {"altaz", "alt az", "alt azimuth", "altitude azimuth"}:
        return "altaz"
    if key in {
        "equatorial",
        "eq",
        "gem",
        "german equatorial",
        "german equatorial mount",
    }:
        return "equatorial"
    if key in {"none", "no mount", "fixed"}:
        return "none"
    return "unknown"


def equipment_profile(
    gear: Gear, *, setup_minutes: int, packing_minutes: int
) -> dict[str, Any]:
    """Map immutable backend gear to the engine equipment contract."""
    instrument = INSTRUMENT_TYPES.get(gear.instrumentType)
    if instrument is None:
        raise MappingError(
            "UNSUPPORTED_EQUIPMENT",
            f"Cannot map instrument type {gear.instrumentType!r}",
        )
    payload: dict[str, Any] = {
        "instrument_type": instrument,
        "mount_type": mount_type(gear.mountType),
        "tracking": gear.tracking,
        "setup_minutes": setup_minutes,
        "packing_minutes": packing_minutes,
    }
    if gear.exposureSeconds is not None:
        payload["exposure_seconds"] = gear.exposureSeconds
    if gear.apertureMm is not None:
        payload["aperture_mm"] = gear.apertureMm
    if gear.focalLengthMm is not None:
        payload["focal_length_mm"] = gear.focalLengthMm
    if gear.flipRequired is not None:
        payload["meridian_flip_required"] = gear.flipRequired
    if gear.flipMinutes is not None:
        payload["meridian_flip_minutes"] = gear.flipMinutes
    # backend.slewSeconds is a duration, engine.slew_speed_deg_s is a rate.
    # No angle is supplied, so the two are deliberately not converted.
    if gear.windThresholdKmh is not None:
        payload["max_wind_speed_mps"] = wind_kmh_to_mps(gear.windThresholdKmh)
    return payload


def equipment_limitations(gear: Gear) -> list[str]:
    notes: list[str] = []
    if gear.slewSeconds is not None:
        notes.append(
            "Backend slewSeconds is a duration and was not converted to the "
            "engine slew_speed_deg_s rate"
        )
    if gear.instrumentType == "camera" and gear.exposureSeconds is None:
        notes.append(
            "Backend gear has no exposure duration; astrophotography may be "
            "unschedulable until an exposure duration is supplied"
        )
    if gear.mountType is None or mount_type(gear.mountType) == "unknown":
        notes.append("Backend gear mount type is unknown to the engine")
    if gear.windThresholdKmh is None:
        notes.append("Backend gear has no wind threshold")
    return notes


def target_definition(
    target: Target, *, engine_id: str, technique: str, now: datetime
) -> dict[str, Any]:
    if target.raDegrees is None or target.decDegrees is None:
        raise MappingError(
            "MISSING_TARGET_COORDINATES",
            f"Target {target.sourceId} has no RA/Dec coordinates",
        )
    category = target_category(target.objectType)
    limitations = [
        "Backend supplies no per-target minimum altitude; engine minimum set to 0 deg",
        "Moon separation policy derived from backend geometry rules",
        f"Backend object type {target.objectType!r} normalised to {category}",
    ]
    return {
        "id": engine_id,
        "name": target.commonName or target.name,
        "category": category,
        "ra_deg": target.raDegrees,
        "dec_deg": target.decDegrees,
        "min_altitude_deg": 0.0,
        "min_moon_separation_deg": 0.0 if category == "star" else 20.0,
        "allowed_techniques": [technique],
        "provenance": {
            "source": target.source,
            "method": "Backend organizer catalogue record",
            "retrieved_at_utc": iso(now, "now"),
            "quality": "PARTIAL",
            "version": target.sourceId,
            "synthetic": False,
            "limitations": limitations,
        },
    }


def target_request(
    saved: SavedTarget, target: Target, *, technique: str, now: datetime
) -> dict[str, Any]:
    definition = target_definition(
        target, engine_id=identifier(saved.id), technique=technique, now=now
    )
    if saved.eventWindowStart is not None or saved.eventWindowEnd is not None:
        if saved.eventWindowStart is None or saved.eventWindowEnd is None:
            raise MappingError(
                "INCOMPLETE_EVENT_WINDOW",
                f"Requested target {saved.id} has only one event-window endpoint",
            )
        start = utc(saved.eventWindowStart, "eventWindowStart")
        end = utc(saved.eventWindowEnd, "eventWindowEnd")
        if end <= start:
            raise MappingError(
                "INVALID_EVENT_WINDOW",
                f"Requested target {saved.id} has a non-positive event window",
            )
        definition["event_windows"] = [
            {"start_utc": start.isoformat(), "end_utc": end.isoformat()}
        ]
    if saved.requiredMinutes is None or saved.priority is None:
        raise MappingError(
            "INCOMPLETE_OBSERVATION",
            f"Requested target {saved.id} needs a duration and priority",
        )
    return {
        "target": definition,
        "duration_minutes": float(saved.requiredMinutes),
        "priority": float(saved.priority),
        "must_see": bool(saved.mustSee),
    }


def horizon_profile(site: Site, now: datetime) -> dict[str, Any] | None:
    """Convert coarse backend sectors into conservative interpolated points.

    This is a documented PARTIAL approximation, not a measured skyline. Gaps are
    left for the engine to interpolate and are flagged.
    """
    samples: dict[float, float] = {}
    for sector in site.horizonSectors:
        raw = sector.azimuthToDeg - sector.azimuthFromDeg
        width = 360.0 if raw == 360 else raw % 360
        if width == 0:
            continue
        elevation = max(-5.0, min(90.0, sector.minimumClearAltitudeDeg))
        for fraction in (0.0, 0.25, 0.5, 0.75, 1.0):
            azimuth = round((sector.azimuthFromDeg + width * fraction) % 360, 9)
            samples[azimuth] = max(samples.get(azimuth, -5.0), elevation)
    if len(samples) < 2:
        return None
    points = [
        {"azimuth_deg": azimuth, "elevation_deg": elevation}
        for azimuth, elevation in sorted(samples.items())
    ]
    return {
        "points": points,
        "confidence": "REPORTED",
        "provenance": {
            "source": site.source or "Observer private site record",
            "method": "Backend horizon sectors sampled at 0/25/50/75/100% of each sector",
            "retrieved_at_utc": iso(now, "now"),
            "quality": "PARTIAL",
            "synthetic": False,
            "limitations": [
                "Derived from coarse azimuth sectors, not a measured skyline",
                "Sector minimum elevations clamped to the engine range -5..90 deg",
                "Uncovered azimuth gaps are interpolated by the engine",
            ],
        },
    }


def weather_snapshot(
    site_id: str, conditions: Conditions, now: datetime
) -> dict[str, Any]:
    start = utc(conditions.validAt, "conditions.validAt")
    end = start + timedelta(hours=1)
    values = conditions.measurements
    available = conditions.status == "available" and values is not None
    if available:
        quality = "PARTIAL"
    elif conditions.status == "ambiguous":
        quality = "UNKNOWN"
    else:
        quality = "UNAVAILABLE"
    limitations: list[str] = []
    if conditions.reason:
        limitations.append(f"Backend reason: {conditions.reason}")
    if not available:
        limitations.append("No measurements available for this hour")
    if values is not None and values.transparency is not None:
        limitations.append(
            "Backend transparency value not mapped because its units are not declared"
        )
    if values is not None and values.dustUgM3 is not None:
        limitations.append("Backend dustUgM3 is not converted to aerosol optical depth")
    if available and values is not None:
        limitations.append("Backend precipitation is assumed to be mm per hour")
    return {
        "site_id": site_id,
        "interval": {"start_utc": start.isoformat(), "end_utc": end.isoformat()},
        "temperature_c": values.temperatureC if values else None,
        "dew_point_c": values.dewPointC if values else None,
        "humidity_pct": values.humidityPct if values else None,
        "cloud_cover_pct": values.cloudCoverPct if values else None,
        "precipitation_mm_1h": values.precipitationMm if values else None,
        "wind_speed_mps": wind_kmh_to_mps(values.windSpeedKmh) if values else None,
        "wind_gust_mps": wind_kmh_to_mps(values.gustSpeedKmh) if values else None,
        "seeing_arcsec": values.seeingArcsec if values else None,
        "provenance": {
            "source": conditions.source,
            "method": (
                "Organizer hourly weather record"
                if conditions.sourceKind == "organizerRecord"
                else "Open-Meteo hourly forecast"
            ),
            "issued_at_utc": iso(conditions.issuedAt, "conditions.issuedAt")
            if conditions.issuedAt
            else None,
            "retrieved_at_utc": iso(
                conditions.fetchedAt or now, "conditions.fetchedAt"
            ),
            "units": {
                "temperature": "C",
                "dew_point": "C",
                "humidity": "%",
                "cloud_cover": "%",
                "precipitation": "mm/1h",
                "wind_speed": "m/s",
                "wind_gust": "m/s",
                "seeing": "arcsec",
            },
            "quality": quality,
            "synthetic": False,
            "limitations": limitations,
        },
    }


def darkness_estimate(
    site_id: str, baseline: Baseline, now: datetime
) -> dict[str, Any]:
    value = baseline.brightnessMagPerArcsec2
    limitations: list[str] = []
    if baseline.status == "unknown" or value is None:
        quality = "UNKNOWN"
        if baseline.reason:
            limitations.append(f"Backend reason: {baseline.reason}")
        if baseline.estimatedBortle is not None:
            limitations.append(
                "Backend stores a Bortle class but no mag/arcsec^2 value; "
                "no class-to-brightness conversion was invented"
            )
        else:
            limitations.append("No compatible darkness evidence")
        if baseline.source:
            source = baseline.source
        else:
            source = "No compatible darkness evidence"
        method = "Backend darkness baseline without a calibrated brightness value"
    else:
        quality = "PARTIAL"
        source = baseline.source or "Backend darkness baseline"
        method = "Backend calibrated zenith brightness baseline"
        limitations.extend(
            [
                "Zenith baseline estimate, not a local all-sky measurement",
                "Value is dated and not verified for the observing hour",
            ]
        )
    return {
        "site_id": site_id,
        "brightness_mag_arcsec2": value,
        "reference_date": baseline.referenceDate.isoformat()
        if baseline.referenceDate
        else None,
        "domain_payload": {
            "backendStatus": baseline.status,
            "estimatedBortle": baseline.estimatedBortle,
            "viewingDirection": baseline.viewingDirection,
            "reason": baseline.reason,
        },
        "provenance": {
            "source": source,
            "method": method,
            "retrieved_at_utc": iso(now, "now"),
            "quality": quality,
            "synthetic": False,
            "limitations": limitations,
        },
    }


def coincident(a: Coordinates, b: Coordinates) -> bool:
    a1, b1 = radians(a.lat), radians(b.lat)
    h = (
        sin((b1 - a1) / 2) ** 2
        + cos(a1) * cos(b1) * sin(radians(b.lon - a.lon) / 2) ** 2
    )
    return 6371.0088 * 2 * asin(sqrt(min(1, max(0, h)))) < 1e-8


def route_estimate(
    *,
    origin: Coordinates,
    site: Site,
    access_point: Coordinates | None,
    walk_minutes: int | None,
    at_origin: bool,
    routing_base_url: str | None,
    now: datetime,
    drive_fn=None,
) -> dict[str, Any]:
    drive_fn = drive_fn or drive
    if at_origin:
        return {
            "status": "AVAILABLE",
            "outbound_distance_km": 0.0,
            "outbound_minutes": 0.0,
            "return_distance_km": 0.0,
            "return_minutes": 0.0,
            "walking_distance_m": 0.0,
            "provenance": {
                "source": "Coincident origin/site",
                "method": "Already at site; zero travel and walk",
                "retrieved_at_utc": iso(now, "now"),
                "quality": "VALID",
                "synthetic": False,
                "limitations": [
                    "No driving route needed because origin and site coincide"
                ],
            },
        }
    if access_point is None:
        return _unavailable_route(
            now,
            "Backend access evidence",
            "No distinguished access point",
            ["Backend site has no access point and the request supplied none"],
        )
    if walk_minutes is None:
        return _unavailable_route(
            now,
            "Backend access evidence",
            "Walking duration unknown",
            ["No walking duration was supplied for the access point"],
        )
    outbound = drive_fn(origin, access_point, routing_base_url)
    inbound = drive_fn(access_point, origin, routing_base_url)
    if outbound.status != "available" or inbound.status != "available":
        reasons = [
            f"outbound={outbound.reason or outbound.status}",
            f"return={inbound.reason or inbound.status}",
        ]
        return _unavailable_route(
            now,
            f"{outbound.source};{inbound.source}",
            "Directed driving legs unavailable",
            reasons,
        )
    if (
        outbound.durationSeconds is None
        or outbound.distanceMeters is None
        or inbound.durationSeconds is None
        or inbound.distanceMeters is None
    ):
        return _unavailable_route(
            now,
            f"{outbound.source};{inbound.source}",
            "Incomplete directed driving legs",
            ["A provider returned no duration or distance"],
        )
    walk_distance = walk_minutes * 60 * WALKING_SPEED_MPS
    fetched = [r.fetchedAt for r in (outbound, inbound) if r.fetchedAt]
    return {
        "status": "AVAILABLE",
        "outbound_distance_km": outbound.distanceMeters / 1000,
        "outbound_minutes": outbound.durationSeconds / 60,
        "return_distance_km": inbound.distanceMeters / 1000,
        "return_minutes": inbound.durationSeconds / 60,
        "walking_distance_m": walk_distance,
        "provenance": {
            "source": f"{outbound.source};{inbound.source}",
            "method": "Directed driving legs plus supplied walking duration",
            "retrieved_at_utc": iso(max(fetched) if fetched else now, "now"),
            "quality": "PARTIAL",
            "synthetic": False,
            "units": {
                "distance": "km",
                "duration": "min",
                "walking_distance": "m",
            },
            "limitations": [
                "Driving legs are provider estimates without a live traffic guarantee",
                (
                    "Walking distance derived from supplied walking minutes at "
                    f"{WALKING_SPEED_MPS} m/s"
                ),
            ],
        },
    }


def _unavailable_route(
    now: datetime, source: str, method: str, limitations: list[str]
) -> dict[str, Any]:
    return {
        "status": "ROUTE_UNAVAILABLE",
        "provenance": {
            "source": source,
            "method": method,
            "retrieved_at_utc": iso(now, "now"),
            "quality": "UNAVAILABLE",
            "synthetic": False,
            "limitations": limitations,
        },
    }


def site_candidate(
    site: Site,
    *,
    timezone: str,
    route: dict[str, Any],
    horizon: dict[str, Any] | None,
    access_point: Coordinates | None,
    now: datetime,
) -> dict[str, Any]:
    flags = [
        "BACKEND_ACCESS_STATUS_UNKNOWN",
        "BACKEND_OPENING_WINDOWS_UNKNOWN",
    ]
    if route["status"] != "AVAILABLE":
        flags.append("BACKEND_ROUTE_UNAVAILABLE")
    if horizon is None:
        flags.append("BACKEND_HORIZON_UNKNOWN")
    else:
        flags.append("BACKEND_HORIZON_SECTOR_APPROXIMATION")
    payload: dict[str, Any] = {
        "id": identifier(site.id),
        "name": site.name,
        "latitude": site.lat,
        "longitude": site.lon,
        "elevation_m": site.elevationMeters,
        "timezone": timezone,
        "observing_possible": True,
        "observing_access": "UNKNOWN",
        "access_status": "UNKNOWN",
        "walk_distance_m": route.get("walking_distance_m"),
        "horizon": horizon,
        "route": route,
        "quality_flags": flags,
        "provenance": {
            "source": site.source or "Observer private site record",
            "method": "Backend site record; access and opening hours not verified",
            "retrieved_at_utc": iso(now, "now"),
            "quality": "PARTIAL",
            "synthetic": False,
            "limitations": [
                "Access status is not stored by the backend",
                "Opening windows are not stored by the backend",
            ],
        },
    }
    if access_point is not None:
        payload["access_point"] = {
            "latitude": access_point.lat,
            "longitude": access_point.lon,
            "timezone": timezone,
            "observing_possible": False,
            "observing_access": "UNKNOWN",
        }
    return payload


def plan_technique(plan: SavedPlan, gear: Gear) -> tuple[str, dict[UUID, str]]:
    """Return one engine observer technique and each requested target's mapping."""
    mappings: dict[UUID, str] = {}
    for requested in plan.targets:
        mappings[requested.id] = observation_technique(
            requested.technique, gear.instrumentType
        )
    unique = set(mappings.values())
    if len(unique) != 1:
        raise MappingError(
            "UNSUPPORTED_MIXED_TECHNIQUES",
            "The engine PlanRequest has a single observer technique; "
            f"this plan mixes {sorted(unique)}",
        )
    return unique.pop(), mappings


def plan_request(
    plan: SavedPlan,
    request: Compare,
    *,
    gear: Gear,
    setup_minutes: int,
    candidates: list[dict[str, Any]],
    targets: list[dict[str, Any]],
    technique: str,
    now: datetime,
) -> dict[str, Any]:
    assert plan.origin is not None
    assert plan.earliestDepartureAt is not None
    start = plan.earliestDepartureAt
    end = plan.latestFinishAt or plan.latestReturnAt
    if end is None:
        raise MappingError(
            "MISSING_OBSERVATION_WINDOW",
            "Plan needs latestFinishAt or latestReturnAt",
        )
    timezone = plan.timeZone or "UTC"
    payload: dict[str, Any] = {
        "request_id": f"plan:{plan.id}:v{plan.inputVersion}",
        "created_at_utc": iso(now, "now"),
        "origin": {
            "latitude": plan.origin.lat,
            "longitude": plan.origin.lon,
            "timezone": timezone,
            "observing_possible": True,
            "observing_access": "UNKNOWN",
        },
        "available_windows": [
            {
                "start_utc": iso(start, "earliestDepartureAt"),
                "end_utc": iso(end, "latestFinishAt/latestReturnAt"),
            }
        ],
        "travel": {
            "earliest_departure_utc": iso(start, "earliestDepartureAt"),
            "latest_observation_finish_utc": (
                iso(plan.latestFinishAt, "latestFinishAt")
                if plan.latestFinishAt
                else None
            ),
            "return_by_utc": (
                iso(plan.latestReturnAt, "latestReturnAt")
                if plan.latestReturnAt
                else None
            ),
            "max_drive_minutes": plan.maxTravelMinutes,
            "setup_minutes": setup_minutes,
            "packing_minutes": request.packMinutes or 0,
            "walking_speed_mps": WALKING_SPEED_MPS,
        },
        "targets": targets,
        "observer": {
            "name": "astrogaze-plan",
            "technique": technique,
            "dark_adaptation_minutes": 0,
            "notes": ["Mapped from the saved backend observation plan"],
        },
        "equipment": equipment_profile(
            gear,
            setup_minutes=setup_minutes,
            packing_minutes=request.packMinutes or 0,
        ),
        "candidates": candidates,
        "include_origin": isinstance(plan.siteSelection, Nearby),
        "fixed_site_id": (
            identifier(plan.siteSelection.siteId)
            if isinstance(plan.siteSelection, Fixed)
            else None
        ),
        # The backend comparison is best-effort; must-see completion is reported.
        "must_see_policy": "BEST_EFFORT",
        "step_minutes": 5,
        "boundary_check_seconds": 30,
        "conditions_policy": {
            "version": "conditions-policy-0.1",
            "wind_gust_high_mps": GUST_POLICY_MPS,
        },
        "synthetic_demo": False,
    }
    return payload


def scenario_packet(
    plan: SavedPlan,
    request_payload: dict[str, Any],
    weather: list[dict[str, Any]],
    darkness: list[dict[str, Any]],
    *,
    allow_experimental_model1: bool,
) -> dict[str, Any]:
    return {
        "scenario": {
            "label": f"backend-plan:{plan.id}:v{plan.inputVersion}",
            "request": request_payload,
            "weather": weather,
            "darkness": darkness,
        },
        "options": {
            "allow_experimental_model1": allow_experimental_model1,
        },
    }


def access_choice(
    site: Site, request: Compare, origin: Coordinates
) -> tuple[Coordinates | None, int | None, bool]:
    """Return (access point, walking minutes, at-origin) for one site."""
    override = request.access.get(site.id)
    if override is not None:
        return override.point, override.walkMinutes, False
    site_point = Coordinates(lat=site.lat, lon=site.lon)
    if coincident(origin, site_point):
        return None, 0, True
    if site.accessPoints:
        first = site.accessPoints[0]
        return Coordinates(lat=first.lat, lon=first.lon), None, False
    return None, None, False


def route_for(
    site: Site,
    request: Compare,
    plan: SavedPlan,
    *,
    routing_base_url: str | None,
    now: datetime,
    drive_fn=None,
) -> tuple[dict[str, Any], Coordinates | None, int | None, bool]:
    assert plan.origin is not None
    point, walk, at_origin = access_choice(site, request, plan.origin)
    route = route_estimate(
        origin=plan.origin,
        site=site,
        access_point=point,
        walk_minutes=walk,
        at_origin=at_origin,
        routing_base_url=routing_base_url,
        now=now,
        drive_fn=drive_fn,
    )
    return route, point, walk, at_origin
