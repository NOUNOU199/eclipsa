"""Validated as-of feature contract and offline Model 2 prediction CLI."""
import argparse
import json
from pathlib import Path

import numpy as np
import pandas as pd

FEATURES = ["temp_c", "dew_point_depression_c", "humidity_pct", "wind_speed_kmh", "cloud_cover_pct"]
REQUIRED = [
    "observation_id", "trip_id", "session_id", "site_id", "lat", "lon",
    "equipment_id", "equipment_configuration_id", "telescope_type", "optical_surface_type",
    "dew_heater_enabled", "dew_shield_enabled", "optical_surface_temperature_c",
    "prediction_time_utc", "window_end_utc", "reported_at_utc",
    "weather_source", "weather_kind", "weather_record_id", "forecast_run_id",
    "weather_valid_at_utc", "weather_issued_at_utc", "weather_available_at_utc",
    "equipment_effective_at_utc", "equipment_available_at_utc",
    "temp_c", "dew_point_c", "humidity_pct", "wind_speed_kmh", "cloud_cover_pct",
    "optics_dry_at_start", "outcome", "event_at_utc", "full_window_observed",
    "evidence", "verification_status", "approved_for_training",
]


def instant(value):
    parsed = pd.Timestamp(value)
    if pd.isna(parsed) or parsed.tzinfo is None:
        raise ValueError("An explicit timezone is required.")
    return parsed.tz_convert("UTC")


def feature_frame(records):
    """Apply the same point-in-time weather contract during fitting and inference."""
    values = pd.DataFrame(records).copy()
    for column, lower, upper in [
        ("temp_c", -100, 70), ("dew_point_c", -120, 70),
        ("humidity_pct", 0, 100), ("wind_speed_kmh", 0, 500),
        ("cloud_cover_pct", 0, 100),
    ]:
        values[column] = pd.to_numeric(values[column], errors="raise")
        invalid = values[column].notna() & (
            ~np.isfinite(values[column]) | ~values[column].between(lower, upper)
        )
        if invalid.any():
            raise ValueError(f"Invalid {column}")
    if values[["temp_c", "dew_point_c", "humidity_pct"]].isna().any().any():
        raise ValueError("Temperature, dew point and humidity are required.")
    if (values["dew_point_c"] > values["temp_c"]).any():
        raise ValueError("Dew point exceeds air temperature.")
    for record in values.to_dict("records"):
        start = instant(record["prediction_time_utc"])
        if pd.isna(record["weather_source"]) or not str(record["weather_source"]).strip():
            raise ValueError("Weather source is required.")
        if record["weather_kind"] not in {"OBSERVATION", "FORECAST"}:
            raise ValueError("Unresolved weather source type.")
        if record["weather_kind"] == "FORECAST" and (
            pd.isna(record.get("forecast_run_id")) or not str(record.get("forecast_run_id", "")).strip()
        ):
            raise ValueError("Forecast run ID required.")
        if instant(record["weather_valid_at_utc"]) != start:
            raise ValueError("This contract requires weather valid at prediction time.")
        for column in ["weather_issued_at_utc", "weather_available_at_utc",
                       "equipment_effective_at_utc", "equipment_available_at_utc"]:
            if instant(record[column]) > start:
                raise ValueError(f"{column} is after prediction time.")
        if instant(record["weather_available_at_utc"]) < instant(record["weather_issued_at_utc"]):
            raise ValueError("Weather delivery precedes issue time.")
    values["dew_point_depression_c"] = values["temp_c"] - values["dew_point_c"]
    return values[FEATURES].astype(float)


def rule_predict(frame):
    """Existing AstroGaze HIGH-risk heuristic, for baseline comparison only."""
    gap = frame["dew_point_depression_c"]
    return ((gap <= 2) | ((gap <= 4) & (frame["humidity_pct"] >= 90))).astype(int)


def load_observations(path):
    """Return eligible records and a per-record rejection audit without inventing labels."""
    raw = pd.read_csv(path, keep_default_na=False, na_values=[""])
    if set(REQUIRED) - set(raw):
        raise ValueError(f"Missing collection columns: {sorted(set(REQUIRED) - set(raw))}")
    if raw["observation_id"].isna().any() or raw["observation_id"].duplicated().any():
        raise ValueError("Observation IDs must be present and unique.")
    if raw.duplicated(["equipment_id", "prediction_time_utc"]).any():
        raise ValueError("Duplicate equipment prediction windows require source review.")
    eligible, audit = [], []
    for record in raw.to_dict("records"):
        reason = "eligible"
        try:
            for column in ["trip_id", "session_id", "site_id", "equipment_id",
                           "equipment_configuration_id", "weather_source", "weather_record_id",
                           "telescope_type", "optical_surface_type"]:
                if pd.isna(record[column]) or not str(record[column]).strip():
                    raise ValueError(f"missing_{column}")
            for column in ["dew_heater_enabled", "dew_shield_enabled"]:
                if not isinstance(record[column], bool):
                    raise ValueError(f"unknown_{column}")
            for column, lower, upper in [("lat", -90, 90), ("lon", -180, 180)]:
                if not lower <= float(record[column]) <= upper:
                    raise ValueError(f"invalid_{column}")
            if record["verification_status"] != "VERIFIED" or record["approved_for_training"] is not True:
                raise ValueError("unverified_or_unapproved")
            if record["outcome"] not in {"YES", "NO"}:
                raise ValueError("unknown_outcome")
            if record["evidence"] != "DIRECT_OPTICS_INSPECTION" or record["optics_dry_at_start"] is not True:
                raise ValueError("insufficient_optics_evidence")
            start = instant(record["prediction_time_utc"])
            end = instant(record["window_end_utc"])
            if end - start != pd.Timedelta(minutes=30) or instant(record["reported_at_utc"]) < end:
                raise ValueError("invalid_followup_window")
            if record["outcome"] == "YES":
                if not start < instant(record["event_at_utc"]) <= end:
                    raise ValueError("event_outside_window")
            elif record["full_window_observed"] is not True or pd.notna(record["event_at_utc"]):
                raise ValueError("negative_requires_full_window_and_no_event")
            feature_frame([record])
            record["dew_within_next_30m"] = int(record["outcome"] == "YES")
            eligible.append(record)
        except (ValueError, TypeError, KeyError) as error:
            reason = str(error)
        audit.append({"observation_id": record["observation_id"], "status": reason})
    return pd.DataFrame(eligible, columns=[*REQUIRED, "dew_within_next_30m"]), pd.DataFrame(
        audit, columns=["observation_id", "status"]
    )


def split_sessions(rows):
    """Chronological trip-group split with whole-session leakage checks and window purge."""
    if rows.empty:
        raise ValueError("No verified telescope labels.")
    rows = rows.copy()
    rows["_time"] = rows["prediction_time_utc"].map(instant)
    rows["_end"] = rows["window_end_utc"].map(instant)
    if rows.groupby("session_id")["trip_id"].nunique().gt(1).any():
        raise ValueError("A session spans multiple trips. Correct collection IDs.")
    trips = rows.groupby("trip_id")["_time"].min().sort_values(kind="stable").index
    if len(trips) < 5:
        raise ValueError("Need at least five independent trips for three chronological partitions.")
    first, second = int(len(trips) * .6), int(len(trips) * .8)
    parts = [rows[rows["trip_id"].isin(group)].copy()
             for group in [trips[:first], trips[first:second], trips[second:]]]
    # Purge complete older trips whose outcome windows overlap the next partition.
    for index in [1, 0]:
        boundary = parts[index + 1]["_time"].min()
        overlap = parts[index].loc[parts[index]["_end"] >= boundary, "trip_id"]
        parts[index] = parts[index][~parts[index]["trip_id"].isin(overlap)]
    for part in parts:
        if part.empty or set(part["dew_within_next_30m"]) != {0, 1}:
            raise ValueError("Each chronological partition needs observed positives and negatives.")
    return dict(zip(["train", "validation", "test"], parts))


def model_status(artifact_dir):
    """Report artifact availability without importing LightGBM or fitting anything."""
    directory = Path(artifact_dir)
    metadata_path = directory / "model_metadata.json"
    model_path = directory / "lightgbm_dew.txt"
    if not metadata_path.is_file() or not model_path.is_file():
        return {"status": "MODEL_UNAVAILABLE", "probability": None,
                "reason": "Verified field observations and a trained model are required."}
    try:
        metadata = json.loads(metadata_path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as error:
        return {"status": "MODEL_UNAVAILABLE", "probability": None,
                "reason": f"Model metadata cannot be read: {error}"}
    threshold = metadata.get("threshold")
    if (metadata.get("features") != FEATURES or metadata.get("contract_version") != 1
            or isinstance(threshold, bool) or not isinstance(threshold, (int, float))
            or not np.isfinite(threshold) or not 0 <= threshold <= 1):
        return {"status": "MODEL_UNAVAILABLE", "probability": None,
                "reason": "Model metadata is incompatible with the current feature contract."}
    return {"status": "EXPERIMENTAL", "probability": None, "method": "LIGHTGBM",
            "model_version": metadata.get("model_version"), "threshold": float(threshold)}


def predict(records, artifact_dir):
    directory = Path(artifact_dir)
    status = model_status(directory)
    if status["status"] != "EXPERIMENTAL":
        return status
    if not records:
        return {**status, "predictions": []}
    try:
        import lightgbm as lgb
    except ImportError as error:
        return {"status": "MODEL_UNAVAILABLE", "probability": None,
                "reason": f"LightGBM is not installed: {error}"}
    metadata = json.loads((directory / "model_metadata.json").read_text(encoding="utf-8"))
    matrix = feature_frame(records)
    booster = lgb.Booster(model_file=str(directory / "lightgbm_dew.txt"))
    if booster.feature_name() != FEATURES:
        raise ValueError("Model feature order mismatch.")
    probability = np.asarray(booster.predict(matrix), dtype=float)
    if not np.isfinite(probability).all() or not ((0 <= probability) & (probability <= 1)).all():
        raise ValueError("Model returned an invalid probability.")
    return {**status, "predictions": [
        {"probability": float(value), "dew_within_next_30m": int(value >= status["threshold"])}
        for value in probability
    ]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, help="JSON array of as-of predictor records")
    parser.add_argument("--model-dir", type=Path, default=Path(__file__).resolve().parents[1] / "models")
    args = parser.parse_args()
    records = json.loads(args.input.read_text()) if args.input else []
    print(json.dumps(predict(records, args.model_dir), allow_nan=False, indent=2))


if __name__ == "__main__":
    main()

