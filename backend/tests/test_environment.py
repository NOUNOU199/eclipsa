from datetime import UTC, datetime

import pytest
from conftest import DATA

from app.core.contracts import Coordinates
from app.environment import providers
from app.environment.astronomy import sky_at
from app.environment.import_data import refresh
from app.environment.limits import assess
from app.environment.providers import Measurements
from app.equipment import Gear
from app.sites import HorizonSector

API = "/api/v1"
CHREA = {"lat": 36.4251, "lon": 2.8782}


@pytest.fixture(scope="module")
def imported(database):
    return refresh(DATA)


def test_personal_profile_and_immutable_history(clients):
    web, mobile, other = clients
    root = API + "/me/equipment"
    preset = web.get(API + "/equipment/presets").json()[0]
    response = web.post(root, json={"presetId": preset["id"], "name": "Portable"})
    assert response.status_code == 201, response.text
    profile = response.json()
    url = root + "/" + profile["id"]
    selection = {"gear": {"profileId": profile["id"]}}
    assert other.get(url).status_code == 404 and other.get(root).json() == []
    assert other.post(API + "/plans", json=selection).status_code == 404
    plan = mobile.post(API + "/plans", json=selection).json()
    old = plan["gearSnapshots"][0]
    assert (
        old["profileId"] == profile["id"]
        and old["configuration"] == profile["configuration"]
    )
    edit = {
        "name": "Updated",
        "expectedVersion": 1,
        "configuration": {"instrumentType": "telescope", "apertureMm": 100},
    }
    assert other.put(url, json=edit).status_code == 404
    assert web.put(url, json=edit).status_code == 200
    assert mobile.put(url, json=edit).status_code == 409
    updated = mobile.patch(
        API + "/plans/" + plan["id"], json={"expectedVersion": 1, **selection}
    ).json()
    assert updated["gearSnapshots"][0] == old
    assert updated["gearSnapshots"][1]["configuration"]["apertureMm"] == 100


def test_private_quiz_does_not_change_baseline(clients, imported):
    web, mobile, other = clients
    baseline = web.get(API + "/darkness", params=CHREA).json()
    assert baseline["estimatedBortle"] == 5 and baseline["referenceDate"] is None
    assert (
        web.get(API + "/darkness", params={"lat": 0, "lon": 0}).json()["status"]
        == "unknown"
    )
    quiz = web.get(API + "/darkness/quiz").json()
    assert imported["samples"] == 6000 and len(quiz["questions"]) == 3
    body = {
        **CHREA,
        "version": quiz["version"],
        "observedAt": "2026-12-01T20:00Z",
        "answers": {"Q1": 0, "Q2": 1, "Q3": 2},
    }
    assert (
        web.post(
            API + "/darkness/reports", json={**body, "answers": {"Q1": 0}}
        ).status_code
        == 422
    )
    assert (
        web.post(
            API + "/darkness/reports",
            json={**body, "answers": {**body["answers"], "Q1": 10}},
        ).status_code
        == 422
    )
    r = web.post(API + "/darkness/reports", json=body)
    assert r.status_code == 201 and (r.json()["low"], r.json()["high"]) == (1, 7)
    assert mobile.get(API + "/me/darkness-reports").json() == [r.json()]
    assert other.get(API + "/me/darkness-reports").json() == []
    assert web.get(API + "/darkness", params=CHREA).json() == baseline


def test_site_evidence(clients, imported):
    web = clients[0]
    site = web.get(API + "/sites", params={**CHREA, "radiusKm": 0.1}).json()[0]
    url = API + "/sites/" + site["id"] + "/evidence"
    target = web.get(API + "/targets", params={"q": "Andromeda Galaxy"}).json()[0]
    body = {
        "at": "2026-12-01T21:15+01:00",
        "targetId": target["id"],
        "gear": {"instrumentType": "telescope", "windThresholdKmh": 28},
    }
    r = web.post(url, json=body)
    assert r.status_code == 200, r.text
    data = r.json()
    assert (
        data["conditions"]["validAt"] == "2026-12-01T20:00:00Z" and data["provisional"]
    )
    assert data["conditions"]["measurements"]["windSpeedKmh"] == 34.9
    assert (
        data["equipment"]["wind"] == "exceedsLimit"
        and data["equipment"]["condensationWatch"]
    )
    assert (
        data["catalogueEpochAssumption"] == "J2000"
        and data["sky"]["targetAltitudeDeg"] > 0
    )
    assert data["sky"]["twilight"] == "night" and data["sky"]["nextAstronomicalDawn"]
    assert (
        web.post(url, json={**body, "at": "2026-12-02T12:00Z"}).json()["conditions"][
            "status"
        ]
        == "ambiguous"
    )
    future = web.post(
        url, json={"at": "2060-01-01T01:00Z", "body": "Moon", "weather": "live"}
    ).json()
    assert (
        future["conditions"]["reason"] == "outsideForecastWindow"
        and future["provisional"]
    )
    assert future["sky"]["moonSeparationDeg"] == pytest.approx(0, abs=1e-4)


def test_route_access(clients):
    web, _, other = clients
    pin = web.post(
        API + "/plans",
        json={
            "siteSelection": {
                "mode": "privatePin",
                **CHREA,
                "accessPoints": [{**CHREA, "kind": "parking"}],
            }
        },
    ).json()["siteSelection"]["siteId"]
    url = API + "/sites/" + pin
    assert (
        other.post(url + "/evidence", json={"at": "2026-12-01T20:00Z"}).status_code
        == 404
    )
    assert other.post(url + "/route", json={"origin": CHREA}).status_code == 404
    assert (
        web.post(url + "/route", json={"origin": CHREA}).json()["reason"]
        == "unknownAccessPoint"
    )
    assert (
        web.post(url + "/route", json={"origin": CHREA, "accessPointIndex": 0}).json()[
            "durationSeconds"
        ]
        == 0
    )
    assert (
        web.post(
            url + "/route", json={"origin": CHREA, "accessPointIndex": 1}
        ).status_code
        == 422
    )


def test_polar_twilight_and_wrapped_skyline():
    sky = sky_at(85, 0, 0, datetime(2026, 6, 21, 12, tzinfo=UTC), body="Mars")
    assert sky.twilight == "day" and sky.nextAstronomicalDusk is None
    sector = HorizonSector(
        azimuthFromDeg=350, azimuthToDeg=15, minimumClearAltitudeDeg=20
    )
    gear = Gear(instrumentType="binoculars", windThresholdKmh=35)
    limits = assess(
        gear, Measurements(windSpeedKmh=20, gustSpeedKmh=40), [sector], 10, 0
    )
    assert (
        limits.wind == "exceedsLimit"
        and limits.targetSkyline == "blocked"
        and limits.flipRequired is False
    )
    assert (
        assess(gear, Measurements(windSpeedKmh=20), [sector], 30, 180).wind
        == "incomplete"
    )
    assert assess(gear, None, [sector], 30, 180).targetSkyline == "unknown"


def test_provider_contracts(monkeypatch):
    import httpx

    at = datetime.now(UTC).replace(minute=0, second=0, microsecond=0)

    def get(url, params, timeout):
        if "forecast" in url:
            assert params["timezone"] == "GMT" and params["wind_speed_unit"] == "kmh"
            return httpx.Response(
                200,
                request=httpx.Request("GET", url),
                json={
                    "hourly": {
                        "time": [int(at.timestamp())],
                        **{v: [4] for v in providers.VARIABLES.values()},
                    }
                },
            )
        assert url.endswith("/3.0,36.0;4.0,35.0") and params["radiuses"] == "100;100"
        return httpx.Response(
            200,
            request=httpx.Request("GET", url),
            json={"code": "Ok", "routes": [{"duration": 42, "distance": 350}]},
        )

    monkeypatch.setattr(providers.httpx, "get", get)
    weather = providers.forecast(36, 3, at)
    assert (
        weather.status == "available"
        and weather.measurements.gustSpeedKmh == 4
        and weather.fetchedAt
    )
    args = (
        Coordinates(lat=36, lon=3),
        Coordinates(lat=35, lon=4),
        "https://route.test",
    )
    assert providers.drive(*args).durationSeconds == 42

    def failed(*args, **kwargs):
        raise httpx.ReadTimeout("timeout")

    monkeypatch.setattr(providers.httpx, "get", failed)
    assert (
        providers.forecast(36, 3, at).status == "unavailable"
        and providers.drive(*args).durationSeconds is None
    )


def test_dated_atlas_pixel_and_coverage(clients, tmp_path, monkeypatch):
    import json

    import numpy as np
    import rasterio
    from rasterio.transform import Affine

    from app.core.settings import settings

    path = tmp_path / "calibrated.tif"
    with rasterio.open(
        path,
        "w",
        driver="GTiff",
        width=2,
        height=1,
        count=1,
        crs="EPSG:4326",
        transform=Affine(1, 0, -60, 0, -1, 10),
        dtype="float32",
        nodata=-9999,
    ) as dataset:
        dataset.write(np.array([[21.25, -9999]], dtype="float32"), 1)
    with monkeypatch.context() as env:
        env.setenv(
            "DARKNESS_MAP",
            json.dumps(
                {
                    "path": str(path),
                    "source": "test atlas",
                    "reference_date": "2020-01-01",
                }
            ),
        )
        settings.cache_clear()
        try:
            lookup = lambda lon: (
                clients[0]
                .get(API + "/darkness", params={"lat": 9.5, "lon": lon})
                .json()
            )
            baseline = lookup(-59.5)
            assert (
                baseline["brightnessMagPerArcsec2"] == 21.25
                and baseline["estimatedBortle"] is None
            )
            assert (
                baseline["viewingDirection"] == "zenith"
                and baseline["referenceDate"] == "2020-01-01"
            )
            assert (
                lookup(-58.5)["reason"] == "outsideMapCoverage"
                and lookup(0)["status"] == "unknown"
            )
        finally:
            settings.cache_clear()
