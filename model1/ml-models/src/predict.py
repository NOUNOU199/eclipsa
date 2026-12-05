"""Return AstroGaze brightness and its DarknessEstimate adapter payload."""

import argparse
import csv
import json
from collections.abc import Mapping
from datetime import date, datetime, timezone
from numbers import Real
from pathlib import Path
from uuid import uuid4
import numpy as np
import pandas as pd
from .train import INPUTS, PREDICTION_FIELDS, REAL_INPUTS, SPLIT_MANIFEST, TARGET_RANGE, VERSION, load_trained
from .model import FINAL_METADATA, FINAL_MODEL, nearest_distance
from .sqm import CLEAN_CSV, COORDS, PROCESSED, RAW_CSV, UNIT
from .viirs import (
    DEM_SOURCE, EXTRACTION_VERSION, FEATURES, FRACTIONS, LAG_MONTHS, MIN_VALID_FRACTION,
    REQUESTS, VIIRS_SOURCE, reference_period, sha256_file,
)


class InvalidModelOutput(RuntimeError):
    """Raised when a model returns a value outside its documented SQM domain."""


def validate_brightness(estimate, *, source="model"):
    try:
        value = float(estimate)
    except (TypeError, ValueError) as error:
        raise InvalidModelOutput(f"{source} returned a non-numeric sky brightness.") from error
    if not np.isfinite(value) or not TARGET_RANGE[0] <= value <= TARGET_RANGE[1]:
        raise InvalidModelOutput(
            f"{source} returned {value!r}, outside the documented SQM training domain "
            f"[{TARGET_RANGE[0]:g}, {TARGET_RANGE[1]:g}] mag/arcsec²."
        )
    return value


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
            raise RuntimeError("The enhanced VIIRS artifact is unavailable. Use the experimental geographic baseline.")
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
        estimate = validate_brightness(self.model.predict(row)[0], source="Enhanced VIIRS model")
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
        self.model, self.metadata = load_trained()

    def predict(self, record):
        fields = set(PREDICTION_FIELDS)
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
        evaluation_p90 = self.metadata["held_out_distance_p90_km"]
        brightness = validate_brightness(self.model.predict(row)[0], source="Geographic baseline")
        return {
            "brightness": brightness, "unit": UNIT,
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


def predict_darkness(record, *, predictor=None):
    """Return a status envelope without turning model failures into predictions."""
    if predictor is None:
        try:
            predictor = BaselineSkyBrightnessPredictor()
        except (RuntimeError, OSError, ImportError, ValueError) as error:
            return {"status": "UNAVAILABLE", "prediction": None, "reason": str(error)}
    try:
        prediction = predictor.predict(record)
    except InvalidModelOutput as error:
        return {"status": "INVALID_OUTPUT", "prediction": None, "reason": str(error)}
    except (ValueError, TypeError, KeyError) as error:
        return {"status": "INVALID_INPUT", "prediction": None, "reason": str(error)}
    except (RuntimeError, OSError, ImportError) as error:
        return {"status": "UNAVAILABLE", "prediction": None, "reason": str(error)}
    return {"status": prediction.get("status", "EXPERIMENTAL"), "prediction": prediction, "reason": None}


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


def read_csv_requests(path):
    with path.open(newline="", encoding="utf-8-sig") as handle:
        reader = csv.DictReader(handle)
        columns = reader.fieldnames or []
        fields = set(PREDICTION_FIELDS)
        if (len(columns) != len(set(columns)) or not fields <= set(columns)
                or set(columns) - fields - {"measurement_id"}):
            raise ValueError("CSV needs latitude, longitude, reported_elevation_m, date and optionally measurement_id.")
        for row in reader:
            if None in row or any(value is None for value in row.values()):
                raise ValueError(f"CSV line {reader.line_num}: column count differs from the header.")
            try:
                request = {key: float(row[key]) if key != "date" else row[key] for key in PREDICTION_FIELDS}
            except ValueError as error:
                raise ValueError(f"CSV line {reader.line_num}: coordinates and elevation must be numeric.") from error
            yield reader.line_num, row.get("measurement_id"), request


def predict_csv(predictor, input_path, output_path):
    protected = [input_path, CLEAN_CSV, RAW_CSV, SPLIT_MANIFEST, REAL_INPUTS, REQUESTS]
    if output_path.suffix.lower() != ".csv" or output_path.resolve() in {p.resolve() for p in protected}:
        raise ValueError("Choose a distinct .csv output path outside the source datasets.")
    records = []
    for line, identifier, request in read_csv_requests(input_path):
        try:
            prediction = predictor.predict(request)
        except (ValueError, TypeError) as error:
            raise ValueError(f"CSV line {line}: {error}") from error
        records.append({
            "measurement_id": identifier, **request,
            "brightness_mag_arcsec2": prediction["brightness"],
            "status": prediction["status"],
            "model_version": prediction["provenance"]["model_version"],
            "prediction_timestamp_utc": prediction["prediction_timestamp_utc"],
            "nearest_training_location_km": prediction["coverage"]["nearestTrainingLocationKm"],
        })
    if not records:
        raise ValueError("Input CSV has no prediction rows.")
    output_path.parent.mkdir(parents=True, exist_ok=True)
    temporary = output_path.with_suffix(".csv.tmp")
    with temporary.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=list(records[0]))
        writer.writeheader()
        writer.writerows(records)
    temporary.replace(output_path)
    return len(records)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    source = parser.add_mutually_exclusive_group(required=True)
    source.add_argument("--demo", "--example", action="store_true", help="Run a labelled demo on a saved example.")
    source.add_argument("--input", type=Path, help="Read a prediction request from a JSON file.")
    source.add_argument("--input-csv", type=Path, help="Read real prediction requests from a CSV file.")
    source.add_argument("--latitude", type=float, help="Enter an individual latitude.")
    parser.add_argument("--longitude", type=float)
    parser.add_argument("--reported-elevation-m", type=float)
    parser.add_argument("--date", help="UTC date in YYYY-MM-DD format.")
    parser.add_argument("--output-csv", type=Path, help="Defaults to data/processed/predictions.csv.")
    parser.add_argument("--viirs", action="store_true", help="Use the separate VIIRS model when its artifact exists.")
    args = parser.parse_args()
    extras = (args.longitude, args.reported_elevation_m, args.date)
    if args.latitude is not None and (None in extras or args.viirs):
        parser.error("A single geographic request needs latitude, longitude, reported elevation and date.")
    if args.latitude is None and any(value is not None for value in extras):
        parser.error("Individual coordinate fields must be used together with --latitude.")
    if args.output_csv and not args.input_csv:
        parser.error("--output-csv requires --input-csv.")
    if args.viirs and args.input_csv:
        parser.error("CSV mode uses the geographic baseline. For VIIRS mode use --input.")
    try:
        predictor = SkyBrightnessPredictor() if args.viirs else BaselineSkyBrightnessPredictor()
        if args.input_csv:
            output = args.output_csv or PROCESSED / "predictions.csv"
            count = predict_csv(predictor, args.input_csv, output)
            print(f"Saved {count} predictions to {output}")
            return
        if args.demo:
            if args.viirs:
                record = predictor.metadata["held_out_example"]
            else:
                _, _, record = next(read_csv_requests(REAL_INPUTS), (None, None, None))
                if record is None:
                    raise ValueError("The saved demo input CSV is empty.")
        elif args.latitude is not None:
            record = {field: getattr(args, field) for field in PREDICTION_FIELDS}
        else:
            record = json.loads(args.input.read_text(encoding="utf-8"))
        if args.viirs:
            prediction = predictor.predict(**{key: record[key] for key in (
                "features", "as_of", "satellite_reference_date", "satellite_image",
            )})
        else:
            prediction = predictor.predict(record)
        result = {"prediction": prediction, "darknessEstimate": to_darkness_estimate(prediction)}
        if args.demo:
            result["run_mode"] = "DEMO"
        print(json.dumps(result, indent=2))
    except (RuntimeError, OSError, ValueError, KeyError, TypeError) as error:
        parser.exit(1, f"Prediction unavailable: {error}\n")


if __name__ == "__main__":
    main()
