from concurrent.futures import ThreadPoolExecutor
from uuid import uuid4

import pytest
from conftest import DATA
from test_scheduling import API, create, run

from app.environment.import_data import refresh


@pytest.fixture(scope="module", autouse=True)
def records(database):
    refresh(DATA)


def selected(client):
    p = create(client)
    comp = run(client, p).json()
    opt = comp["options"][0]
    selection = {
        "comparisonId": comp["id"],
        "optionId": opt["id"],
        "expectedVersion": 1,
    }
    url = f"{API}/plans/{p['id']}/trips"
    r = client.post(url, json=selection)
    assert r.status_code == 201, r.text
    return f"{API}/trips/{r.json()['id']}", p, opt, url, selection


def event(client, url, kind, minute, **fields):
    return client.post(
        url + "/events",
        json={
            "kind": kind,
            "clientEventId": str(uuid4()),
            "occurredAt": f"2026-12-01T21:{minute:02d}:00Z",
            **fields,
        },
    )


def propose(client, url, minute, version=1):
    return client.post(
        url + "/revisions",
        json={
            "expectedScheduleVersion": version,
            "fromAt": f"2026-12-01T21:{minute:02d}:00Z",
            "reason": "Observer requested a timing update",
        },
    )


def decision(client, url, revision, action, version=1):
    return client.post(
        f"{url}/revisions/{revision}/decision",
        json={"expectedScheduleVersion": version, "decision": action},
    )


def test_offline_lifecycle_and_history(clients):
    web, mobile, other = clients
    url, p, opt, selection_url, selection = selected(web)
    assert mobile.get(selection_url).json()["id"] == url.rsplit("/", 1)[1]
    assert other.get(selection_url).status_code == 404
    assert (
        web.delete(f"{API}/plans/{p['id']}", params={"expectedVersion": 1}).status_code
        == 409
    )
    for client, code in [(web, 409), (other, 404)]:
        assert client.post(selection_url, json=selection).status_code == code
    assert event(web, url, "ready", 0).status_code == 409
    for minute, kind in enumerate(
        ("depart", "reachParking", "arrive", "ready", "pause", "resume")
    ):
        r = event(mobile, url, kind, minute)
        assert r.status_code == 200, r.text
        assert bool(r.json()["session"]) == (minute >= 3)
    view = web.get(url + "/live", params={"at": "2026-12-01T21:06Z"}).json()
    target = p["targets"][0]["id"]
    assert view["now"]["planTargetId"] == view["pointing"]["planTargetId"] == target
    assert view["usableMinutes"] >= 9 and view["weatherAgeSeconds"] == 360
    assert (
        view["weatherAgeBasis"] == "validAt"
        and view["weather"]["sourceKind"] == "organizerRecord"
    )
    assert (
        event(
            web, url, "complete", 6, planTargetId=target, note="Seen clearly"
        ).status_code
        == 200
    )
    assert event(web, url, "skip", 7, planTargetId=target).status_code == 409
    eid = str(uuid4())
    with ThreadPoolExecutor(max_workers=2) as pool:
        replies = list(
            pool.map(
                lambda c: event(c, url, "finish", 8, clientEventId=eid), [web, mobile]
            )
        )
    assert all(r.status_code == 200 for r in replies)
    assert replies[0].json() == replies[1].json()
    session = replies[0].json()["session"]
    assert session["recordedActiveSeconds"] == 240
    assert event(web, url, "cancel", 8, clientEventId=eid).status_code == 409
    session_url = API + "/me/sessions/" + session["id"]
    summary = mobile.get(session_url).json()
    assert len(summary["events"]) == 8 and summary["trip"]["completed"] == [target]
    assert summary["original"] == summary["accepted"] == opt
    assert summary == web.get(url + "/summary").json()
    for path in [session_url, url + "/summary", url + "/live"]:
        assert other.get(path).status_code == 404
    assert event(other, url, "finish", 8, clientEventId=eid).status_code == 404
    assert (
        other.get(API + "/me/trips").json()
        == other.get(API + "/me/sessions").json()
        == []
    )
    assert web.get(selection_url).json() is None
    t2 = web.post(selection_url, json=selection).json()
    end = event(web, API + "/trips/" + t2["id"], "cancel", 10)
    assert end.status_code == 200 and end.json()["session"] is None
    assert web.get(API + "/me/trips").json()[0]["id"] == t2["id"]
    assert len(web.get(API + "/me/sessions").json()) == 1
    web.patch(API + "/plans/" + p["id"], json={"expectedVersion": 1, "gear": None})
    assert web.post(selection_url, json=selection).status_code == 409


def test_demo_trip_persists_illustrative_live_session_without_feasible_slot(clients):
    web, _, other = clients
    plan = create(web, latestFinishAt="2026-12-01T20:46Z")
    comparison = run(web, plan).json()
    option = comparison["options"][0]
    assert option["observedMinutes"] == 0

    response = web.post(
        API + f"/plans/{plan['id']}/demo-trips",
        json={
            "comparisonId": comparison["id"],
            "optionId": option["id"],
            "expectedVersion": plan["inputVersion"],
        },
    )
    assert response.status_code == 201, response.text
    trip = response.json()
    url = API + f"/trips/{trip['id']}"
    assert trip["phase"] == "observing" and trip["session"]
    assert len(web.get(url + "/summary").json()["events"]) == 3

    live = web.get(url + "/live").json()
    assert live["accepted"]["observedMinutes"] == 15
    assert "demoScheduleNotValidated" in live["warnings"]
    assert live["accepted"]["slots"]
    assert other.get(url + "/summary").status_code == 404


def test_demo_trip_rejects_stale_version_and_reuses_open_trip_guard(clients):
    web = clients[0]
    plan = create(web)
    comparison = run(web, plan).json()
    selection = {
        "comparisonId": comparison["id"],
        "optionId": comparison["options"][0]["id"],
        "expectedVersion": plan["inputVersion"],
    }
    path = API + f"/plans/{plan['id']}/demo-trips"
    stale = {**selection, "expectedVersion": plan["inputVersion"] + 1}
    assert web.post(path, json=stale).status_code == 409
    assert web.post(path, json=selection).status_code == 201
    assert web.post(path, json=selection).status_code == 409


def test_exposure_revisions_and_obstruction(clients):
    web, mobile, other = clients
    url, p, _, _, _ = selected(web)
    target = p["targets"][0]["id"]
    for kind in ["arrive", "ready"]:
        assert event(web, url, kind, 0).status_code == 200
    assert event(web, url, "startExposure", 1, planTargetId=target).status_code == 200
    for kind in ["finish", "pause", "cancel"]:
        assert event(mobile, url, kind, 2).status_code == 409
    assert propose(other, url, 3).status_code == 404
    proposal = propose(mobile, url, 3).json()
    assert proposal["schedule"]["slots"] == [
        {
            "kind": "observe",
            "startsAt": "2026-12-01T21:01:00Z",
            "endsAt": "2026-12-01T21:16:00Z",
            "planTargetId": target,
        }
    ]
    assert decision(other, url, 2, "accept").status_code == 404
    assert decision(web, url, 2, "accept", version=2).status_code == 409
    assert decision(web, url, 2, "accept").json()["status"] == "accepted"
    assert propose(web, url, 17, 2).status_code == 409
    assert (
        event(web, url, "interruptExposure", 4, planTargetId=target).status_code == 200
    )
    pending = propose(web, url, 4, 2).json()
    assert pending["version"] == 3
    obstruction = {
        "azimuthFromDeg": 0,
        "azimuthToDeg": 360,
        "minimumClearAltitudeDeg": 90,
    }
    assert (
        event(web, url, "reportObstruction", 5, sector=obstruction).status_code == 200
    )
    assert decision(mobile, url, 3, "accept", 2).status_code == 409
    blocked = propose(web, url, 5, 2).json()
    assert "noRequestedBlockFits" in blocked["schedule"]["reasons"]
    assert decision(web, url, 4, "decline", 2).json()["status"] == "declined"
    live = mobile.get(url + "/live", params={"at": "2026-12-01T21:06Z"}).json()
    assert live["trip"]["scheduleVersion"] == 2 and live["pending"] is None
    assert (
        live["usableMinutes"] == 0 and live["equipment"]["targetSkyline"] == "blocked"
    )
    assert (
        event(
            web, url, "skip", 7, planTargetId=target, note="Tree in the way"
        ).status_code
        == 200
    )
    assert propose(web, url, 7, 2).json()["schedule"]["slots"] == []
    assert event(web, url, "finish", 8).json()["session"]["endedAt"]
    summary = web.get(url + "/summary").json()
    assert summary["trip"]["skipped"] == [target]
    assert [r["status"] for r in summary["revisions"]] == [
        "accepted",
        "superseded",
        "declined",
        "superseded",
    ]


def test_concurrent_decisions_and_completed_targets(clients):
    web, mobile, _ = clients
    url, p, _, _, _ = selected(web)
    event(web, url, "arrive", 0)
    event(web, url, "ready", 0)
    proposal = propose(web, url, 5).json()
    before = mobile.get(url + "/live", params={"at": "2026-12-01T21:05Z"}).json()
    assert before["trip"]["scheduleVersion"] == 1 and before["pending"] == proposal
    with ThreadPoolExecutor(max_workers=2) as pool:
        decisions = list(
            pool.map(lambda c: decision(c, url, 2, "accept"), [web, mobile])
        )
    assert sorted(r.status_code for r in decisions) == [200, 409]
    target = p["targets"][0]["id"]
    assert event(web, url, "complete", 8, planTargetId=target).status_code == 200
    assert event(web, url, "pause", 7).status_code == 409
    assert propose(mobile, url, 9, 2).json()["schedule"]["slots"] == []
    assert mobile.get(url + "/summary").json()["trip"]["completed"] == [target]


def test_refresh_and_exposure_reservation(clients, monkeypatch):
    from app.environment.providers import Conditions, Measurements

    web = clients[0]
    target = web.get(API + "/targets", params={"q": "Andromeda Galaxy"}).json()[0]["id"]
    requested = {
        "targetId": target,
        "requiredMinutes": 10,
        "technique": "visual",
        "priority": 2,
        "mustSee": True,
    }
    plan = create(web, targets=[requested, requested])
    cloudy = False

    def forecast(lat, lon, hours):
        return [
            Conditions(
                status="available",
                sourceKind="liveForecast",
                source="test forecast",
                validAt=h,
                fetchedAt=h,
                measurements=Measurements(cloudCoverPct=90 if cloudy else 5),
            )
            for h in hours
        ]

    monkeypatch.setattr("app.scheduling.service.forecast_hours", forecast)
    monkeypatch.setattr("app.trips.field.forecast_hours", forecast)
    comparison = run(web, plan, weather="live").json()
    opt = comparison["options"][0]
    trip = web.post(
        API + "/plans/" + plan["id"] + "/trips",
        json={
            "expectedVersion": 1,
            "comparisonId": comparison["id"],
            "optionId": opt["id"],
        },
    ).json()
    url = API + "/trips/" + trip["id"]
    event(web, url, "arrive", 0)
    event(web, url, "ready", 0)
    first = next(s["planTargetId"] for s in opt["slots"] if s["kind"] == "observe")
    assert event(web, url, "startExposure", 2, planTargetId=first).status_code == 200
    proposal = propose(web, url, 3).json()
    protected, slew, second = proposal["schedule"]["slots"]
    assert protected["endsAt"] <= slew["startsAt"] < second["startsAt"]
    assert protected["planTargetId"] == first != second["planTargetId"]
    cloudy = True
    deck = web.get(url + "/live", params={"at": "2026-12-01T21:04Z"}).json()
    assert deck["weather"]["measurements"]["cloudCoverPct"] == 90
    assert deck["weatherAgeBasis"] == "fetchedAt" and deck["usableMinutes"] == 0
    assert "currentSlotUnusable" in deck["warnings"] and deck["now"] == protected
    assert deck["trip"]["scheduleVersion"] == 1
