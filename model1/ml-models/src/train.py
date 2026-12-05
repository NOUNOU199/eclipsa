"""Fit the geographic CatBoost baseline on its frozen training fold."""

from datetime import datetime, timezone

import numpy as np
import pandas as pd

from .model import GROUP_RADIUS_KM, SEED, group_sites, grouped_split, nearest_distance, write_json
from .sqm import CLEAN_CSV, COORDS, MODELS, PROCESSED, TARGET, UNIT, csv_fingerprint
from .viirs import sha256_file

VERSION = "0.1.0-baseline"
ARTIFACT = MODELS / "catboost_baseline.cbm"
METADATA = MODELS / "catboost_baseline.json"
SPLIT_MANIFEST = PROCESSED / "baseline_split.csv"
REAL_INPUTS = PROCESSED / "real_prediction_inputs.csv"
INPUTS = [*COORDS, "reported_elevation_m", "observation_month"]
PREDICTION_FIELDS = [*COORDS, "reported_elevation_m", "date"]
TARGET_RANGE = (7.0, 23.0)
EXPECTED_METADATA = {
    "status": "EXPERIMENTAL",
    "method": "CATBOOST",
    "target": TARGET,
    "unit": UNIT,
}
PARAMETERS = dict(iterations=400, depth=4, learning_rate=0.04, loss_function="RMSE",
                  random_seed=SEED, thread_count=4, verbose=False, allow_writing_files=False)


def load_cleaned():
    frame = pd.read_csv(CLEAN_CSV, dtype={"measurement_id": "string", "station_id": "string"})
    timestamp = pd.to_datetime(frame["timestamp_utc"], utc=True, errors="raise")
    frame["observation_month"] = timestamp.dt.month
    if (frame["measurement_id"].isna().any() or frame["measurement_id"].duplicated().any()
            or not np.isfinite(frame[[*INPUTS, TARGET]]).all(axis=None)
            or not frame["latitude"].between(-90, 90).all()
            or not frame["longitude"].between(-180, 180).all()
            or not frame[TARGET].between(*TARGET_RANGE).all()):
        raise ValueError("Cleaned data requires unique measurement IDs and valid coordinates, features and SQM labels.")
    frame = frame.sort_values("measurement_id").reset_index(drop=True)
    frame["spatial_group"] = group_sites(frame)
    return frame


def load_partitions(frame, *, create=False):
    fields = ["measurement_id", "spatial_group"]
    if not SPLIT_MANIFEST.exists() and create:
        train, test = grouped_split(frame, 0.2)
        manifest = pd.concat([
            train[fields].assign(partition="train"), test[fields].assign(partition="test"),
        ]).sort_values("measurement_id")
        temporary = SPLIT_MANIFEST.with_suffix(".csv.tmp")
        manifest.to_csv(temporary, index=False, lineterminator="\n")
        temporary.replace(SPLIT_MANIFEST)

    manifest = pd.read_csv(SPLIT_MANIFEST, dtype={"measurement_id": "string", "partition": "string"})
    if (list(manifest) != [*fields, "partition"] or manifest.isna().any(axis=None)
            or manifest["measurement_id"].duplicated().any()
            or set(manifest["measurement_id"]) != set(frame["measurement_id"])
            or set(manifest["partition"]) != {"train", "test"}):
        raise ValueError("The split manifest must assign every cleaned measurement exactly once.")
    checked = frame.merge(manifest, on=fields, how="inner", validate="one_to_one")
    if len(checked) != len(frame):
        raise ValueError("The saved spatial groups differ from the cleaned dataset.")
    train = checked.loc[checked["partition"].eq("train")].copy()
    test = checked.loc[checked["partition"].eq("test")].copy()
    if not set(train["spatial_group"]).isdisjoint(test["spatial_group"]):
        raise ValueError("A spatial group spans training and test in the split manifest.")
    return train, test


def train_baseline():
    from catboost import CatBoostRegressor

    data_hash = csv_fingerprint(CLEAN_CSV)
    frame = load_cleaned()
    train, test = load_partitions(frame, create=True)
    split_hash = csv_fingerprint(SPLIT_MANIFEST)
    train_locations = train[COORDS].drop_duplicates().to_numpy()
    distance = nearest_distance(train_locations, test[COORDS])
    if distance.min() <= GROUP_RADIUS_KM:
        raise RuntimeError("The geographic separation is below the required buffer.")

    model = CatBoostRegressor(**PARAMETERS).fit(train[INPUTS], train[TARGET])
    date_range = pd.to_datetime(train["timestamp_utc"], utc=True)
    metadata = {
        "model_name": "AstroGaze geographic SQM baseline",
        "model_version": VERSION, "status": "EXPERIMENTAL", "method": "CATBOOST",
        "trained_at_utc": datetime.now(timezone.utc).isoformat(),
        "target": TARGET, "unit": UNIT,
        "source": "Globe at Night annual campaign, GaN2025.csv reported SQM",
        "dataset_sha256": data_hash, "split_sha256": split_hash, "csv_fingerprint_newlines": "LF",
        "seed": SEED,
        "hyperparameters": PARAMETERS, "training_median_sqm": float(train[TARGET].median()),
        "preprocessing": {"feature_names": INPUTS, "coordinates": "WGS84 decimal degrees",
                          "elevation": "observer-reported site elevation in metres",
                          "observation_month": "calendar month derived from the requested UTC date",
                          "missing_features": "reject", "scaling": "none"},
        "geographic_group_radius_km": GROUP_RADIUS_KM,
        "held_out_distance_p90_km": float(np.quantile(distance, 0.9)),
        "training_coordinates": train_locations.tolist(),
        "measurement_period_utc": {"start_date": date_range.min().date().isoformat(),
                                   "end_date": date_range.max().date().isoformat()},
        "partitions": {name: {"observations": len(part), "spatial_groups": int(part["spatial_group"].nunique())}
                       for name, part in (("train", train), ("test", test))},
    }
    if data_hash != csv_fingerprint(CLEAN_CSV) or split_hash != csv_fingerprint(SPLIT_MANIFEST):
        raise RuntimeError("The cleaned data or split changed during training.")
    MODELS.mkdir(exist_ok=True)
    temporary = ARTIFACT.with_suffix(".cbm.tmp")
    model.save_model(str(temporary), format="cbm")
    metadata["model_sha256"] = sha256_file(temporary)
    temporary.replace(ARTIFACT)
    write_json(METADATA, metadata)
    return metadata


def load_trained():
    import json
    from catboost import CatBoostRegressor

    if not ARTIFACT.is_file() or not METADATA.is_file():
        raise RuntimeError("Baseline artifacts are missing. Run python -m src.train.")
    metadata = json.loads(METADATA.read_text(encoding="utf-8"))
    mismatched = [name for name, expected in EXPECTED_METADATA.items() if metadata.get(name) != expected]
    if (metadata.get("model_version") != VERSION or mismatched
            or metadata.get("preprocessing", {}).get("feature_names") != INPUTS
            or metadata.get("model_sha256") != sha256_file(ARTIFACT)):
        raise RuntimeError("Baseline model and preprocessing metadata do not match. Run python -m src.train.")
    model = CatBoostRegressor().load_model(str(ARTIFACT))
    if model.feature_names_ != INPUTS:
        raise RuntimeError("Saved CatBoost model uses unexpected features.")
    return model, metadata


def main():
    import argparse

    parser = argparse.ArgumentParser(description=__doc__)
    parser.parse_args()
    try:
        metadata = train_baseline()
    except (OSError, RuntimeError, ValueError, KeyError) as error:
        parser.exit(1, f"Training failed: {error}\n")
    train, test = (metadata["partitions"][name] for name in ("train", "test"))
    print(f"Trained CatBoost on {train['observations']:,} real SQM observations "
          f"across {train['spatial_groups']} spatial groups.")
    print(f"Reserved {test['observations']} observations in {test['spatial_groups']} groups for evaluation.")
    print("Saved model and preprocessing metadata in models/. Run python -m src.evaluate for held-out metrics.")


if __name__ == "__main__":
    main()

