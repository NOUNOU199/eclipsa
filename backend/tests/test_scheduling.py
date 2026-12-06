from datetime import UTC, datetime, timedelta
from uuid import UUID, uuid4

import pytest
from conftest import DATA
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.catalog import Target
from app.db import engine
from app.environment.astronomy import sky_at
from app.environment.import_data import refresh
from app.environment.providers import Route
from app.scheduling.geometry import NightSky
from app.sites import HorizonSector, Site

API = "/api/v1"
CHREA = {"lat": 36.4251, "lon": 2.8782}


@pytest.fixture(scope="module")
def night_data(database):
    refresh(DATA)


def create(client, **fields):
    t = client.get(API + "/targets", params={"q": "Andromeda Galaxy"}).json()[0]
    site = client.get(API + "/sites", params={**CHREA, "radiusKm": 0.05}).json()[0]
    data = {
        "origin": CHREA,
        "siteSelection": {"mode": "fixed", "siteId": site["id"]},
        "timeZone": "Africa/Algiers",
        "earliestDepartureAt": "2026-12-01T20:45Z",
        "latestFinishAt": "2026-12-01T22:00Z",
        "gear": {
            "configuration": {
                "instrumentType": "telescope",
                "windThresholdKmh": 28,
                "slewSeconds": 30,
                "setupMinutes": 2,
            }
        },
        "targets": [
            {
                "targetId": t["id"],
                "requiredMinutes": 15,
                "technique": "visual",
                "priority": 4,
                "mustSee": True,
            }
        ],
    }
    r = client.post(API + "/plans", json={**data, **fields})
    assert r.status_code == 201, r.text
    return r.json()


def run(client, p, **fields):
    return client.post(
        API + f"/plans/{p['id']}/recommendations",
        json={"expectedVersion": 1, "weather": "organizer", **fields},
    )


def test_chrea_block_and_frozen_history(clients, night_data):
    web, mobile, other = clients
    p = create(web)
    r = run(web, p)
    assert r.status_code == 201, r.text
    result = r.json()
    (opt,) = result["options"]
    assert (
        result["status"] == "optionsAvailable"
        and opt["gearSnapshotId"] == p["currentGearId"]
    )
    assert opt["mustSeeScheduled"] == 1 and opt["priorityCovered"] == 4
    assert [s["kind"] for s in opt["slots"]] == ["setup", "slew", "observe"]
    obs = opt["slots"][-1]
    assert obs["startsAt"] == "2026-12-01T21:00:00Z"
    assert obs["endsAt"] == "2026-12-01T21:15:00Z"
    assert opt["conditions"][0]["measurements"]["windSpeedKmh"] == 34.9
    url = API + f"/plans/{p['id']}/recommendations/{result['id']}"
    assert other.get(url).status_code == 404 and run(other, p).status_code == 404
    edit = mobile.patch(
        API + "/plans/" + p["id"],
        json={
            "expectedVersion": 1,
            "gear": None,
            "targets": {"remove": [obs["planTargetId"]]},
        },
    )
    assert (
        edit.status_code == 200
        and mobile.get(url).json() == result
        and run(web, p).status_code == 409
    )


def test_reject_incomplete_and_bound_the_night(clients):
    web = clients[0]
    draft = web.post(API + "/plans", json={}).json()
    assert run(web, draft).status_code == 422
    no_pack = create(web, latestReturnAt="2026-12-01T23:00Z")
    assert "packMinutes" in run(web, no_pack).json()["detail"]
    long = create(web, latestFinishAt="2026-12-03T20:00Z")
    assert run(web, long).status_code == 422


def test_home_and_event_bounds(clients, monkeypatch, night_data):
    web = clients[0]
    p = create(
        web, origin={"lat": 36.75, "lon": 3.06}, latestReturnAt="2026-12-01T22:10Z"
    )
    site = p["siteSelection"]["siteId"]

    # Two directions have different road durations.
    def routed(origin, access, endpoint):
        seconds = 600 if origin.lat == 36.75 else 1200
        return Route(
            status="available",
            source="test",
            durationSeconds=seconds,
            distanceMeters=12000,
        )

    monkeypatch.setattr("app.scheduling.service.drive", routed)
    opts = {"packMinutes": 15, "access": {site: {"point": CHREA, "walkMinutes": 5}}}
    result = run(web, p, **opts).json()
    opt = result["options"][0]
    assert (
        opt["readyAt"] == "2026-12-01T21:02:00Z"
        and opt["finishBy"] == "2026-12-01T21:30:00Z"
    )
    target = p["targets"][0]["id"]
    web.patch(
        API + "/plans/" + p["id"],
        json={
            "expectedVersion": 1,
            "targets": {
                "edit": [{"id": target, "eventWindowStart": "2026-12-01T21:20Z"}]
            },
        },
    )
    late = run(web, p, expectedVersion=2, **opts).json()
    assert (
        late["status"] == "noFit"
        and "noContinuousWindow" in late["options"][0]["assessments"][0]["reasons"]
    )
    assert run(web, p, expectedVersion=2, packMinutes=0).json()["options"][0][
        "reasons"
    ] == ["unknownAccessPoint"]


def test_rank_separate_schedules_and_private_shortlist(clients):
    web, _, other = clients
    coords = {"lat": 36.0, "lon": 2.0}

    def pin(client, name):
        return client.post(
            API + "/plans",
            json={"siteSelection": {"mode": "privatePin", "name": name, **coords}},
        ).json()["siteSelection"]["siteId"]

    blocked = pin(web, "Hill")
    usable = pin(web, "Clearing")
    pin(other, "Other owner")
    with Session(engine()) as db, db.begin():
        db.execute(
            text(
                """UPDATE sites SET data=data || CAST(:skyline AS jsonb) WHERE id=:id"""
            ),
            {
                "id": UUID(blocked),
                "skyline": '{"horizonSectors":[{"azimuthFromDeg":0,"azimuthToDeg":360,"minimumClearAltitudeDeg":90}]}',
            },
        )
    p = create(
        web,
        origin=coords,
        siteSelection={"mode": "nearby", "radiusKm": 0.001},
        maxTravelMinutes=1,
    )
    result = run(web, p).json()
    first, second = result["options"]
    assert [o["site"]["id"] for o in (first, second)] == [usable, blocked]
    assert (
        first["rank"] == 1
        and first["observedMinutes"] == 15
        and second["observedMinutes"] == 0
    )
    assert "skyline" in second["assessments"][0]["reasons"]
    assert "provisionalWeather" in first["warnings"]
    assert first["scheduleId"] != second["scheduleId"]
    empty = create(
        web,
        origin={"lat": 0, "lon": 0},
        siteSelection={"mode": "nearby", "radiusKm": 0.001},
        maxTravelMinutes=1,
    )
    assert run(web, empty).json()["reasons"] == ["noCandidateInRadius"]


def test_narrow_obstruction_and_meridian_crossing():
    at = datetime(2026, 12, 1, 19, tzinfo=UTC)
    site = Site(
        id=uuid4(), name="fixture", source=None, sourceId=None, private=True, **CHREA
    )
    obj = Target(
        id=uuid4(),
        source="test",
        sourceId="fixture",
        name="star",
        commonName=None,
        objectType="Star",
        raDegrees=10.6847,
        decDegrees=41.2688,
        apparentMagnitude=3.44,
    )
    pos = sky_at(
        site.lat,
        site.lon,
        0,
        at + timedelta(seconds=15),
        fixed=(obj.raDegrees, obj.decDegrees),
    )
    site.horizonSectors = [
        HorizonSector(
            azimuthFromDeg=pos.targetAzimuthDeg - 0.001,
            azimuthToDeg=pos.targetAzimuthDeg + 0.001,
            minimumClearAltitudeDeg=90,
        )
    ]
    assert list(NightSky(site).cells(obj, at, 1, False, None)) == ["skyline"]
    site.horizonSectors = []
    cells = list(NightSky(site).cells(obj, at, 360, False, 5))
    assert cells.count("meridianFlip") >= 5


def test_edit_during_provider_call_is_atomic(clients, monkeypatch):
    web, mobile, _ = clients
    p = create(web)

    def racing_forecast(lat, lon, hours):
        assert (
            mobile.patch(
                API + "/plans/" + p["id"],
                json={"expectedVersion": 1, "maxTravelMinutes": 1},
            ).status_code
            == 200
        )
        return []

    monkeypatch.setattr("app.scheduling.service.forecast_hours", racing_forecast)
    assert run(web, p, weather="live").status_code == 409
    with Session(engine()) as db:
        assert (
            db.scalar(
                text("SELECT count(*) FROM comparisons WHERE plan_id=:id"),
                {"id": UUID(p["id"])},
            )
            == 0
        )


def test_standard_comparison_uses_selected_candidate_night(clients, night_data):
    web = clients[0]
    plan = create(
        web,
        candidateNights=[
            {
                "earliestDepartureAt": "2026-12-03T20:45Z",
                "latestFinishAt": "2026-12-03T22:00Z",
            }
        ],
    )
    path = f"{API}/plans/{plan['id']}/recommendations"
    body = {"expectedVersion": 1, "weather": "organizer"}
    wrong_date = web.post(path, params={"nightDate": "2026-12-04"}, json=body)
    assert wrong_date.status_code == 422
    run = web.post(path, params={"nightDate": "2026-12-03"}, json=body)
    assert run.status_code == 201, run.text
    assert run.json()["plan"]["earliestDepartureAt"] == "2026-12-03T20:45:00Z"
    assert run.json()["plan"]["latestFinishAt"] == "2026-12-03T22:00:00Z"
    assert web.get(path + "/" + run.json()["id"]).json() == run.json()
    assert (
        web.get(f"{API}/plans/{plan['id']}").json()["earliestDepartureAt"]
        == "2026-12-01T20:45:00Z"
    )
