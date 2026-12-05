import subprocess

import pytest
from conftest import DATA
from fastapi.testclient import TestClient

from app.core.settings import Settings, settings
from app.environment.import_data import refresh
from app.planning import engine_client
from app.planning.contracts import EngineBestPlan
from app.planning.engine_client import EngineClientError

API = "/api/v1"
CHREA = {"lat": 36.4251, "lon": 2.8782}


@pytest.fixture(scope="module")
def night_data(database):
    refresh(DATA)


@pytest.fixture
def disabled(monkeypatch):
    monkeypatch.setitem(Settings.model_config, "env_file", None)
    monkeypatch.delenv("ASTROGAZE_ENGINE_INTEGRATION_ENABLED", raising=False)
    monkeypatch.delenv("ASTROGAZE_MODEL1_ALLOW_EXPERIMENTAL", raising=False)
    settings.cache_clear()
    yield
    settings.cache_clear()


@pytest.fixture
def enabled(monkeypatch):
    monkeypatch.setenv("ASTROGAZE_ENGINE_INTEGRATION_ENABLED", "true")
    monkeypatch.setenv("ASTROGAZE_MODEL1_ALLOW_EXPERIMENTAL", "false")
    settings.cache_clear()
    yield
    settings.cache_clear()


def provenance(source="fixture", quality="PARTIAL"):
    return {
        "source": source,
        "method": "fixture",
        "retrieved_at_utc": "2026-12-01T18:00:00Z",
        "quality": quality,
        "synthetic": False,
    }


def route():
    return {
        "status": "AVAILABLE",
        "outbound_distance_km": 0.0,
        "outbound_minutes": 0.0,
        "return_distance_km": 0.0,
        "return_minutes": 0.0,
        "walking_distance_m": 0.0,
        "provenance": provenance("Coincident origin/site", "VALID"),
    }


def risk(level="LOW", value=None, unit=None):
    return {
        "risk": level,
        "value": value,
        "unit": unit,
        "explanation": "fixture",
    }


def condition():
    return {
        "method": "RULE_BASED",
        "rule_version": "conditions-0.1",
        "timestamp_utc": "2026-12-01T21:00:00Z",
        "weather_source": "fixture",
        "overall_suitability": "FAVORABLE",
        "explanation": "clear",
        "risks": {
            "cloud_cover": risk(value=0, unit="%"),
            "precipitation": risk(value=0, unit="mm/1h"),
            "temperature": risk(value=10, unit="C"),
            "humidity": risk(value=50, unit="%"),
            "dew": risk(value=5, unit="C"),
            "wind": risk(value=3, unit="m/s"),
        },
        "data_quality": {"status": "COMPLETE", "warnings": []},
        "evidence_provenance": provenance("fixture weather"),
        "independent_factors": {"wind_gust_mps": 5.0},
    }


def ranked_plan(site_id, target_id, *, with_conditions=True):
    slot = {
        "site_id": site_id,
        "target_id": target_id,
        "start_utc": "2026-12-01T21:00:00Z",
        "end_utc": "2026-12-01T21:15:00Z",
        "duration_minutes": 15.0,
        "on_target_minutes": 15.0,
        "observing_segments": [
            {
                "start_utc": "2026-12-01T21:00:00Z",
                "end_utc": "2026-12-01T21:15:00Z",
            }
        ],
        "altitude_deg": 60.0,
        "azimuth_deg": 10.0,
        "transition_start_utc": "2026-12-01T21:00:00Z",
        "transition_minutes": 0.0,
        "quality": 0.8,
        "status": "EXPECTED",
    }
    return {
        "geography": {
            "site": {
                "id": site_id,
                "name": "Private pin",
                "latitude": CHREA["lat"],
                "longitude": CHREA["lon"],
                "access_status": "UNKNOWN",
                "route": route(),
                "provenance": provenance("private site"),
            },
            "feasible": True,
            "available_windows": [
                {
                    "start_utc": "2026-12-01T20:45:00Z",
                    "end_utc": "2026-12-01T22:00:00Z",
                }
            ],
            "provisional": False,
        },
        "schedule": {
            "site_id": site_id,
            "available_windows": [
                {
                    "start_utc": "2026-12-01T20:45:00Z",
                    "end_utc": "2026-12-01T22:00:00Z",
                }
            ],
            "slots": [slot],
            "condition_assessments": [condition()] if with_conditions else [],
            "darkness": {
                "site_id": site_id,
                "brightness_mag_arcsec2": 21.5,
                "provenance": provenance("backend darkness baseline"),
            },
            "quality_flags": ["ENGINE_FIXTURE"],
            "warnings": ["engine fixture warning"],
        },
        "eligible": True,
        "component_scores": {"quality": 0.8},
        "overall_score": 0.8,
        "explanations": ["fixture explanation"],
        "return_home_utc": "2026-12-01T22:00:00Z",
    }


def best_plan_payload(site_id, target_id, *, selected=True, with_conditions=True):
    return {
        "recommendation_id": "fixture-recommendation",
        "selected": (
            ranked_plan(site_id, target_id, with_conditions=with_conditions)
            if selected
            else None
        ),
        "alternatives": [],
        "explanations": ["fixture"],
        "data_sources": ["fixture"],
        "quality_flags": ["FIXTURE"],
        "confidence_limitations": ["fixture limitation"],
        "policy_version": "balanced-0.1",
        "engine_versions": {"site_selection": "fixture"},
        "created_at_utc": "2026-12-01T18:00:00Z",
        "synthetic_demo": False,
    }


def create(
    client, *, target_name="Andromeda Galaxy", instrument="nakedEye", technique="visual"
):
    targets = client.get(API + "/targets", params={"q": target_name}).json()
    assert targets, f"catalogue target {target_name} is missing"
    target = targets[0]
    pin = client.post(
        API + "/plans",
        json={"siteSelection": {"mode": "privatePin", "name": "Engine pin", **CHREA}},
    ).json()["siteSelection"]["siteId"]
    gear = {"instrumentType": instrument, "setupMinutes": 2}
    if instrument != "nakedEye":
        gear["slewSeconds"] = 30
    response = client.post(
        API + "/plans",
        json={
            "origin": CHREA,
            "siteSelection": {"mode": "fixed", "siteId": pin},
            "timeZone": "Africa/Algiers",
            "earliestDepartureAt": "2026-12-01T20:45Z",
            "latestFinishAt": "2026-12-01T22:00Z",
            "gear": {"configuration": gear},
            "targets": [
                {
                    "targetId": target["id"],
                    "requiredMinutes": 15,
                    "technique": technique,
                    "priority": 4,
                    "mustSee": True,
                }
            ],
        },
    )
    assert response.status_code == 201, response.text
    return response.json(), pin


def run(client, plan):
    return client.post(
        API + f"/plans/{plan['id']}/best-plan",
        json={
            "expectedVersion": plan["inputVersion"],
            "weather": "organizer",
            "setupMinutes": 2,
        },
    )


def test_disabled_by_default(clients, night_data, disabled):
    web = clients[0]
    plan, _ = create(web)
    response = run(web, plan)
    assert response.status_code == 503
    assert response.json()["detail"]["code"] == "ENGINE_INTEGRATION_DISABLED"


def test_requires_authentication(database, night_data, enabled):
    from app.main import app

    with TestClient(app) as anonymous:
        response = anonymous.post(
            API + "/plans/00000000-0000-0000-0000-000000000000/best-plan",
            json={"expectedVersion": 1, "weather": "organizer"},
        )
    assert response.status_code == 401


def test_owner_scoping(clients, night_data, enabled):
    web, _, other = clients
    plan, _ = create(web)
    assert run(other, plan).status_code == 404


def test_unsupported_translation_is_422_without_engine(
    clients, night_data, enabled, monkeypatch
):
    web = clients[0]
    plan, _ = create(web, instrument="camera")

    def forbidden(*args, **kwargs):
        raise AssertionError("engine must not run for an unsupported translation")

    monkeypatch.setattr("app.planning.service.run_engine", forbidden)
    response = run(web, plan)
    assert response.status_code == 422
    assert response.json()["detail"]["code"] == "UNSUPPORTED_TECHNIQUE"


def test_selected_plan_is_typed_and_preserves_plan_target_ids(
    clients, night_data, enabled, monkeypatch
):
    web = clients[0]
    plan, pin = create(web)
    target = plan["targets"][0]
    payload = best_plan_payload(pin, target["id"])

    def fake(packet):
        assert packet["scenario"]["request"]["fixed_site_id"] == pin
        assert packet["options"]["allow_experimental_model1"] is False
        return EngineBestPlan.model_validate(payload)

    monkeypatch.setattr("app.planning.service.run_engine", fake)
    response = run(web, plan)
    assert response.status_code == 200, response.text
    body = response.json()
    assert body["selected"]["site"]["id"] == pin
    assert body["selected"]["slots"][0]["planTargetId"] == target["id"]
    assert body["selected"]["slots"][0]["targetId"] == target["targetId"]
    assert body["selected"]["conditions"][0]["method"] == "RULE_BASED"
    assert body["modelStatus"] == {
        "model1": "DISABLED",
        "model2Conditions": "RULE_BASED",
        "model2Lightgbm": "MODEL_UNAVAILABLE",
    }
    assert body["engineVersions"] == {"site_selection": "fixture"}
    assert any("Model 1 darkness: DISABLED" in item for item in body["warnings"])
    assert any("not a probability" in item for item in body["confidenceLimitations"])


def test_no_feasible_plan_is_not_a_confidence_claim(
    clients, night_data, enabled, monkeypatch
):
    web = clients[0]
    plan, pin = create(web)
    payload = best_plan_payload(pin, plan["targets"][0]["id"], selected=False)
    monkeypatch.setattr(
        "app.planning.service.run_engine",
        lambda packet: EngineBestPlan.model_validate(payload),
    )
    response = run(web, plan)
    assert response.status_code == 200
    body = response.json()
    assert body["selected"] is None
    assert "NO_FEASIBLE_PLAN" in body["warnings"]
    assert body["modelStatus"]["model2Conditions"] == "UNAVAILABLE"


def test_missing_conditions_are_reported_without_invented_weather(
    clients, night_data, enabled, monkeypatch
):
    web = clients[0]
    plan, pin = create(web)
    payload = best_plan_payload(pin, plan["targets"][0]["id"], with_conditions=False)
    monkeypatch.setattr(
        "app.planning.service.run_engine",
        lambda packet: EngineBestPlan.model_validate(payload),
    )
    body = run(web, plan).json()
    assert body["selected"]["conditions"] == []
    assert "WEATHER_UNAVAILABLE" in body["warnings"]
    assert body["modelStatus"]["model2Conditions"] == "UNAVAILABLE"


def test_engine_failure_maps_to_structured_status(
    clients, night_data, enabled, monkeypatch
):
    web = clients[0]
    plan, _ = create(web)

    def failed(packet):
        raise EngineClientError("ENGINE_TIMEOUT", "engine timed out", 504)

    monkeypatch.setattr("app.planning.service.run_engine", failed)
    response = run(web, plan)
    assert response.status_code == 504
    assert response.json()["detail"] == {
        "code": "ENGINE_TIMEOUT",
        "message": "engine timed out",
    }


def test_stale_plan_during_engine_run_is_409(clients, night_data, enabled, monkeypatch):
    web = clients[0]
    plan, pin = create(web)
    payload = best_plan_payload(pin, plan["targets"][0]["id"])

    def stale(packet):
        changed = web.patch(
            API + "/plans/" + plan["id"],
            json={
                "expectedVersion": plan["inputVersion"],
                "latestFinishAt": "2026-12-01T22:30Z",
            },
        )
        assert changed.status_code == 200, changed.text
        return EngineBestPlan.model_validate(payload)

    monkeypatch.setattr("app.planning.service.run_engine", stale)
    response = run(web, plan)
    assert response.status_code == 409


def test_existing_recommendations_endpoint_still_works(clients, night_data, enabled):
    web = clients[0]
    plan, _ = create(web)
    response = web.post(
        API + f"/plans/{plan['id']}/recommendations",
        json={
            "expectedVersion": plan["inputVersion"],
            "weather": "organizer",
            "setupMinutes": 2,
        },
    )
    assert response.status_code == 201, response.text
    assert "options" in response.json()


def _engine_interpreter_ready():
    root = engine_client.resolve_root()
    if not (root / engine_client.RUNNER_RELATIVE).is_file():
        return False
    python = engine_client.resolve_python(root)
    if not python.is_file():
        return False
    probe = subprocess.run(
        [str(python), "-c", "import pydantic, astropy"],
        capture_output=True,
        text=True,
        timeout=30,
        check=False,
    )
    return probe.returncode == 0


def test_real_engine_end_to_end(clients, night_data, enabled):
    if not _engine_interpreter_ready():
        pytest.skip("Run the engine suite with its documented virtual environment")
    web = clients[0]
    plan, pin = create(web)
    response = run(web, plan)
    assert response.status_code == 200, response.text
    body = response.json()
    assert body["recommendationId"]
    assert body["selected"] is not None
    assert body["selected"]["site"]["id"] == pin
    assert body["selected"]["slots"]
    assert body["modelStatus"]["model1"] == "DISABLED"
    assert body["modelStatus"]["model2Conditions"] == "RULE_BASED"
    assert body["modelStatus"]["model2Lightgbm"] == "MODEL_UNAVAILABLE"


def test_persisted_engine_schedule_starts_trip(clients, night_data, enabled):
    web, _, other = clients
    plan, pin = create(web)
    path = f"{API}/plans/{plan['id']}"
    response = web.post(
        path + "/best-plan?save=true",
        json={
            "expectedVersion": plan["inputVersion"],
            "weather": "organizer",
            "setupMinutes": 2,
        },
    )
    assert response.status_code == 200, response.text
    result = response.json()
    assert web.get(path + "/best-plan").json() == result
    trip = web.post(
        path + "/trips",
        json={
            "comparisonId": result["comparisonId"],
            "optionId": result["optionIds"][pin],
            "expectedVersion": plan["inputVersion"],
        },
    )
    assert trip.status_code == 201, trip.text
    summary = web.get(f"{API}/trips/{trip.json()['id']}/summary").json()
    assert {
        s["planTargetId"]
        for s in summary["accepted"]["slots"]
        if s["kind"] == "observe"
    } == {s["planTargetId"] for s in result["selected"]["slots"]}
    assert other.get(path + "/best-plan").json() is None


def test_nearby_origin_can_be_saved_and_started(clients, night_data, enabled):
    if not _engine_interpreter_ready():
        pytest.skip("Run the engine suite with its documented virtual environment")
    web = clients[0]
    plan, _ = create(web)
    path = f"{API}/plans/{plan['id']}"
    patch = web.patch(
        path,
        json={
            "expectedVersion": plan["inputVersion"],
            "maxTravelMinutes": 60,
            "siteSelection": {
                "mode": "nearby",
                "areas": [
                    {"lat": 0, "lon": 0, "radiusKm": 0.01},
                ],
            },
        },
    )
    assert patch.status_code == 200, patch.text
    version = patch.json()["inputVersion"]
    response = web.post(
        path + "/best-plan?save=true",
        json={"expectedVersion": version, "weather": "organizer"},
    )
    assert response.status_code == 200, response.text
    result = response.json()
    selected = result["selected"]
    assert selected["site"]["name"] == "Departure location"
    assert web.get(path + "/best-plan").json() == result
    option_id = result["optionIds"][selected["site"]["id"]]
    trip = web.post(
        path + "/trips",
        json={
            "expectedVersion": version,
            "comparisonId": result["comparisonId"],
            "optionId": option_id,
        },
    )
    assert trip.status_code == 201, trip.text


def test_second_night_alternative_survives_reload_and_trip_selection(
    clients, night_data, enabled, monkeypatch
):
    web, _, other = clients
    plan, first = create(web)
    second = web.post(
        API + "/plans",
        json={"siteSelection": {"mode": "privatePin", "name": "Second ridge", **CHREA}},
    ).json()["siteSelection"]["siteId"]
    path = API + "/plans/" + plan["id"]
    nights = [
        {
            "earliestDepartureAt": f"2026-12-0{n}T20:45Z",
            "latestReturnAt": f"2026-12-0{n}T22:00Z",
        }
        for n in (1, 2)
    ]
    patch = web.patch(
        path,
        json={
            "expectedVersion": 1,
            "candidateNights": nights,
            "origin": {"lat": 36, "lon": 3},
            "siteSelection": {"mode": "nearby", "areas": [{**CHREA, "radiusKm": 0.1}]},
            "maxTravelMinutes": None,
        },
    )
    assert patch.status_code == 200, patch.text
    target = plan["targets"][0]["id"]
    payload = best_plan_payload(first, target)
    payload["alternatives"] = [ranked_plan(second, target)]
    import json

    payload = json.loads(json.dumps(payload).replace("2026-12-01", "2026-12-02"))
    monkeypatch.setattr(
        "app.planning.service.run_engine",
        lambda packet: EngineBestPlan.model_validate(payload),
    )
    result = web.post(
        path + "/best-plan?save=true&nightDate=2026-12-02",
        json={"expectedVersion": 2, "weather": "organizer", "packMinutes": 0},
    )
    assert result.status_code == 200, result.text
    saved = result.json()
    assert web.get(path + "/best-plan?nightDate=2026-12-01").json() is None
    assert web.get(path + "/best-plan?nightDate=2026-12-02").json() == saved
    assert (
        other.get(path + "/best-plan?comparisonId=" + saved["comparisonId"]).json()
        is None
    )
    choice = web.post(
        path + "/trips",
        json={
            "expectedVersion": 2,
            "comparisonId": saved["comparisonId"],
            "optionId": saved["optionIds"][second],
        },
    )
    assert choice.status_code == 201, choice.text
    summary = web.get(API + "/trips/" + choice.json()["id"] + "/summary").json()
    assert summary["accepted"]["site"]["id"] == second
    assert summary["accepted"]["slots"][-1]["startsAt"].startswith("2026-12-02")
