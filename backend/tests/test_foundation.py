import json
from concurrent.futures import ThreadPoolExecutor
from threading import Barrier
from uuid import uuid4

import jwt
import pytest
from conftest import DATA, ISSUER, SECRET, token
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.db import engine
from app.import_catalog import (
    DSO_FILE,
    PRESET_FILE,
    SITE_FILE,
    STAR_FILE,
    import_catalog,
)

API = "/api/v1"


def ok(response, status=200):
    assert response.status_code == status, response.text
    return response.json()


def test_full_import_and_shared_draft(clients, database):
    web, mobile, other = clients
    assert ok(web.get(API + "/health")) == {"status": "ok"}
    assert [
        database[file]["inserted"]
        for file in (STAR_FILE, DSO_FILE, SITE_FILE, PRESET_FILE)
    ] == [15000, 4998, 5000, 4]
    assert database[DSO_FILE]["conflictIds"] == ["NGC-7000"]
    assert database[DSO_FILE]["skipped"] == 35
    (obj,) = ok(web.get(API + "/targets", params={"q": "Andromeda Galaxy"}))
    assert ok(web.get(API + "/targets/" + obj["id"])) == obj
    nearby = ok(
        web.get(API + "/sites", params={"lat": 36.4251, "lon": 2.8782, "radiusKm": 0.1})
    )
    site = nearby[0]
    assert site["distanceKm"] == 0 and site["bortleSource"] == SITE_FILE
    naked = next(
        p for p in ok(web.get(API + "/equipment/presets")) if p["sourceId"] == "EQ-EYE"
    )
    body = {
        "targets": [
            {"targetId": obj["id"], "technique": "visual", "requiredMinutes": 20}
        ],
        "gear": {"presetId": naked["id"]},
        "siteSelection": {"mode": "fixed", "siteId": site["id"]},
        "timeZone": "Africa/Algiers",
        "earliestDepartureAt": "2026-12-04T20:00:00+01:00",
        "latestFinishAt": "2026-12-05T02:00:00+01:00",
    }
    plan = ok(web.post(API + "/plans", json=body), 201)
    url = API + "/plans/" + plan["id"]
    assert plan["earliestDepartureAt"] == "2026-12-04T19:00:00Z"
    again = import_catalog(DATA)
    assert all(row["inserted"] == row["updated"] == 0 for row in again.values())
    assert ok(mobile.get(url)) == plan
    assert ok(mobile.get(API + "/me/plans"))[0]["id"] == plan["id"]
    assert ok(mobile.get(API + "/targets/" + obj["id"])) == obj
    assert ok(mobile.get(API + "/sites/" + site["id"]))["sourceId"] == site["sourceId"]
    assert ok(other.get(API + "/me/plans")) == []
    assert (
        other.get(url).status_code
        == other.patch(url, json={"expectedVersion": 1}).status_code
        == 404
    )
    target_id = plan["targets"][0]["id"]
    (old,) = plan["gearSnapshots"]
    assert old["configuration"]["instrumentType"] == "nakedEye"
    new = ok(
        mobile.patch(
            url,
            json={
                "expectedVersion": 1,
                "gear": {
                    "configuration": {"instrumentType": "binoculars", "apertureMm": 50}
                },
                "targets": {"edit": [{"id": target_id, "requiredMinutes": 30}]},
                "latestFinishAt": None,
            },
        )
    )
    assert new["inputVersion"] == 2 and new["targets"][0]["id"] == target_id
    assert (
        new["targets"][0]["requiredMinutes"] == 30
        and new["targets"][0]["technique"] == "visual"
    )
    assert new["latestFinishAt"] is None and new["timeZone"] == "Africa/Algiers"
    assert (
        new["gearSnapshots"][0] == old
        and new["currentGearId"] == new["gearSnapshots"][1]["id"] != old["id"]
    )
    clear = ok(
        web.patch(
            url,
            json={
                "expectedVersion": 2,
                "gear": None,
                "targets": {"remove": [target_id]},
            },
        )
    )
    assert (
        clear["currentGearId"] is None
        and clear["gearSnapshots"] == new["gearSnapshots"]
        and clear["targets"] == []
    )


def test_private_pin_and_rollback(clients):
    web, _, other = clients
    pin = {
        "mode": "privatePin",
        "lat": 2,
        "lon": 1,
        "accessPoints": [{"lat": 2.01, "lon": 1.02, "kind": "parking"}],
    }
    plan = ok(web.post(API + "/plans", json={"siteSelection": pin}), 201)
    url = API + "/plans/" + plan["id"]
    site_url = API + "/sites/" + plan["siteSelection"]["siteId"]
    site = ok(web.get(site_url))
    assert site["accessPoints"][0]["lat"] != site["lat"] and site["private"]
    assert site["skylineCoverage"] == "unknown" and site["estimatedBortle"] is None
    assert other.get(site_url).status_code == 404
    assert (
        other.post(
            API + "/plans", json={"siteSelection": plan["siteSelection"]}
        ).status_code
        == 404
    )
    search = {"lat": 2, "lon": 1, "radiusKm": 1}
    assert len(ok(web.get(API + "/sites", params=search))) == 1
    assert ok(other.get(API + "/sites", params=search)) == []
    obj = ok(web.get(API + "/targets", params={"limit": 1}))[0]["id"]
    broken = {
        "expectedVersion": 1,
        "siteSelection": pin,
        "targets": {"add": [{"targetId": obj}], "remove": [str(uuid4())]},
    }
    assert web.patch(url, json=broken).status_code == 404
    assert (
        ok(web.get(url)) == plan
        and len(ok(web.get(API + "/sites", params=search))) == 1
    )


def test_concurrent_edits(clients):
    web, mobile, _ = clients
    plan = ok(web.post(API + "/plans", json={}), 201)
    url = API + "/plans/" + plan["id"]
    barrier = Barrier(2)

    def update(client):
        barrier.wait(timeout=10)
        return client.patch(
            url,
            json={
                "expectedVersion": 1,
                "gear": {"configuration": {"instrumentType": "nakedEye"}},
            },
        )

    with ThreadPoolExecutor(2) as pool:
        responses = list(pool.map(update, [web, mobile]))
    assert sorted(r.status_code for r in responses) == [200, 409]
    current = ok(web.get(url))
    assert current["inputVersion"] == 2 and len(current["gearSnapshots"]) == 1


@pytest.mark.parametrize(
    "body",
    [
        {"origin": {"lat": 91, "lon": 3}},
        {"targets": [{"targetId": str(uuid4()), "requiredMinutes": 0}]},
        {"timeZone": "Mars/Olympus"},
        {"latestFinishAt": "2026-12-05T00:30:00"},
        {"gear": {"configuration": {"instrumentType": "telescope", "apertureMm": -1}}},
        {"ownerId": str(uuid4())},
    ],
)
def test_invalid_drafts(clients, body):
    assert clients[0].post(API + "/plans", json=body).status_code == 422


def test_merged_window(clients):
    web = clients[0]
    p = ok(
        web.post(API + "/plans", json={"earliestDepartureAt": "2026-12-04T21:00Z"}), 201
    )
    url = API + "/plans/" + p["id"]
    assert (
        web.patch(
            url, json={"expectedVersion": 1, "latestFinishAt": "2026-12-04T20:00Z"}
        ).status_code
        == 422
    )
    assert ok(web.get(url)) == p


def test_auth_and_contract(clients):
    client = clients[0]
    for overrides in [
        {"iss": "other"},
        {"aud": "other"},
        {"exp": 1},
        {"sub": "not-a-uuid"},
        {"role": "anon"},
    ]:
        client.headers["authorization"] = "Bearer " + token(uuid4(), **overrides)
        assert client.get(API + "/me/plans").status_code == 401
    client.headers["authorization"] = "Bearer " + jwt.encode(
        {
            "sub": str(uuid4()),
            "iss": ISSUER,
            "aud": "authenticated",
            "exp": 4000000000,
            "role": "authenticated",
        },
        SECRET + "wrong",
        algorithm="HS256",
    )
    assert client.get(API + "/me/plans").status_code == 401
    del client.headers["authorization"]
    assert client.post(API + "/plans", json={}).status_code == 401
    preflight = client.options(
        API + "/plans",
        headers={
            "Origin": "http://localhost:3000",
            "Access-Control-Request-Method": "PATCH",
        },
    )
    assert preflight.headers["access-control-allow-origin"] == "http://localhost:3000"
    schema = ok(client.get(API + "/openapi.json"))
    post = schema["paths"][API + "/plans"]["post"]
    assert (
        post["requestBody"]["content"]["application/json"]["examples"]["overnight"][
            "value"
        ]["timeZone"]
        == "Africa/Algiers"
    )
    assert "example" in post["responses"]["422"]["content"]["application/json"]


def test_horizon_boundaries(clients, tmp_path):
    from app.import_catalog import sites, sync_source

    site = json.loads((DATA / SITE_FILE).read_text())[0]
    site["horizon_obstructions"] = [{"az_from": 350, "az_to": 12, "min_alt_deg": 15}]
    path = tmp_path / "wrap-fixture.json"
    path.write_text(json.dumps([site]))
    with Session(engine()) as db, db.begin():
        result = sync_source(db, "sites", path.name, sites(path))
        site_id = db.scalar(
            text("SELECT id FROM sites WHERE source=:source"), {"source": path.name}
        )
    assert result["inserted"] == 1
    sector = ok(clients[0].get(API + f"/sites/{site_id}"))["horizonSectors"][0]
    assert sector == {
        "azimuthFromDeg": 350,
        "azimuthToDeg": 12,
        "minimumClearAltitudeDeg": 15,
    }
    site["notes"] = "Updated access description"
    path.write_text(json.dumps([site]))
    with Session(engine()) as db, db.begin():
        assert sync_source(db, "sites", path.name, sites(path))["updated"] == 1
    assert ok(clients[0].get(API + f"/sites/{site_id}"))["notes"] == site["notes"]


def test_delete_draft_protects_owner_versions_and_prevents_recreation(clients):
    web, mobile, other = clients
    client_id = str(uuid4())
    body = {
        "clientId": client_id,
        "gear": {"configuration": {"instrumentType": "nakedEye"}},
    }
    plan = ok(web.post(API + "/plans", json=body), 201)
    path = API + "/plans/" + plan["id"]
    assert other.delete(path, params={"expectedVersion": 1}).status_code == 404
    ok(mobile.patch(path, json={"expectedVersion": 1, "accessNeeds": "Paved access"}))
    assert web.delete(path, params={"expectedVersion": 1}).status_code == 409
    assert web.delete(path, params={"expectedVersion": 2}).status_code == 204
    assert mobile.get(path).status_code == 404
    assert mobile.patch(path, json={"expectedVersion": 2}).status_code == 404
    assert mobile.post(API + "/plans", json=body).status_code == 409
    assert mobile.get(API + "/me/plans").json() == []
