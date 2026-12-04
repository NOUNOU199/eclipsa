"""Train and evaluate the integration-first CatBoost SQM baseline."""

from datetime import datetime, timezone
from hashlib import sha256

import numpy as np
import pandas as pd

from model import GROUP_RADIUS_KM, SEED, group_sites, grouped_split, nearest_distance, scores, write_json
from sqm import CLEAN_CSV, COORDS, MODELS, TARGET, UNIT, code_table, write_report

VERSION = "0.1.0-baseline"
ARTIFACT = MODELS / "catboost_baseline.cbm"
METADATA = MODELS / "catboost_baseline.json"
INPUTS = [*COORDS, "reported_elevation_m", "observation_month"]
PARAMETERS = dict(iterations=400, depth=4, learning_rate=0.04, loss_function="RMSE",
                  random_seed=SEED, thread_count=4, verbose=False, allow_writing_files=False)


def load_cleaned():
    frame = pd.read_csv(CLEAN_CSV, dtype={"measurement_id": "string", "station_id": "string"})
    timestamp = pd.to_datetime(frame["timestamp_utc"], utc=True, errors="raise")
    frame["observation_month"] = timestamp.dt.month
    if (frame["measurement_id"].isna().any() or frame["measurement_id"].duplicated().any()
            or not np.isfinite(frame[[*INPUTS, TARGET]]).all(axis=None)):
        raise ValueError("Cleaned data requires unique measurement IDs and finite features and SQM targets.")
    frame = frame.sort_values("measurement_id").reset_index(drop=True)
    frame["spatial_group"] = group_sites(frame)
    return frame


def train_baseline():
    from catboost import CatBoostRegressor
    from sklearn.dummy import DummyRegressor

    data_hash = sha256(CLEAN_CSV.read_bytes()).hexdigest()
    frame = load_cleaned()
    train, test = grouped_split(frame, 0.2)
    if not set(train["spatial_group"]).isdisjoint(test["spatial_group"]):
        raise RuntimeError("Training and test spatial groups overlap.")
    train_locations = train[COORDS].drop_duplicates().to_numpy()
    distance = nearest_distance(train_locations, test[COORDS])
    if distance.min() <= GROUP_RADIUS_KM:
        raise RuntimeError("The geographic separation is below the required buffer.")

    simple = DummyRegressor(strategy="median").fit(train[INPUTS], train[TARGET])
    catboost = CatBoostRegressor(**PARAMETERS).fit(train[INPUTS], train[TARGET])
    test = test.assign(
        catboost=catboost.predict(test[INPUTS]), median=simple.predict(test[INPUTS]),
        distance_km=distance,
    )
    results = {"CatBoost": scores(test, test["catboost"]), "Training median": scores(test, test["median"])}
    results_table = pd.DataFrame(results).T
    unseen_regions = test.loc[~test["reported_region"].isin(train["reported_region"])]
    train_month = pd.to_datetime(train["timestamp_utc"], utc=True)
    test_month = pd.to_datetime(test["timestamp_utc"], utc=True)
    summary = pd.DataFrame({
        name: {"observations": len(part), "spatial_groups": part["spatial_group"].nunique(),
               "reported_regions": part["reported_region"].nunique(),
               "Algeria_observations": int(part["reported_region"].eq("Algeria").sum())}
        for name, part in (("Train", train), ("Test", test))
    }).T
    regions = test.assign(absolute_error=(test["catboost"] - test[TARGET]).abs(),
                          residual=test["catboost"] - test[TARGET]).groupby("reported_region").agg(
        rows=(TARGET, "size"), groups=("spatial_group", "nunique"),
        MAE=("absolute_error", "mean"), bias=("residual", "mean"),
    ).sort_values("rows", ascending=False)
    example = test.iloc[0]
    metadata = {
        "model_name": "AstroGaze geographic SQM baseline",
        "model_version": VERSION, "status": "EXPERIMENTAL", "method": "CATBOOST",
        "trained_at_utc": datetime.now(timezone.utc).isoformat(),
        "target": TARGET, "unit": UNIT,
        "source": "Globe at Night annual campaign, GaN2025.csv reported SQM",
        "dataset_sha256": data_hash, "seed": SEED, "hyperparameters": PARAMETERS,
        "preprocessing": {"feature_names": INPUTS, "coordinates": "WGS84 decimal degrees",
                          "elevation": "observer-reported site elevation in metres",
                          "observation_month": "calendar month derived from the requested UTC date",
                          "missing_features": "reject", "scaling": "none"},
        "evaluation": {"metrics": results, "partitions": summary.to_dict(orient="index"),
                       "min_test_distance_km": float(distance.min()),
                       "median_test_distance_km": float(np.median(distance)),
                       "unseen_region_test_count": int(len(unseen_regions))},
        "geographic_group_radius_km": GROUP_RADIUS_KM,
        "training_distance_p90_km": float(np.quantile(distance, 0.9)),
        "training_coordinates": train_locations.tolist(),
        "measurement_period_utc": {"start_date": train_month.min().date().isoformat(),
                                   "end_date": train_month.max().date().isoformat()},
        "held_out_example": {
            "latitude": float(example["latitude"]), "longitude": float(example["longitude"]),
            "reported_elevation_m": float(example["reported_elevation_m"]),
            "date": pd.Timestamp(example["timestamp_utc"]).date().isoformat(),
            "measurement_id": str(example["measurement_id"]), "actual_sqm": float(example[TARGET]),
        },
    }
    if data_hash != sha256(CLEAN_CSV.read_bytes()).hexdigest():
        raise RuntimeError("The cleaned data changed during training.")
    MODELS.mkdir(exist_ok=True)
    temporary = ARTIFACT.with_suffix(".cbm.tmp")
    catboost.save_model(str(temporary), format="cbm")
    metadata["model_sha256"] = sha256(temporary.read_bytes()).hexdigest()
    temporary.replace(ARTIFACT)
    write_json(METADATA, metadata)

    wins = [metric for metric in ("MAE", "RMSE", "group_macro_MAE")
            if results["CatBoost"][metric] < results["Training median"][metric]]
    comparisons = ", ".join(wins) or "none"
    report = (
        "# Model 1 · Geographic CatBoost baseline evaluation\n\n"
        f"Version `{VERSION}` is a trained, tested **experimental** integration baseline. "
        "The target is the retained instrument-reported SQM in mag/arcsec². Features are latitude, longitude, "
        "observer-reported elevation and UTC month. There are no VIIRS or weather inputs. "
        "CatBoost's fixed parameters were set before the held-out evaluation. The comparator predicts "
        "the median SQM of the training set.\n\n"
        "## Held-out results\n"
        + code_table(results_table.round(3))
        + f"\nCatBoost improved these error metrics over the training median: {comparisons}. "
        "Group-macro MAE weights each spatial group equally. Positive bias means predicted skies were darker "
        "than measured on average. MAE and RMSE are in mag/arcsec².\n\n"
        "## Geographic split and support\n"
        f"Seed {SEED}. The 80/20 split preserves groups of sites connected within {GROUP_RADIUS_KM} km. "
        f"Development share: {len(train) / len(frame):.1%}. No group spans the split. "
        f"The closest test point was {distance.min():.1f} km from a training point and the median was "
        f"{np.median(distance):.1f} km. Station identity is absent from the export.\n"
        + code_table(summary)
        + f"\nTest check spans {test_month.min().date()} through {test_month.max().date()}, within the same "
        "annual campaign as training. Future-year performance was not evaluated. "
        f"The test fold has {len(unseen_regions)} rows from region labels absent in training. "
        "Region names mix countries and subdivisions. One cleaned Algerian reading cannot validate Algerian accuracy.\n"
    )
    if len(unseen_regions):
        report += "\n### Region labels absent in training\n" + code_table(pd.DataFrame({
            "CatBoost": scores(unseen_regions, unseen_regions["catboost"]),
            "Training median": scores(unseen_regions, unseen_regions["median"]),
        }).T.round(3))
    report += (
        "\n### Regional errors by reported label\n" + code_table(regions.round(3))
        + "\n## Integration limitations\n\n"
        "Coordinates and elevation can learn broad spatial patterns but cannot distinguish local lighting, "
        "land use, or adjacent bright and dark sites. UTC month can encode campaign sampling patterns. "
        "Submitted pointings and instrument calibration were unavailable at row level. "
        "The raw site elevation has no common surveyed source. The distance indicator describes support "
        "in this split and supplies neither confidence nor uncertainty. No Bortle conversion was validated. "
        "Use for integration and comparison with a dated darkness map. A geographically independent "
        "lighting-aware dataset and an independent temporal test are needed before a service release.\n"
    )
    write_report("baseline_evaluation.md", report)
    return metadata, results_table


if __name__ == "__main__":
    _, metrics = train_baseline()
    print(metrics.round(4).to_string())
