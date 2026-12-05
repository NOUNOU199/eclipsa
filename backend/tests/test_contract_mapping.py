from datetime import UTC, date, datetime, timedelta, timezone
from uuid import uuid4

import pytest

from app.catalog import Target
from app.core.contracts import Coordinates
from app.environment.darkness import Baseline
from app.environment.providers import Conditions, Measurements, Route
from app.equipment import Gear
from app.planning import mappers
from app.plans.schemas import Fixed, Nearby, SavedPlan, SavedTarget, Snapshot
from app.scheduling.schemas import Compare
from app.sites import HorizonSector, Site

NOW = datetime(2026, 12, 1, 18, tzinfo=UTC)


def star(**overrides):
    values = {
        "id": uuid4(),
        "source": "organizer",
        "sourceId": "star-1",
        "name": "Polaris",
        "commonName": "Polaris",
        "objectType": "Star",
        "raDegrees": 37.95,
        "decDegrees": 89.26,
        "apparentMagnitude": 1.98,
    }
    values.update(overrides)
    return Target(**values)


def site(**overrides):
    values = {
        "id": uuid4(),
        "name": "Ridge",
        "source": "organizer",
        "sourceId": "site-1",
        "private": False,
        "lat": 36.42,
        "lon": 2.87,
        "elevationMeters": 1200.0,
    }
    values.update(overrides)
    return Site(**values)


def saved_target(target, **overrides):
    values = {
        "id": uuid4(),
        "targetId": target.id,
        "technique": "visual",
        "requiredMinutes": 20,
        "priority": 4,
        "mustSee": True,
    }
    values.update(overrides)
    return SavedTarget(**values)


def make_plan(targets, gear, *, site_selection, **overrides):
    snapshot = Snapshot(id=uuid4(), capturedAt=NOW, presetId=None, configuration=gear)
    values = {
        "id": uuid4(),
        "createdAt": NOW,
        "inputVersion": 1,
        "origin": Coordinates(lat=36.42, lon=2.87),
        "timeZone": "Africa/Algiers",
        "earliestDepartureAt": NOW,
        "latestFinishAt": NOW + timedelta(hours=6),
        "latestReturnAt": None,
        "maxTravelMinutes": 60,
        "accessNeeds": None,
        "siteSelection": site_selection,
        "targets": targets,
        "currentGearId": snapshot.id,
        "gearSnapshots": [snapshot],
    }
    values.update(overrides)
    return SavedPlan(**values)


def candidate(site_id, label="candidate"):
    return {
        "id": str(site_id),
        "name": label,
        "latitude": 36.42,
        "longitude": 2.87,
        "timezone": "Africa/Algiers",
        "provenance": {
            "source": "test",
            "method": "fixture",
            "retrieved_at_utc": NOW.isoformat(),
        },
    }


def test_identifier_preserves_uuid_as_stable_string():
    value = uuid4()
    assert mappers.identifier(value) == str(value)


def test_naive_timestamp_is_rejected():
    with pytest.raises(mappers.MappingError) as error:
        mappers.utc(datetime(2026, 1, 1, 20), "startsAt")
    assert error.value.code == "NAIVE_TIMESTAMP"


def test_aware_timestamp_is_normalised_to_utc():
    value = datetime(2026, 1, 1, 21, tzinfo=timezone(timedelta(hours=1)))
    assert mappers.utc(value, "startsAt") == datetime(2026, 1, 1, 20, tzinfo=UTC)


@pytest.mark.parametrize(
    ("technique", "instrument", "expected"),
    [
        ("visual", "nakedEye", "naked_eye"),
        ("visual", "binoculars", "binocular"),
        ("visual", "telescope", "visual_telescope"),
        ("photo", "telescope", "astrophotography"),
        ("photo", "camera", "astrophotography"),
    ],
)
def test_observation_technique_mapping(technique, instrument, expected):
    assert mappers.observation_technique(technique, instrument) == expected


@pytest.mark.parametrize(
    ("technique", "instrument"),
    [("visual", "camera"), ("visual", "other"), ("unknown", "telescope")],
)
def test_unsupported_technique_is_explicit(technique, instrument):
    with pytest.raises(mappers.MappingError) as error:
        mappers.observation_technique(technique, instrument)
    assert error.value.code == "UNSUPPORTED_TECHNIQUE"


@pytest.mark.parametrize(
    ("object_type", "expected"),
    [
        ("Star", "star"),
        ("Double Star", "double_star"),
        ("Variable Star", "variable_star"),
        ("Open Cluster", "open_cluster"),
        ("Globular Cluster", "globular_cluster"),
        ("Galaxy", "galaxy"),
        ("Planetary Nebula", "nebula"),
        ("Supernova Remnant", "nebula"),
        ("Asteroid", "minor_planet"),
        ("Comet", "comet"),
    ],
)
def test_target_category_mapping(object_type, expected):
    assert mappers.target_category(object_type) == expected


def test_unsupported_target_category_is_explicit():
    with pytest.raises(mappers.MappingError) as error:
        mappers.target_category("Asterism")
    assert error.value.code == "UNSUPPORTED_TARGET_CATEGORY"


def test_missing_target_coordinates_is_explicit():
    target = star().model_copy(update={"raDegrees": None, "decDegrees": None})
    with pytest.raises(mappers.MappingError) as error:
        mappers.target_definition(target, engine_id="t", technique="naked_eye", now=NOW)
    assert error.value.code == "MISSING_TARGET_COORDINATES"


def test_duration_and_priority_are_explicit_numbers():
    target = star()
    payload = mappers.target_request(
        saved_target(target), target, technique="naked_eye", now=NOW
    )
    assert payload["duration_minutes"] == 20.0
    assert payload["priority"] == 4.0
    assert payload["must_see"] is True


def test_incomplete_event_window_is_rejected():
    target = star()
    saved = saved_target(target, eventWindowStart=NOW)
    with pytest.raises(mappers.MappingError) as error:
        mappers.target_request(saved, target, technique="naked_eye", now=NOW)
    assert error.value.code == "INCOMPLETE_EVENT_WINDOW"


def test_target_provenance_is_preserved():
    target = star()
    payload = mappers.target_definition(
        target, engine_id="t", technique="naked_eye", now=NOW
    )
    provenance = payload["provenance"]
    assert provenance["source"] == "organizer"
    assert provenance["quality"] == "PARTIAL"
    assert provenance["retrieved_at_utc"].startswith("2026-12-01T18:00:00")


def test_equipment_maps_wind_but_not_slew_duration():
    gear = Gear(
        instrumentType="telescope",
        apertureMm=150,
        focalLengthMm=750,
        mountType="German Equatorial",
        tracking=True,
        slewSeconds=30,
        windThresholdKmh=18,
        flipRequired=True,
        flipMinutes=5,
        setupMinutes=10,
    )
    payload = mappers.equipment_profile(gear, setup_minutes=10, packing_minutes=0)
    assert payload["instrument_type"] == "telescope"
    assert payload["mount_type"] == "equatorial"
    assert payload["max_wind_speed_mps"] == pytest.approx(5.0)
    assert payload["meridian_flip_minutes"] == 5
    assert "slew_speed_deg_s" not in payload
    assert any("slewSeconds" in note for note in mappers.equipment_limitations(gear))


def test_unsupported_instrument_is_explicit():
    gear = Gear(instrumentType="other")
    with pytest.raises(mappers.MappingError) as error:
        mappers.equipment_profile(gear, setup_minutes=0, packing_minutes=0)
    assert error.value.code == "UNSUPPORTED_EQUIPMENT"


def test_wind_kmh_to_mps_keeps_gust_separate():
    condition = Conditions(
        status="available",
        sourceKind="organizerRecord",
        source="fixture",
        validAt=NOW,
        measurements=Measurements(windSpeedKmh=36, gustSpeedKmh=72),
    )
    payload = mappers.weather_snapshot("site", condition, NOW)
    assert payload["wind_speed_mps"] == pytest.approx(10.0)
    assert payload["wind_gust_mps"] == pytest.approx(20.0)
    assert payload["provenance"]["quality"] == "PARTIAL"


def test_unavailable_weather_is_unknown_not_invented():
    condition = Conditions(
        status="unavailable",
        sourceKind="organizerRecord",
        source="fixture",
        validAt=NOW,
        reason="noMatchingRecord",
    )
    payload = mappers.weather_snapshot("site", condition, NOW)
    assert payload["provenance"]["quality"] == "UNAVAILABLE"
    assert payload["wind_speed_mps"] is None
    assert payload["temperature_c"] is None


def test_backend_bortle_is_not_converted_to_brightness():
    baseline = Baseline(
        status="organizerEstimate", estimatedBortle=5, source="organizer sites"
    )
    payload = mappers.darkness_estimate("site", baseline, NOW)
    assert payload["brightness_mag_arcsec2"] is None
    assert payload["provenance"]["quality"] == "UNKNOWN"
    assert any("Bortle" in note for note in payload["provenance"]["limitations"])


def test_backend_atlas_brightness_is_preserved_as_partial():
    baseline = Baseline(
        status="atlasEstimate",
        brightnessMagPerArcsec2=21.6,
        source="calibrated atlas",
        referenceDate=date(2025, 1, 1),
        viewingDirection="zenith",
    )
    payload = mappers.darkness_estimate("site", baseline, NOW)
    assert payload["brightness_mag_arcsec2"] == 21.6
    assert payload["reference_date"] == "2025-01-01"
    assert payload["provenance"]["quality"] == "PARTIAL"
    assert payload["domain_payload"]["estimatedBortle"] is None


def test_horizon_sectors_become_reported_partial_points():
    site_data = site(
        horizonSectors=[
            HorizonSector(
                azimuthFromDeg=0, azimuthToDeg=90, minimumClearAltitudeDeg=10
            ),
            HorizonSector(
                azimuthFromDeg=90, azimuthToDeg=180, minimumClearAltitudeDeg=20
            ),
            HorizonSector(
                azimuthFromDeg=350, azimuthToDeg=15, minimumClearAltitudeDeg=5
            ),
        ]
    )
    payload = mappers.horizon_profile(site_data, NOW)
    assert payload is not None
    assert payload["confidence"] == "REPORTED"
    assert payload["provenance"]["quality"] == "PARTIAL"
    azimuths = [point["azimuth_deg"] for point in payload["points"]]
    assert len(azimuths) == len(set(azimuths))
    assert all(0 <= value < 360 for value in azimuths)


def test_empty_horizon_is_unknown():
    assert mappers.horizon_profile(site(horizonSectors=[]), NOW) is None


def test_coincident_route_is_valid_zero_evidence():
    origin = Coordinates(lat=36.42, lon=2.87)
    payload = mappers.route_estimate(
        origin=origin,
        site=site(),
        access_point=None,
        walk_minutes=0,
        at_origin=True,
        routing_base_url=None,
        now=NOW,
    )
    assert payload["status"] == "AVAILABLE"
    assert payload["outbound_minutes"] == 0
    assert payload["provenance"]["quality"] == "VALID"


def test_missing_access_or_walk_never_invents_a_route():
    origin = Coordinates(lat=36.0, lon=2.0)
    no_access = mappers.route_estimate(
        origin=origin,
        site=site(),
        access_point=None,
        walk_minutes=None,
        at_origin=False,
        routing_base_url=None,
        now=NOW,
    )
    assert no_access["status"] == "ROUTE_UNAVAILABLE"
    no_walk = mappers.route_estimate(
        origin=origin,
        site=site(),
        access_point=Coordinates(lat=36.1, lon=2.1),
        walk_minutes=None,
        at_origin=False,
        routing_base_url=None,
        now=NOW,
    )
    assert no_walk["status"] == "ROUTE_UNAVAILABLE"
    assert no_walk["provenance"]["quality"] == "UNAVAILABLE"


def test_directed_route_legs_and_walk_distance_are_explicit():
    def fake_drive(origin, access, endpoint):
        seconds = 600 if origin.lat == 36.0 else 1200
        return Route(
            status="available",
            source="fixture",
            durationSeconds=seconds,
            distanceMeters=12000,
        )

    payload = mappers.route_estimate(
        origin=Coordinates(lat=36.0, lon=2.0),
        site=site(),
        access_point=Coordinates(lat=36.1, lon=2.1),
        walk_minutes=5,
        at_origin=False,
        routing_base_url=None,
        now=NOW,
        drive_fn=fake_drive,
    )
    assert payload["status"] == "AVAILABLE"
    assert payload["outbound_minutes"] == 10
    assert payload["return_minutes"] == 20
    assert payload["walking_distance_m"] == pytest.approx(5 * 60 * 1.2)
    assert payload["provenance"]["quality"] == "PARTIAL"


def test_route_provider_failure_is_unavailable():
    def failed(origin, access, endpoint):
        return Route(status="unavailable", source="fixture", reason="down")

    payload = mappers.route_estimate(
        origin=Coordinates(lat=36.0, lon=2.0),
        site=site(),
        access_point=Coordinates(lat=36.1, lon=2.1),
        walk_minutes=5,
        at_origin=False,
        routing_base_url="http://routing.invalid",
        now=NOW,
        drive_fn=failed,
    )
    assert payload["status"] == "ROUTE_UNAVAILABLE"


def test_plan_request_preserves_ids_timezone_and_windows():
    gear = Gear(
        instrumentType="telescope",
        windThresholdKmh=28,
        slewSeconds=30,
        setupMinutes=2,
    )
    target = star()
    requested = saved_target(target)
    fixed = Fixed(mode="fixed", siteId=uuid4())
    plan = make_plan([requested], gear, site_selection=fixed)
    candidate_payload = candidate(fixed.siteId)
    request = Compare(expectedVersion=1, weather="organizer", setupMinutes=2)
    payload = mappers.plan_request(
        plan,
        request,
        gear=gear,
        setup_minutes=2,
        candidates=[candidate_payload],
        targets=[{"target": {"id": str(requested.id)}}],
        technique="visual_telescope",
        now=NOW,
    )
    assert payload["request_id"] == f"plan:{plan.id}:v1"
    assert payload["fixed_site_id"] == str(fixed.siteId)
    assert payload["include_origin"] is False
    assert payload["origin"]["timezone"] == "Africa/Algiers"
    assert payload["available_windows"][0]["start_utc"].startswith(
        "2026-12-01T18:00:00"
    )
    assert payload["travel"]["max_drive_minutes"] == 60
    assert payload["observer"]["technique"] == "visual_telescope"
    assert payload["equipment"]["max_wind_speed_mps"] == pytest.approx(28 / 3.6)


def test_nearby_plan_includes_origin_as_candidate():
    gear = Gear(instrumentType="nakedEye")
    plan = make_plan(
        [saved_target(star())],
        gear,
        site_selection=Nearby(mode="nearby", radiusKm=10),
    )
    request = Compare(expectedVersion=1, weather="organizer")
    payload = mappers.plan_request(
        plan,
        request,
        gear=gear,
        setup_minutes=0,
        candidates=[candidate(uuid4())],
        targets=[],
        technique="naked_eye",
        now=NOW,
    )
    assert payload["include_origin"] is True
    assert payload["fixed_site_id"] is None


def test_mixed_techniques_are_rejected_explicitly():
    gear = Gear(instrumentType="telescope")
    plan = make_plan(
        [
            saved_target(star(), technique="visual"),
            saved_target(star(), technique="photo"),
        ],
        gear,
        site_selection=Nearby(mode="nearby", radiusKm=10),
    )
    with pytest.raises(mappers.MappingError) as error:
        mappers.plan_technique(plan, gear)
    assert error.value.code == "UNSUPPORTED_MIXED_TECHNIQUES"


def test_missing_window_is_rejected():
    gear = Gear(instrumentType="nakedEye")
    plan = make_plan(
        [saved_target(star())],
        gear,
        site_selection=Nearby(mode="nearby", radiusKm=10),
        latestFinishAt=None,
        latestReturnAt=None,
    )
    request = Compare(expectedVersion=1, weather="organizer")
    with pytest.raises(mappers.MappingError) as error:
        mappers.plan_request(
            plan,
            request,
            gear=gear,
            setup_minutes=0,
            candidates=[],
            targets=[],
            technique="naked_eye",
            now=NOW,
        )
    assert error.value.code == "MISSING_OBSERVATION_WINDOW"


def test_scenario_packet_carries_experimental_flag():
    gear = Gear(instrumentType="nakedEye")
    plan = make_plan(
        [saved_target(star())],
        gear,
        site_selection=Nearby(mode="nearby", radiusKm=10),
    )
    packet = mappers.scenario_packet(
        plan, {"request_id": "x"}, [], [], allow_experimental_model1=True
    )
    assert packet["options"]["allow_experimental_model1"] is True
    assert packet["scenario"]["request"] == {"request_id": "x"}
