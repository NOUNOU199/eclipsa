"""Regression checks against the shipped AstroGaze data and artifacts."""

import importlib
import math
import unittest

import pandas as pd

from src.dew import estimate_dew_risk
from src.model import GROUP_RADIUS_KM, grouped_split, nearest_distance, scores
from src.predict import (
    BaselineSkyBrightnessPredictor, InvalidModelOutput, predict_darkness, read_csv_requests,
    to_darkness_estimate, validate_brightness,
)
from src.sqm import CLEAN_CSV, COORDS, RAW_CSV, TARGET, UNIT, csv_fingerprint
from src.train import (
    INPUTS, REAL_INPUTS, SPLIT_MANIFEST, TARGET_RANGE, load_cleaned, load_partitions, load_trained,
)


class DataTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.data = load_cleaned()
        cls.train, cls.test = load_partitions(cls.data)

    def test_original_data_fingerprints(self):
        self.assertEqual(csv_fingerprint(RAW_CSV), "2d98fd02de793372959e2c6936ff11b02b99bf3cc73843a69a6c4f8480a4e851")
        self.assertEqual(csv_fingerprint(CLEAN_CSV), "c01f89251361e14c4095e4e898f4869dde979d0085ddff0f898ce4acd0934c8d")
        self.assertEqual(len(self.data), 1421)

    def test_cleaned_measurements_are_valid(self):
        self.assertTrue(self.data["measurement_id"].is_unique)
        self.assertTrue(self.data["latitude"].between(-90, 90).all())
        self.assertTrue(self.data["longitude"].between(-180, 180).all())
        self.assertTrue(self.data[TARGET].between(7, 23).all())
        self.assertTrue(self.data["sun_altitude_deg"].le(-18).all())
        self.assertTrue(self.data["moon_altitude_deg"].le(-1).all())
        self.assertTrue(self.data["reported_cloud_cover"].eq("clear").all())

    def test_manifest_preserves_previous_group_split(self):
        train, test = self.train, self.test
        self.assertEqual((len(train), len(test), test["spatial_group"].nunique()), (1137, 284, 58))
        self.assertTrue(set(train["spatial_group"]).isdisjoint(test["spatial_group"]))
        self.assertGreater(nearest_distance(train[COORDS], test[COORDS]).min(), GROUP_RADIUS_KM)
        _, expected = grouped_split(self.data, 0.2)
        self.assertEqual(set(test["measurement_id"]), set(expected["measurement_id"]))


class PredictionTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.predictor = BaselineSkyBrightnessPredictor()
        cls.requests = list(read_csv_requests(REAL_INPUTS))

    def test_source_modules_import(self):
        for name in ("sqm", "prepare", "model", "train", "evaluate", "predict", "dew", "dew_training", "viirs"):
            with self.subTest(module=name):
                importlib.import_module(f"src.{name}")

    def test_model_loading_and_manifest_binding(self):
        model, metadata = load_trained()
        self.assertEqual(model.feature_names_, INPUTS)
        self.assertEqual(metadata["dataset_sha256"], csv_fingerprint(CLEAN_CSV))
        self.assertEqual(metadata["split_sha256"], csv_fingerprint(SPLIT_MANIFEST))
        self.assertEqual(metadata["status"], "EXPERIMENTAL")
        self.assertEqual(metadata["method"], "CATBOOST")
        self.assertEqual(metadata["target"], TARGET)
        self.assertEqual(metadata["unit"], UNIT)

    def test_brightness_output_domain_is_enforced(self):
        self.assertEqual(TARGET_RANGE, (7.0, 23.0))
        for value in (float("nan"), float("inf"), -float("inf"), 6.999, 23.001, "bad", None):
            with self.subTest(value=value), self.assertRaises(InvalidModelOutput):
                validate_brightness(value)
        self.assertEqual(validate_brightness(7.0), 7.0)
        self.assertEqual(validate_brightness(23.0), 23.0)

    def test_safe_prediction_statuses(self):
        request = self.requests[0][2]
        success = predict_darkness(request, predictor=self.predictor)
        self.assertEqual(success["status"], "EXPERIMENTAL")
        self.assertIsNone(success["reason"])
        self.assertTrue(math.isfinite(success["prediction"]["brightness"]))

        class RaisingPredictor:
            def __init__(self, error):
                self.error = error

            def predict(self, _record):
                raise self.error

        for error, status in ((ValueError("bad input"), "INVALID_INPUT"),
                              (InvalidModelOutput("bad output"), "INVALID_OUTPUT"),
                              (RuntimeError("missing artifact"), "UNAVAILABLE")):
            with self.subTest(status=status):
                result = predict_darkness(request, predictor=RaisingPredictor(error))
                self.assertEqual(result["status"], status)
                self.assertIsNone(result["prediction"])
                self.assertIn(str(error), result["reason"])

    def test_real_csv_inputs_and_domain_adapter(self):
        data = pd.read_csv(CLEAN_CSV, dtype={"measurement_id": "string"}).set_index("measurement_id")
        self.assertGreater(len(self.requests), 1)
        for _, measurement_id, request in self.requests:
            row = data.loc[measurement_id]
            self.assertAlmostEqual(request["latitude"], row["latitude"])
            self.assertAlmostEqual(request["longitude"], row["longitude"])
            self.assertAlmostEqual(request["reported_elevation_m"], row["reported_elevation_m"])
            self.assertEqual(request["date"], row["timestamp_utc"][:10])
            result = self.predictor.predict(request)
            payload = to_darkness_estimate(result, "integration-test")
            self.assertTrue(math.isfinite(result["brightness"]))
            self.assertEqual(payload["id"], "integration-test")
            self.assertEqual(payload["viewingDirection"], "zenith")
            self.assertEqual(payload["brightnessWithUnits"]["value"], result["brightness"])
            self.assertIsNone(payload["uncertainty"])
            self.assertIsNone(payload["estimatedBortle"])

    def test_rejects_invalid_prediction_input(self):
        _, _, real = self.requests[0]
        for invalid in ({**real, "latitude": 91}, {**real, "date": "2025-02-30"},
                        {**real, "reported_elevation_m": float("nan")}):
            with self.subTest(request=invalid), self.assertRaises(ValueError):
                self.predictor.predict(invalid)

    def test_saved_model_predictions_on_real_holdout(self):
        _, held = load_partitions(load_cleaned())
        model, metadata = load_trained()
        measured = scores(held, model.predict(held[INPUTS]))
        median = scores(held, [metadata["training_median_sqm"]] * len(held))
        self.assertAlmostEqual(measured["MAE"], 1.0320, places=3)
        self.assertGreater(measured["RMSE"], median["RMSE"])
        self.assertLess(measured["R2"], 0)


class DewTests(unittest.TestCase):
    def test_unknown_when_essential_weather_is_missing(self):
        output = estimate_dew_risk({"temperature_c": 10})
        self.assertEqual(output["risk"], "UNKNOWN")
        self.assertEqual(output["method"], "RULE_BASED")
        self.assertIn("MISSING_DEW_POINT_C", output["reason_codes"])
        self.assertIsNone(output["probability"])

    def test_weather_rules_and_invalid_conditions(self):
        for spread, humidity, expected in ((2, 80, "HIGH"), (4, 90, "HIGH"),
                                           (5, 70, "MODERATE"), (6, 50, "LOW"),
                                           (-1, 99, "UNKNOWN"), (1, 101, "UNKNOWN")):
            with self.subTest(spread=spread, humidity=humidity):
                result = estimate_dew_risk({
                    "temperature_c": 10, "dew_point_c": 10 - spread, "relative_humidity_pct": humidity,
                })
                self.assertEqual(result["risk"], expected)

    def test_rejects_reversed_forecast_timestamps(self):
        with self.assertRaises(ValueError):
            estimate_dew_risk({"forecast_issued_at_utc": "2025-01-02T02:00:00Z",
                               "valid_at_utc": "2025-01-02T01:00:00Z"})


if __name__ == "__main__":
    unittest.main()
