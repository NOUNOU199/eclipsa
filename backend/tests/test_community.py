from concurrent.futures import ThreadPoolExecutor
from uuid import UUID, uuid4

import pytest
from conftest import DATA
from fastapi.testclient import TestClient
from sqlalchemy import text
from sqlalchemy.orm import Session
from test_scheduling import API, create, run
from test_trips import event, selected

from app.db import engine
from app.environment.import_data import refresh

PROFILE = API + "/me/profile"
DASH = API + "/me/dashboard"
FEED = API + "/feed"


@pytest.fixture(scope="module", autouse=True)
def organizer(database):
    refresh(DATA)


def setup_profile(client):
    handle = "observer_" + uuid4().hex[:12]
    r = client.patch(
        PROFILE,
        json={
            "handle": handle.upper(),
            "displayName": "Night observer",
            "discoverable": True,
        },
    )
    assert r.status_code == 200 and r.json()["handle"] == handle
    return handle


def done(client, minute=5):
    url, _, _, _, _ = selected(client)
    event(client, url, "arrive", 0)
    event(client, url, "ready", 1)
    trip = event(client, url, "finish", minute).json()
    return API + "/me/sessions/" + trip["session"]["id"], trip


def publish(client, url):
    preview = client.get(url + "/share-preview")
    assert preview.status_code == 200, preview.text
    body = {"confirmed": True, "previewId": preview.json()["previewId"]}
    result = client.put(url + "/publication", json=body)
    assert result.status_code == 200, result.text
    return result.json(), body


def test_profile_defaults_search_and_browser_contract(clients):
    web, mobile, reader = clients
    assert web.get(PROFILE).json()["discoverable"] is False
    assert mobile.patch(PROFILE, json={"discoverable": True}).status_code == 422
    handle = setup_profile(web)
    url = API + "/observers/" + handle
    assert reader.get(API + "/observers", params={"q": handle.upper()}).json() == [
        {
            "handle": handle,
            "displayName": "Night observer",
            "bio": None,
            "avatarUrl": None,
        }
    ]
    assert reader.patch(PROFILE, json={"handle": handle}).status_code == 409
    assert web.put(API + "/me/following/" + handle).status_code == 422
    assert reader.get(url).json()["following"] is False
    from app.main import app

    with TestClient(app) as guest:
        assert guest.get(url).status_code == guest.get(FEED).status_code == 401
        preflight = guest.options(
            API + "/me/following/" + handle,
            headers={
                "Origin": "http://localhost:3000",
                "Access-Control-Request-Method": "DELETE",
            },
        )
        assert preflight.status_code == 200
    assert mobile.patch(PROFILE, json={"discoverable": False}).status_code == 200
    assert reader.get(url).status_code == 404
    assert reader.get(API + "/observers", params={"q": handle}).json() == []
    assert web.get(PROFILE).json()["handle"] == handle


def test_shared_card_and_revocation(clients):
    web, mobile, reader = clients
    handle = setup_profile(web)
    t = web.get(API + "/targets", params={"q": "Andromeda Galaxy"}).json()[0]
    other = web.get(API + "/targets", params={"q": "Orion Nebula"}).json()[0]
    req = {
        "technique": "visual",
        "priority": 2,
        "mustSee": False,
        "requiredMinutes": 10,
    }
    p = create(web, targets=[{**req, "targetId": item["id"]} for item in (t, other)])
    run_data = run(web, p).json()
    trip = web.post(
        API + "/plans/" + p["id"] + "/trips",
        json={
            "comparisonId": run_data["id"],
            "optionId": run_data["options"][0]["id"],
            "expectedVersion": 1,
        },
    ).json()
    url = API + "/trips/" + trip["id"]
    event(web, url, "arrive", 0)
    sess = event(web, url, "ready", 1).json()["session"]["id"]
    session = API + "/me/sessions/" + sess
    assert web.get(session + "/share-preview").status_code == 409
    for target in p["targets"]:
        kind = "complete" if target["targetId"] == t["id"] else "skip"
        event(
            web,
            url,
            kind,
            2,
            planTargetId=target["id"],
            note="private parking directions",
        )
    event(web, url, "pause", 3)
    event(web, url, "resume", 4)
    event(web, url, "finish", 6)
    initial = web.get(session + "/share-preview").json()
    assert initial["card"]["gear"] is None and initial["card"]["caption"] is None
    options = {
        "title": "Winter sky",
        "caption": "Clear after dusk",
        "includeGear": True,
        "broadRegion": "Blida",
    }
    preview = mobile.post(session + "/share-preview", json=options).json()
    assert web.get(session + "/share-preview").json() == preview
    pub = session + "/publication"
    assert (
        web.put(
            pub, json={"previewId": initial["previewId"], "confirmed": True}
        ).status_code
        == 409
    )
    body = {"previewId": preview["previewId"], "confirmed": True}
    assert (
        reader.get(session + "/share-preview").status_code
        == reader.put(pub, json=body).status_code
        == reader.delete(pub).status_code
        == 404
    )
    assert web.put(pub, json={**body, "confirmed": False}).status_code == 422
    with ThreadPoolExecutor(max_workers=2) as pool:
        replies = list(pool.map(lambda c: c.put(pub, json=body), [web, mobile]))
    assert replies[0].status_code == replies[1].status_code == 200
    activity = replies[0].json()
    assert replies[1].json() == activity
    assert mobile.get(pub).json() == activity
    assert reader.get(pub).status_code == 404
    card = activity["card"]
    assert card == {
        **preview["card"],
        "activeSeconds": 240,
        "gear": "telescope",
        "broadRegion": "Blida",
        "observedTargets": [
            {
                "targetId": t["id"],
                "name": t["commonName"] or t["name"],
                "sourceId": t["sourceId"],
            }
        ],
    }
    assert set(card) == {
        "activeSeconds",
        "gear",
        "broadRegion",
        "observedTargets",
        "title",
        "observingDate",
        "caption",
    }
    assert set(activity) == {"id", "publishedAt", "author", "card"}
    direct = API + "/activities/" + activity["id"]
    author = API + "/observers/" + handle
    following = API + "/me/following/" + handle
    assert reader.get(direct).headers["cache-control"] == "private, no-store"
    assert reader.get(direct).json() == activity
    assert reader.get(author + "/activities").json()["items"] == [activity]
    assert reader.get(FEED).json()["items"] == []
    assert reader.put(following).status_code == reader.put(following).status_code == 204
    assert reader.get(author).json()["following"] and reader.get(DASH).json()[
        "followedActivity"
    ]["items"] == [activity]
    assert (
        reader.delete(following).status_code
        == reader.delete(following).status_code
        == 204
    )
    assert (
        reader.get(FEED).json()["items"] == [] and reader.get(direct).status_code == 200
    )
    reader.put(following)
    draft = mobile.post(
        session + "/share-preview", json={"title": "Another title"}
    ).json()
    assert reader.get(direct).json() == activity
    assert web.delete(pub).status_code == mobile.delete(pub).status_code == 204
    assert (
        reader.get(direct).status_code == 404
        and reader.get(author + "/activities").json()["items"] == []
    )
    assert (
        web.put(pub, json={**body, "previewId": draft["previewId"]}).status_code == 409
    )
    new, body = publish(web, session)
    web.patch(PROFILE, json={"discoverable": False})
    assert (
        reader.get(FEED).json()["items"] == []
        and reader.get(author + "/activities").status_code == 404
    )
    assert reader.get(API + "/activities/" + new["id"]).status_code == 404
    web.patch(PROFILE, json={"discoverable": True})
    assert mobile.put(pub, json=body).status_code == 409
    assert reader.get(author + "/activities").json()["items"] == []
    assert len(web.get(session).json()["trip"]["skipped"]) == 1


def test_dashboard_and_pagination(clients):
    web, _, reader = clients
    assert web.get(DASH).json() == {
        "activePlan": None,
        "activeTrip": None,
        "savedPlans": [],
        "latestTrip": None,
        "latestSession": None,
        "followedActivity": {"items": [], "nextCursor": None},
    }
    handle = setup_profile(web)
    reader.put(API + "/me/following/" + handle)
    activities = []
    for minute in (5, 6):
        session, finished = done(web, minute)
        entry, _ = publish(web, session)
        assert entry["card"]["observedTargets"] == []
        activities.append(UUID(entry["id"]))
    with Session(engine()) as db, db.begin():
        db.execute(
            text(
                "UPDATE publications SET published_at='2026-12-01T23:03Z' WHERE id=ANY(:ids)"
            ),
            {"ids": activities},
        )
    a = reader.get(FEED, params={"limit": 1}).json()
    b = reader.get(FEED, params={"limit": 1, "cursor": a["nextCursor"]}).json()
    assert [UUID(x["items"][0]["id"]) for x in (a, b)] == sorted(
        activities, reverse=True
    )
    assert (
        b["nextCursor"] is None
        and reader.get(FEED, params={"cursor": "bad"}).status_code == 422
    )
    url, p, _, _, _ = selected(web)
    dashboard = web.get(DASH).json()
    assert (
        dashboard["activePlan"]["id"] == p["id"]
        and dashboard["activeTrip"]["planId"] == p["id"]
    )
    assert dashboard["latestSession"] == dashboard["latestTrip"] == finished
    before_observing = event(web, url, "cancel", 7).json()
    dashboard = web.get(DASH).json()
    assert (
        dashboard["latestTrip"] == before_observing
        and dashboard["latestSession"] == finished
    )
    assert dashboard["activePlan"] is None and len(dashboard["savedPlans"]) == 3
    assert reader.get(DASH).json()["latestTrip"] is None


def test_publish_racing_profile_hide_and_local_observing_date(clients):
    web, mobile, reader = clients
    handle = setup_profile(web)
    url, _, _, _, _ = selected(web)
    # Algeria is already on the following calendar day at this UTC instant.
    for kind, time in (("arrive", "23:05"), ("ready", "23:10"), ("finish", "23:20")):
        result = web.post(
            url + "/events",
            json={
                "kind": kind,
                "clientEventId": str(uuid4()),
                "occurredAt": f"2026-12-01T{time}Z",
            },
        )
        assert result.status_code == 200
    session = API + "/me/sessions/" + result.json()["session"]["id"]
    preview = web.get(session + "/share-preview").json()
    assert preview["card"]["observingDate"] == "2026-12-02"
    assert preview["card"]["activeSeconds"] == 600
    body = {"previewId": preview["previewId"], "confirmed": True}
    with ThreadPoolExecutor(max_workers=2) as pool:
        sharing = pool.submit(web.put, session + "/publication", json=body)
        hiding = pool.submit(mobile.patch, PROFILE, json={"discoverable": False})
        sent, hidden = sharing.result(), hiding.result()
    assert hidden.status_code == 200 and sent.status_code in (200, 409)
    if sent.status_code == 200:
        assert reader.get(API + "/activities/" + sent.json()["id"]).status_code == 404
    assert web.get(session + "/publication").json() is None
    web.patch(PROFILE, json={"discoverable": True})
    assert (
        reader.get(API + "/observers/" + handle + "/activities").json()["items"] == []
    )
    assert web.put(session + "/publication", json=body).status_code == 409
