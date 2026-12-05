"""Software fixtures verify contracts. They never enter model fitting."""
import tempfile
import unittest
from pathlib import Path

import pandas as pd

from src.predict import REQUIRED, feature_frame, load_observations, predict, rule_predict, split_sessions


def fixture():
    record = dict.fromkeys(REQUIRED, "fixture")
    record.update(
        lat=36., lon=3., temp_c=10., dew_point_c=8., humidity_pct=90.,
        wind_speed_kmh=None, cloud_cover_pct=None, optical_surface_temperature_c=None,
        prediction_time_utc="2026-01-01T00:00:00Z", window_end_utc="2026-01-01T00:30:00Z",
        reported_at_utc="2026-01-01T00:31:00Z", weather_valid_at_utc="2026-01-01T00:00:00Z",
        weather_issued_at_utc="2025-12-31T23:00:00Z", weather_available_at_utc="2025-12-31T23:01:00Z",
        equipment_effective_at_utc="2025-12-31T23:00:00Z",
        equipment_available_at_utc="2025-12-31T23:00:00Z",
        weather_kind="OBSERVATION", outcome="NO", event_at_utc=None,
        dew_heater_enabled=False, dew_shield_enabled=True, optics_dry_at_start=True,
        full_window_observed=True, approved_for_training=True,
        verification_status="VERIFIED", evidence="DIRECT_OPTICS_INSPECTION",
    )
    return record


class Model2Tests(unittest.TestCase):
    def load(self, record):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "fixture.csv"
            pd.DataFrame([record]).to_csv(path, index=False)
            return load_observations(path)

    def test_negative_and_unknown(self):
        rows, _ = self.load(fixture())
        self.assertEqual(rows["dew_within_next_30m"].tolist(), [0])
        for change in [{"outcome": "UNKNOWN"}, {"full_window_observed": False},
                       {"verification_status": "PENDING"}, {"approved_for_training": False}]:
            self.assertTrue(self.load({**fixture(), **change})[0].empty)

    def test_event_window(self):
        record = {**fixture(), "outcome": "YES", "event_at_utc": "2026-01-01T00:15:00Z"}
        self.assertEqual(self.load(record)[0]["dew_within_next_30m"].tolist(), [1])
        record["event_at_utc"] = "2026-01-01T01:00:00Z"
        self.assertTrue(self.load(record)[0].empty)

    def test_asof_and_numeric_checks(self):
        for change in [{"weather_available_at_utc": "2026-01-01T01:00:00Z"},
                       {"weather_kind": "UNKNOWN"}, {"humidity_pct": float("inf")},
                       {"prediction_time_utc": "2026-01-01"}, {"dew_point_c": 11}]:
            with self.assertRaises(ValueError):
                feature_frame([{**fixture(), **change}])
        matrix = feature_frame([fixture()])
        self.assertEqual(matrix["dew_point_depression_c"].iloc[0], 2)
        self.assertTrue(matrix["wind_speed_kmh"].isna().all())
        self.assertEqual(rule_predict(matrix).tolist(), [1])

    def test_grouped_chronology(self):
        records = []
        for trip in range(10):
            for label in [0, 1]:
                start = pd.Timestamp("2026-01-01", tz="UTC") + pd.Timedelta(days=trip, hours=label)
                records.append({"trip_id": str(trip), "session_id": str(trip),
                                "prediction_time_utc": start.isoformat(),
                                "window_end_utc": (start + pd.Timedelta(minutes=30)).isoformat(),
                                "dew_within_next_30m": label})
        parts = split_sessions(pd.DataFrame(records))
        for older, newer in [("train", "validation"), ("validation", "test")]:
            self.assertFalse(set(parts[older].trip_id) & set(parts[newer].trip_id))
            self.assertLess(parts[older]._end.max(), parts[newer]._time.min())

    def test_model_unavailable_and_empty_collection(self):
        with tempfile.TemporaryDirectory() as directory:
            self.assertIsNone(predict([], directory)["probability"])
            path = Path(directory) / "observations.csv"
            pd.DataFrame(columns=REQUIRED).to_csv(path, index=False)
            rows, audit = load_observations(path)
            self.assertTrue(rows.empty and audit.empty)


class ConditionsTests(unittest.TestCase):
    def setUp(self):
        from src.conditions import assess_hour
        self.assess = assess_hour
        self.weather = {
            "timestamp_utc": "2026-12-04T20:00:00Z", "weather_source": "test fixture",
            "temp_c": 12, "dew_point_c": 3, "humidity_pct": 55,
            "wind_speed_kmh": 6, "cloud_cover_pct": 10, "precipitation_mm_1h": 0,
        }

    def test_favorable(self):
        result = self.assess(self.weather)
        self.assertEqual(result["method"], "RULE_BASED")
        self.assertEqual(result["overall_suitability"], "FAVORABLE")
        self.assertEqual(result["data_quality"]["status"], "COMPLETE")
        self.assertTrue(all(r["risk"] == "LOW" for r in result["risks"].values()))

    def test_unfavorable_each_factor(self):
        for field, value, factor in [
            ("cloud_cover_pct", 90, "cloud_cover"), ("precipitation_mm_1h", 1, "precipitation"),
            ("humidity_pct", 98, "humidity"), ("wind_speed_kmh", 40, "wind"),
            ("temp_c", 45, "temperature"), ("dew_point_c", 11, "dew"),
        ]:
            with self.subTest(field=field):
                result = self.assess({**self.weather, field: value})
                self.assertEqual(result["risks"][factor]["risk"], "HIGH")
                self.assertEqual(result["overall_suitability"], "UNFAVORABLE")

    def test_missing_and_adverse_information(self):
        for field in self.weather.keys() - {"weather_source"}:
            with self.subTest(field=field):
                record = dict(self.weather)
                del record[field]
                result = self.assess(record)
                self.assertEqual(result["overall_suitability"], "UNKNOWN")
                self.assertIn(field, result["data_quality"]["missing_fields"])
        result = self.assess({**self.weather, "humidity_pct": None, "wind_speed_kmh": 50})
        self.assertEqual(result["overall_suitability"], "UNKNOWN")
        self.assertEqual(result["risks"]["wind"]["risk"], "HIGH")

    def test_invalid_values_and_inconsistent_pair(self):
        for field, value in [("humidity_pct", 101), ("wind_speed_kmh", -1),
                             ("temp_c", True), ("cloud_cover_pct", float("nan")),
                             ("precipitation_mm_1h", float("inf")),
                             ("timestamp_utc", "2026-12-04 20:00")]:
            result = self.assess({**self.weather, field: value})
            self.assertEqual(result["overall_suitability"], "UNKNOWN")
            self.assertIn(field, result["data_quality"]["invalid_fields"])
        result = self.assess({**self.weather, "dew_point_c": 13})
        self.assertEqual(result["risks"]["dew"]["risk"], "UNKNOWN")

    def test_boundaries_and_overrides(self):
        from src.conditions import thresholds_from
        self.assertEqual(self.assess({**self.weather, "cloud_cover_pct": 25})["risks"]["cloud_cover"]["risk"], "LOW")
        self.assertEqual(self.assess({**self.weather, "cloud_cover_pct": 70})["risks"]["cloud_cover"]["risk"], "HIGH")
        self.assertEqual(self.assess({**self.weather, "cloud_cover_pct": 50})["overall_suitability"], "MARGINAL")
        self.assertEqual(self.assess(self.weather, {"wind_speed_kmh": [1, 5]})["overall_suitability"], "UNFAVORABLE")
        self.assertEqual(thresholds_from()["wind_speed_kmh"], [15, 30])
        for config in [{"bogus": [1, 2]}, {"humidity_pct": [95, 85]},
                       {"humidity_pct": [0, 101]}, {"wind_speed_kmh": [1, True]}]:
            with self.assertRaises(ValueError):
                self.assess(self.weather, config)


if __name__ == "__main__":
    unittest.main()
