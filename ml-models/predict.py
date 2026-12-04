"""Return AstroGaze brightness and its DarknessEstimate adapter payload."""

import argparse
import json
from collections.abc import Mapping
from datetime import date, datetime, timezone
from numbers import Real
from pathlib import Path
from uuid import uuid4
import numpy as np
import pandas as pd
from baseline import ARTIFACT, INPUTS, METADATA, VERSION
from model import FINAL_METADATA, FINAL_MODEL, nearest_distance
from sqm import COORDS, UNIT
from viirs import (
    DEM_SOURCE, EXTRACTION_VERSION, FEATURES, FRACTIONS, LAG_MONTHS, MIN_VALID_FRACTION,
    VIIRS_SOURCE, reference_period, sha256_file,
)


def validate_features(features, month):
    if not isinstance(features, Mapping):
        raise ValueError("features must be a JSON object.")
    missing = set(FEATURES) - set(features)
    extra = set(features) - set(FEATURES)
    if missing or extra:
        raise ValueError(f"Feature mismatch. Missing: {sorted(missing)}. Unexpected: {sorted(extra)}.")
    for name, value in features.items():
        if not isinstance(value, Real) or isinstance(value, (bool, np.bool_)) or not np.isfinite(value):
            raise ValueError(f"{name} must be a finite number.")
    if not -90 <= features["latitude"] <= 90 or not -180 <= features["longitude"] <= 180:
        raise ValueError("Coordinates must be in decimal degrees within valid latitude/longitude bounds.")
    if not -500 <= features["elevation_m"] <= 9000:
        raise ValueError("elevation_m is outside the supported terrestrial range.")
    if features["observation_month"] != month:
        raise ValueError("observation_month must match the UTC month of as_of.")
    count = features["cloud_free_count"]
    if count < 1 or count % 1:
        raise ValueError("cloud_free_count must be a positive integer.")
    if any(not MIN_VALID_FRACTION <= features[name] <= 1 for name in FRACTIONS):
        raise ValueError("Each VIIRS neighborhood must have valid coverage between 0.5 and 1.")
    return pd.DataFrame([features], columns=FEATURES, dtype=float)


class SkyBrightnessPredictor:
    def __init__(self):
        if not FINAL_MODEL.exists() or not FINAL_METADATA.exists():
            raise RuntimeError("No published model is available. Complete notebooks 03 and 04 with eligible data.")
        from catboost import CatBoostRegressor

        self.metadata = json.loads(FINAL_METADATA.read_text(encoding="utf-8"))
        if (self.metadata["publication_status"] != "published"
                or self.metadata["feature_names"] != FEATURES
                or self.metadata["extraction_version"] != EXTRACTION_VERSION
                or self.metadata["satellite_lag_months"] != LAG_MONTHS
                or self.metadata["model_sha256"] != sha256_file(FINAL_MODEL)):
            raise RuntimeError("The model artifact and its metadata do not match this prediction pipeline.")
        self.model = CatBoostRegressor().load_model(str(FINAL_MODEL))
        if self.model.feature_names_ != FEATURES:
            raise RuntimeError("Stored CatBoost feature names do not match the prediction schema.")

    def predict(self, features, *, as_of, satellite_reference_date, satellite_image):
        """Use a prepared feature record and its source image identity."""
        as_of_utc = pd.to_datetime(as_of, utc=True, errors="raise")
        if not isinstance(as_of_utc, pd.Timestamp) or pd.isna(as_of_utc):
            raise ValueError("as_of must be a valid ISO UTC date or timestamp.")
        expected = reference_period(as_of_utc)
        if satellite_reference_date != expected.start_time.date().isoformat():
            raise ValueError(f"Expected the VIIRS reference period {expected} as a first-of-month ISO date.")
        if not isinstance(satellite_image, str) or not satellite_image.strip():
            raise ValueError("satellite_image must identify the actual VIIRS source image.")
        row = validate_features(features, as_of_utc.month)
        estimate = float(self.model.predict(row)[0])
        distance = float(nearest_distance(self.metadata["training_locations"], row[COORDS])[0])
        validation_distance = self.metadata["validation_distance_p90_km"]
        return {
            "brightness": estimate, "unit": UNIT, "viewing_direction": "zenith",
            "provenance": {
                "model": self.metadata["model_name"], "model_version": self.metadata["model_version"],
                "model_sha256": self.metadata["model_sha256"],
                "satellite_source": VIIRS_SOURCE, "satellite_reference_date": satellite_reference_date,
                "satellite_image": satellite_image, "elevation_source": DEM_SOURCE,
                "extraction_version": EXTRACTION_VERSION, "as_of_utc": as_of_utc.isoformat(),
            },
            "coverage": {
                "cloudFreeObservationsAtPixel": int(features["cloud_free_count"]),
                "validPixelFractions": {name: float(features[name]) for name in FRACTIONS},
                "nearestTrainingLocationKm": distance,
                "validationDistanceP90Km": validation_distance,
                "withinValidationDistanceP90": distance <= validation_distance,
            },
        }


class BaselineSkyBrightnessPredictor:
    """Integration baseline using available geographic inputs and a UTC date."""

    def __init__(self):
        from catboost import CatBoostRegressor

        if not ARTIFACT.is_file() or not METADATA.is_file():
            raise RuntimeError("Experimental baseline artifact or metadata is missing. Run baseline.py.")
        self.metadata = json.loads(METADATA.read_text(encoding="utf-8"))
        if (self.metadata["model_version"] != VERSION
                or self.metadata["preprocessing"]["feature_names"] != INPUTS
                or self.metadata["model_sha256"] != sha256_file(ARTIFACT)):
            raise RuntimeError("Experimental baseline artifact and metadata do not match.")
        self.model = CatBoostRegressor().load_model(str(ARTIFACT))
        if self.model.feature_names_ != INPUTS:
            raise RuntimeError("Saved model has an unexpected feature schema.")

    def predict(self, record):
        fields = {*COORDS, "reported_elevation_m", "date"}
        if not isinstance(record, Mapping) or set(record) != fields:
            raise ValueError(f"Expected exactly these input fields: {', '.join(sorted(fields))}.")
        day = date.fromisoformat(record["date"])
        if day.isoformat() != record["date"]:
            raise ValueError("date must use YYYY-MM-DD in UTC.")
        bounds = {"latitude": (-90, 90), "longitude": (-180, 180),
                  "reported_elevation_m": (-500, 9000)}
        for name, (lower, upper) in bounds.items():
            value = record[name]
            if not isinstance(value, Real) or isinstance(value, (bool, np.bool_)) or not lower <= value <= upper:
                raise ValueError(f"{name} must be a finite number between {lower} and {upper}.")
        row = pd.DataFrame([{**record, "observation_month": day.month}], columns=INPUTS, dtype=float)
        distance = float(nearest_distance(self.metadata["training_coordinates"], row[COORDS])[0])
        evaluation_p90 = self.metadata["training_distance_p90_km"]
        return {
            "brightness": float(self.model.predict(row)[0]), "unit": UNIT,
            "viewing_direction": "zenith", "status": "EXPERIMENTAL",
            "prediction_timestamp_utc": datetime.now(timezone.utc).isoformat(),
            "provenance": {
                "model": self.metadata["model_name"], "model_version": VERSION,
                "model_sha256": self.metadata["model_sha256"], "source": self.metadata["source"],
                "trained_at_utc": self.metadata["trained_at_utc"], "requested_date_utc": day.isoformat(),
                "reference_date": self.metadata["measurement_period_utc"]["end_date"],
                "satellite_source": None, "satellite_reference_date": None,
            },
            "coverage": {
                "nearestTrainingLocationKm": distance,
                "heldOutDistanceP90Km": evaluation_p90,
                "withinHeldOutDistanceP90": distance <= evaluation_p90,
                "satelliteCoverage": None,
            },
        }


def to_darkness_estimate(prediction, estimate_id=None):
    """Map to AstroGaze's domain names with unknown Bortle and uncertainty."""
    provenance = prediction["provenance"]
    return {
        "id": estimate_id if estimate_id is not None else str(uuid4()),
        "estimatedBortle": None,
        "source": f"{provenance.get('satellite_source') or provenance['source']} + {provenance['model']}",
        "referenceDate": provenance.get("satellite_reference_date") or provenance.get("reference_date"),
        "method": f"CatBoost {provenance['model_version']}",
        "viewingDirection": "zenith",
        "supportedBortleRange": None,
        "brightnessWithUnits": {"value": prediction["brightness"], "unit": prediction["unit"]},
        "uncertainty": None,
        "coverage": prediction["coverage"],
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--example", action="store_true", help="Use the real held-out record in model metadata.")
    source.add_argument("--input", type=Path, help="Read a prediction request from a JSON file.")
    parser.add_argument("--viirs", action="store_true", help="Use the separate VIIRS model when its artifact exists.")
    args = parser.parse_args()
    try:
        predictor = SkyBrightnessPredictor() if args.viirs else BaselineSkyBrightnessPredictor()
        if args.example:
            record = predictor.metadata["held_out_example"]
        else:
            record = json.loads(args.input.read_text(encoding="utf-8"))
        if args.viirs:
            prediction = predictor.predict(**{key: record[key] for key in (
                "features", "as_of", "satellite_reference_date", "satellite_image",
            )})
        else:
            fields = (*COORDS, "date", "reported_elevation_m")
            prediction = predictor.predict({key: record[key] for key in fields} if args.example else record)
        result = {"prediction": prediction, "darknessEstimate": to_darkness_estimate(prediction)}
        if args.example:
            result["held_out_measurement"] = {
                "id": record["measurement_id"], "actual_sqm": record["actual_sqm"], "unit": UNIT,
            }
        print(json.dumps(result, indent=2))
    except (RuntimeError, OSError, ValueError, KeyError, TypeError) as error:
        parser.exit(1, f"Prediction unavailable: {error}\n")


if __name__ == "__main__":
    main()
