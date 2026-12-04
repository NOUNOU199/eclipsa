from datetime import UTC, datetime, timedelta
from uuid import UUID, uuid4

import pytest
from conftest import DATA, token
from sqlalchemy.orm import Session
from test_trips import event, propose, selected

from app.db import engine
from app.environment.import_data import refresh
from app.notifications import schedule_departure

URL = "/api/v1/me/notifications"


@pytest.fixture(scope="module", autouse=True)
def records(database):
    refresh(DATA)


def test_inbox_privacy_read_state_and_finish_replay(clients):
    web, mobile, other = clients
    url, _, _, _, _ = selected(web)
    assert web.get(URL).json() == {"unreadCount": 0, "items": []}
    for minute, kind in enumerate(("arrive", "ready")):
        assert event(web, url, kind, minute).status_code == 200
    assert propose(web, url, 3).status_code == 201
    inbox = mobile.get(URL)
    assert inbox.headers["cache-control"] == "private, no-store"
    (revision,) = inbox.json()["items"]
    assert revision["kind"] == "scheduleRevisionReady"
    assert revision["revisionVersion"] == 2
    assert other.put(f"{URL}/{revision['id']}/read").status_code == 404
    assert other.get(URL).json() == {"unreadCount": 0, "items": []}
    read = web.put(f"{URL}/{revision['id']}/read").json()
    assert read["readAt"]
    assert web.put(f"{URL}/{revision['id']}/read").json() == read
    assert mobile.get(URL, params={"unreadOnly": True}).json()["items"] == []
    key = str(uuid4())
    for client in (web, mobile):
        assert event(client, url, "finish", 4, clientEventId=key).status_code == 200
    assert web.get(URL, params={"offset": 10}).json() == {"unreadCount": 1, "items": []}
    (finished,) = web.get(URL).json()["items"]
    assert finished["kind"] == "sessionCompleted"
    assert finished["sessionId"]
    assert mobile.post(URL + "/read-all").json() == {"markedRead": 1}
    assert web.post(URL + "/read-all").json() == {"markedRead": 0}


def test_departure_visible_only_when_due_and_withdrawn_on_arrival(clients):
    web, _, _ = clients
    owner = uuid4()
    web.headers["Authorization"] = "Bearer " + token(owner)
    now = datetime.now(UTC)
    for minutes in (60, 15):
        url, _, _, _, _ = selected(web)
        with Session(engine()) as db, db.begin():
            schedule_departure(
                db,
                owner,
                UUID(url.rsplit("/", 1)[1]),
                now + timedelta(minutes=minutes),
                now,
            )
    (reminder,) = web.get(URL).json()["items"]
    assert reminder["kind"] == "departureReminder"
    assert event(web, url, "arrive", 0).status_code == 200
    assert web.get(URL).json() == {"unreadCount": 0, "items": []}
