"""Seed a designated, local Supabase demo observer through the public application API.

Run from backend with API_BASE, ACCESS_TOKEN and DEMO_OBSERVER_ID set.
Historical organizer evidence is available for the Chréa night used below.
"""

import os
from datetime import UTC, datetime, timedelta
from urllib.parse import urlsplit
from uuid import UUID, uuid5

import httpx
import jwt


def seed():
    base = os.environ["API_BASE"].rstrip("/")
    if urlsplit(base).hostname not in {"localhost", "127.0.0.1"}:
        raise ValueError("This seed is for a local demo database")
    token = os.environ["ACCESS_TOKEN"]
    owner = UUID(os.environ["DEMO_OBSERVER_ID"])
    if str(owner) != jwt.decode(token, options={"verify_signature": False})["sub"]:
        raise ValueError("The token must belong to the designated demo observer")
    with httpx.Client(
        base_url=base + "/", headers={"Authorization": f"Bearer {token}"}, timeout=150
    ) as client:

        def call(method, path, **kwargs):
            res = client.request(method, path, **kwargs)
            res.raise_for_status()
            return res.json()

        point = {"lat": 36.4251, "lon": 2.8782}
        target = next(
            t
            for t in call("GET", "targets", params={"q": "Andromeda Galaxy"})
            if t["sourceId"] == "M31"
        )
        site = next(
            s
            for s in call("GET", "sites", params={**point, "radiusKm": 0.05})
            if s["sourceId"] == "SITE-0001"
        )
        point = {"lat": site["lat"], "lon": site["lon"]}
        for name in ("completed", "resumable", "draft"):
            plan_id = uuid5(owner, "astrogaze-model-demo-v1/" + name)
            path = f"plans/{plan_id}"
            lookup = client.get(path)
            if lookup.status_code == 404:
                plan = call(
                    "POST",
                    "plans",
                    json={
                        "clientId": str(plan_id),
                        "origin": point,
                        "siteSelection": {"mode": "fixed", "siteId": site["id"]},
                        "timeZone": "Africa/Algiers",
                        "earliestDepartureAt": "2026-12-01T20:45Z",
                        "latestFinishAt": "2026-12-01T22:00Z",
                        "gear": {
                            "configuration": {
                                "instrumentType": "nakedEye",
                                "setupMinutes": 2,
                            }
                        },
                        "targets": [
                            {
                                "targetId": target["id"],
                                "requiredMinutes": 15,
                                "technique": "visual",
                                "priority": 4,
                                "mustSee": True,
                            }
                        ],
                    },
                )
            else:
                lookup.raise_for_status()
                plan = lookup.json()
            if name == "draft":
                continue
            trips = []
            offset = 0
            while True:
                page = call("GET", "me/trips", params={"limit": 100, "offset": offset})
                trips.extend(page)
                if len(page) < 100:
                    break
                offset += len(page)
            trip = next((t for t in trips if t["planId"] == str(plan_id)), None)
            if trip is None:
                run = call("GET", path + "/best-plan") or call(
                    "POST",
                    path + "/best-plan?save=true",
                    json={
                        "expectedVersion": plan["inputVersion"],
                        "weather": "organizer",
                        "setupMinutes": 2,
                    },
                )
                if not run["selected"]:
                    raise RuntimeError("No feasible model schedule for the demo inputs")
                selected_site = run["selected"]["site"]["id"]
                trip = call(
                    "POST",
                    path + "/trips",
                    json={
                        "comparisonId": run["comparisonId"],
                        "optionId": run["optionIds"][selected_site],
                        "expectedVersion": plan["inputVersion"],
                    },
                )
                print(name, run["modelStatus"])
            if name == "completed" and not trip["finishedAt"]:
                for i, kind in enumerate(("arrive", "ready", "complete", "finish")):
                    when = datetime(2026, 12, 1, 21, 0, tzinfo=UTC) + timedelta(
                        minutes=(0, 2, 17, 19)[i]
                    )
                    event = {
                        "clientEventId": str(uuid5(plan_id, kind)),
                        "occurredAt": when.isoformat(),
                        "kind": kind,
                    }
                    if kind == "complete":
                        event["planTargetId"] = plan["targets"][0]["id"]
                    call("POST", f"trips/{trip['id']}/events", json=event)
        dashboard = call("GET", "me/dashboard")
        print(
            "Dashboard verified",
            bool(dashboard["activeTrip"]),
            bool(dashboard["latestSession"]),
            len(dashboard["savedPlans"]),
        )


if __name__ == "__main__":
    seed()
