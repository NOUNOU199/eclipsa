"""Fit, evaluate, and publish AstroGaze's geographically held-out model."""

from datetime import datetime, timezone
import json
import numpy as np
import pandas as pd
from .sqm import CLEAN_CSV, COORDS, MODELS, REPORTS, TARGET, TRAIN_CSV, UNIT, code_table, save_figure, write_report
from .viirs import DEM_SOURCE, EXTRACTION_VERSION, FEATURES, LAG_MONTHS, VIIRS_SOURCE, sha256_file

SEED = 42
EARTH_RADIUS_KM = 6371.0088
GROUP_RADIUS_KM = 20
MIN_GROUPS = 12
MIN_ROWS = 100
MIN_PART_ROWS = 20
MIN_PART_GROUPS = 3
VERSION = "1.0.0"
FINAL_MODEL = MODELS / "catboost_model.cbm"
FINAL_METADATA = MODELS / "catboost_model.json"
CANDIDATE = MODELS / "catboost_candidate.cbm"
CANDIDATE_METADATA = MODELS / "catboost_candidate.json"


class TrainingBlocked(RuntimeError):
    """An unmet dataset or publication requirement."""


def load_matches():
    if not CLEAN_CSV.exists():
        raise TrainingBlocked("The cleaned SQM dataset is missing. Use python -m src.prepare clean to regenerate a separate copy.")
    if not TRAIN_CSV.exists():
        raise TrainingBlocked("Matched training_data.csv is missing. Prepare explicitly matched SQM, VIIRS and elevation features.")
    frame = pd.read_csv(TRAIN_CSV, dtype={
        "measurement_id": "string", "station_id": "string", "extraction_version": "string",
    })
    for column, expected in {
        "satellite_source": VIIRS_SOURCE, "elevation_source": DEM_SOURCE,
        "extraction_version": EXTRACTION_VERSION, "cleaned_sha256": sha256_file(CLEAN_CSV),
    }.items():
        if column not in frame or not frame[column].eq(expected).all():
            raise TrainingBlocked(f"Stale or unsupported training data ({column}). Run extraction again.")
    eligible = frame[frame["match_status"].eq("eligible")].sort_values("measurement_id").reset_index(drop=True)
    if len(eligible) < MIN_ROWS:
        raise TrainingBlocked(f"Need at least {MIN_ROWS} eligible matched rows. Found {len(eligible)}.")
    if eligible["measurement_id"].isna().any() or eligible["measurement_id"].duplicated().any():
        raise TrainingBlocked("Measurement IDs must be nonempty and unique.")
    if not np.isfinite(eligible[[*FEATURES, TARGET]]).all(axis=None):
        raise TrainingBlocked("Eligible rows contain nonfinite features or labels.")
    return eligible


def group_sites(frame):
    from sklearn.cluster import DBSCAN

    # Single-linkage components ensure no cross-partition pair is within 20 km,
    # including points near the date line. Repeated station IDs are also linked.
    sites = frame[COORDS].drop_duplicates().reset_index(drop=True)
    sites["group"] = DBSCAN(
        eps=GROUP_RADIUS_KM / EARTH_RADIUS_KM, min_samples=1,
        metric="haversine", algorithm="ball_tree",
    ).fit_predict(np.radians(sites[COORDS]))
    groups = frame[COORDS].merge(sites, on=COORDS, validate="many_to_one")["group"].to_numpy()
    stations = pd.DataFrame({"station": frame["station_id"], "group": groups}).dropna()
    parent = {group: group for group in set(groups)}

    def root(group):
        while parent[group] != group:
            parent[group] = parent[parent[group]]
            group = parent[group]
        return group

    for _, entries in stations.groupby("station"):
        first = entries["group"].iloc[0]
        for group in entries["group"].unique():
            parent[root(group)] = root(first)
    return np.array([root(group) for group in groups])


def grouped_split(frame, test_fraction):
    from sklearn.model_selection import GroupShuffleSplit

    groups = frame["spatial_group"]
    options = GroupShuffleSplit(n_splits=128, test_size=test_fraction, random_state=SEED)
    best = None
    best_gap = np.inf
    for train, held in options.split(frame, groups=groups):
        if min(len(train), len(held)) < MIN_PART_ROWS:
            continue
        if min(groups.iloc[train].nunique(), groups.iloc[held].nunique()) < MIN_PART_GROUPS:
            continue
        gap = abs(len(held) / len(frame) - test_fraction)
        if gap < best_gap:
            best = train, held
            best_gap = gap
    if best is None:
        raise TrainingBlocked("Cannot form a reliable group split with enough observations and spatial groups.")
    return tuple(frame.iloc[indices].copy() for indices in best)


def partitions(frame):
    frame = frame.assign(spatial_group=group_sites(frame))
    count = frame["spatial_group"].nunique()
    if count < MIN_GROUPS:
        raise TrainingBlocked(f"Need at least {MIN_GROUPS} independent spatial groups. Found {count}.")
    development, test = grouped_split(frame, 0.20)
    train, validation = grouped_split(development, 0.25)
    return train, validation, test


def nearest_distance(reference_coords, query_coords):
    from sklearn.neighbors import BallTree

    tree = BallTree(np.radians(np.asarray(reference_coords, dtype=float)), metric="haversine")
    return tree.query(np.radians(np.asarray(query_coords, dtype=float)), k=1)[0].ravel() * EARTH_RADIUS_KM


def split_summary(train, validation, test):
    rows = []
    for label, part in (("Training", train), ("Validation", validation), ("Test", test)):
        rows.append({
            "partition": label, "rows": len(part), "spatial groups": part["spatial_group"].nunique(),
            "coordinate sites": part["coordinate_site"].nunique(),
            "known stations": part["station_id"].nunique(), "reported regions": part["reported_region"].nunique(),
            "region labels": ", ".join(sorted(part["reported_region"].dropna().unique())),
        })
    return pd.DataFrame(rows).set_index("partition")


def scores(frame, prediction):
    from sklearn.metrics import mean_absolute_error, root_mean_squared_error, r2_score

    truth = frame[TARGET]
    residual = np.asarray(prediction) - truth.to_numpy()
    return {
        "MAE": float(mean_absolute_error(truth, prediction)),
        "RMSE": float(root_mean_squared_error(truth, prediction)),
        "R2": float(r2_score(truth, prediction)) if len(truth) > 1 and truth.nunique() > 1 else None,
        "bias": float(residual.mean()),
        "group_macro_MAE": float(pd.Series(np.abs(residual)).groupby(frame["spatial_group"].to_numpy()).mean().mean()),
    }


def fit_baselines(train):
    from sklearn.dummy import DummyRegressor
    from sklearn.linear_model import LinearRegression

    models = {
        "Median": DummyRegressor(strategy="median").fit(train[FEATURES], train[TARGET]),
        "Radiance linear": LinearRegression().fit(
            np.arcsinh(train[["radiance_5km"]]), train[TARGET],
        ),
    }
    return models


def baseline_predictions(models, data):
    return {
        "Median": models["Median"].predict(data[FEATURES]),
        "Radiance linear": models["Radiance linear"].predict(np.arcsinh(data[["radiance_5km"]])),
    }


def beats_baselines(results):
    return all(
        results["CatBoost"][metric] < results[baseline][metric]
        for metric in ("MAE", "RMSE", "group_macro_MAE")
        for baseline in ("Median", "Radiance linear")
    )


def write_json(path, payload):
    temporary = path.with_suffix(path.suffix + ".tmp")
    temporary.write_text(json.dumps(payload, indent=2, ensure_ascii=False, allow_nan=False) + "\n", encoding="utf-8")
    temporary.replace(path)


def fit_candidate(train, validation, test):
    from catboost import CatBoostRegressor

    dataset_hash = sha256_file(TRAIN_CSV)
    base_params = dict(iterations=1000, learning_rate=0.03, loss_function="RMSE",
                       eval_metric="RMSE", random_seed=SEED, verbose=100,
                       allow_writing_files=False, thread_count=4)
    baseline_scores = {name: scores(validation, pred) for name, pred in
                       baseline_predictions(fit_baselines(train), validation).items()}
    candidates = []
    for depth in (6, 4):
        params = {**base_params, "depth": depth}
        candidate = CatBoostRegressor(**params)
        candidate.fit(train[FEATURES], train[TARGET],
                      eval_set=(validation[FEATURES], validation[TARGET]),
                      early_stopping_rounds=75, use_best_model=True)
        metrics = scores(validation, candidate.predict(validation[FEATURES]))
        candidates.append((metrics, {**params, "iterations": candidate.tree_count_}))
    best, params = min(candidates, key=lambda result: result[0]["RMSE"])
    results = {"CatBoost": best, **baseline_scores}
    table = split_summary(train, validation, test)
    development = pd.concat([train, validation])
    dist = nearest_distance(development[COORDS], test[COORDS])
    validation_dist = nearest_distance(train[COORDS], validation[COORDS])
    metadata = {
        "model_name": "AstroGaze Model 1 CatBoost", "model_version": VERSION,
        "trained_at_utc": datetime.now(timezone.utc).isoformat(),
        "feature_names": FEATURES, "target_name": TARGET, "target_unit": UNIT,
        "dataset": "Filtered annual campaign observer-reported SQM measurements matched to VIIRS and NASADEM",
        "data_sources": {"ground_truth": "https://globeatnight.org/maps-data/",
                         "satellite": VIIRS_SOURCE, "elevation": DEM_SOURCE},
        "dataset_sha256": dataset_hash, "seed": SEED, "hyperparameters": params,
        "early_stopping_rounds": 75,
        "validation_candidates": [{"scores": metrics, "parameters": config} for metrics, config in candidates],
        "validation_results": results, "validation_passed": beats_baselines(results),
        "sizes": {"fit_before_validation": len(train), "validation": len(validation),
                  "train_including_validation": len(development), "test": len(test)},
        "split_summary": table.to_dict(orient="index"),
        "minimum_test_to_development_km": float(dist.min()),
        "satellite_lag_months": LAG_MONTHS, "spatial_group_radius_km": GROUP_RADIUS_KM,
        "validation_distance_p90_km": float(np.quantile(validation_dist, 0.90)),
        "training_locations": development[COORDS].drop_duplicates().values.tolist(),
        "partitions": {name: part["measurement_id"].tolist() for name, part in
                       (("training", train), ("validation", validation), ("test", test))},
        "extraction_version": EXTRACTION_VERSION,
        "publication_status": "candidate",
    }
    model = CatBoostRegressor(**params)
    model.fit(development[FEATURES], development[TARGET])
    if dataset_hash != sha256_file(TRAIN_CSV):
        raise TrainingBlocked("Training data changed during fitting. Refit the enhanced candidate.")
    MODELS.mkdir(exist_ok=True)
    temporary = CANDIDATE.with_suffix(".cbm.tmp")
    model.save_model(str(temporary), format="cbm")
    metadata["model_sha256"] = sha256_file(temporary)
    temporary.replace(CANDIDATE)
    write_json(CANDIDATE_METADATA, metadata)
    write_report(
        "viirs_training.md", "# CatBoost training and validation\n\n"
        + f"Development fraction {len(development) / (len(development) + len(test)):.1%}. "
        + f"Minimum test-to-development distance {dist.min():.1f} km. Spatial groups and known station IDs "
        + "are disjoint. A known-station count of zero reflects absent IDs.\n"
        + code_table(table.drop(columns="region labels"))
        + "\nValidation metrics on spatially separate groups before refitting are below.\n"
        + code_table(pd.DataFrame(results).T.round(3))
        + f"\nPassed the comparison against both baselines on validation: {metadata['validation_passed']}.\n",
    )
    return metadata


def load_candidate(frame):
    from catboost import CatBoostRegressor

    if not CANDIDATE.exists() or not CANDIDATE_METADATA.exists():
        raise TrainingBlocked("Candidate artifact is missing. Fit an enhanced candidate first.")
    metadata = json.loads(CANDIDATE_METADATA.read_text(encoding="utf-8"))
    if (metadata["dataset_sha256"] != sha256_file(TRAIN_CSV)
            or metadata["model_sha256"] != sha256_file(CANDIDATE)):
        raise TrainingBlocked("Candidate and data fingerprints differ. Refit the enhanced candidate.")
    train, validation, test = partitions(frame)
    for name, part in (("training", train), ("validation", validation), ("test", test)):
        if metadata["partitions"][name] != part["measurement_id"].tolist():
            raise TrainingBlocked("Split membership changed. Use the same environment as candidate fitting.")
    model = CatBoostRegressor().load_model(str(CANDIDATE))
    return model, metadata, pd.concat([train, validation]), test


def evaluate_candidate(frame):
    model, metadata, development, test = load_candidate(frame)
    prediction = model.predict(test[FEATURES])
    results = {name: scores(test, pred) for name, pred in
               baseline_predictions(fit_baselines(development), test).items()}
    results["CatBoost"] = scores(test, prediction)
    test = test.assign(
        prediction=prediction, residual=prediction - test[TARGET],
        absolute_error=np.abs(prediction - test[TARGET]),
        nearest_development_km=nearest_distance(development[COORDS], test[COORDS]),
    )
    unseen = test[~test["reported_region"].isin(development["reported_region"])]
    regions = error_by(test, "reported_region")
    station_key = "station_id" if test["station_id"].notna().any() else "coordinate_site"
    sites = error_by(test, station_key)
    REPORTS.mkdir(exist_ok=True)
    regions.to_csv(REPORTS / "region_errors.csv")
    sites.to_csv(REPORTS / "site_errors.csv")
    test_passed = beats_baselines(results)
    publish = metadata["validation_passed"] and test_passed
    meta_text = (
        "# Held-out model evaluation\n\n"
        f"Evaluated {len(test):,} SQM readings from {test['spatial_group'].nunique()} unseen spatial groups. "
        f"The nearest test location was {test['nearest_development_km'].min():.1f} km from development data. "
        "MAE and RMSE are in mag/arcsec², and lower is better. Group-macro MAE weights each spatial group equally. "
        "Positive bias means the predictions were darker than the measured sky on average. "
        "R² is relative to the variation in the held-out labels.\n"
        + code_table(pd.DataFrame(results).T.round(3))
        + f"\nTest contains {len(unseen)} observations from {unseen['reported_region'].nunique()} region labels "
        "absent from development. Region names are the source's mixed country/state labels. "
        f"Site breakdown uses {station_key}. Single-site and small-region results are descriptive.\n"
        + code_table(regions.round(3))
        + f"\nAlgeria rows used in development: {int(development['reported_region'].eq('Algeria').sum())}. "
        f"Algeria held-out rows: {int(test['reported_region'].eq('Algeria').sum())}. "
        "Country-specific accuracy needs adequate independent local coverage.\n"
        f"\nValidation comparison passed: {metadata['validation_passed']}. Test comparison passed: {test_passed}. "
        f"Publication status for this candidate: {'published' if publish else 'withheld'}. "
        "The gate requires lower MAE, RMSE and group-macro MAE than both baselines on both splits. "
        "This is a comparative research gate. Measurements have campaign-protocol pointing, with row-level "
        "zenith and instrument calibration unverified. Prediction interval coverage was not evaluated.\n"
    )
    if not unseen.empty:
        meta_text += "\nCatBoost metrics on the subset with unseen region labels\n" + code_table(
            pd.DataFrame([scores(unseen, unseen["prediction"])]).round(3))
    if not publish:
        meta_text += ("\nReview the matching exclusions, regional and site errors, and the residual plot. "
                      "Any new model selection should use development groups and a fresh final holdout.\n")
    write_report("viirs_evaluation.md", meta_text)
    evaluation_figures(model, test, regions, sites)
    if publish:
        metadata["publication_status"] = "published"
        metadata["test_results"] = results
        example = test.iloc[0]
        metadata["held_out_example"] = {
            "features": {feature: float(example[feature]) for feature in FEATURES},
            "as_of": example["timestamp_utc"], "satellite_reference_date": example["satellite_source_date"],
            "satellite_image": example["satellite_image"], "measurement_id": str(example["measurement_id"]),
            "actual_sqm": float(example[TARGET]),
        }
        temporary = FINAL_MODEL.with_suffix(".cbm.tmp")
        temporary.write_bytes(CANDIDATE.read_bytes())
        if sha256_file(temporary) != metadata["model_sha256"]:
            raise TrainingBlocked("Candidate changed between evaluation and publication.")
        temporary.replace(FINAL_MODEL)
        write_json(FINAL_METADATA, metadata)
    return pd.DataFrame(results).T, publish


def error_by(frame, column):
    return frame.groupby(column, dropna=False).agg(
        rows=(TARGET, "size"), spatial_groups=("spatial_group", "nunique"),
        mae=("absolute_error", "mean"), bias=("residual", "mean"),
    ).sort_values("rows", ascending=False)


def evaluation_figures(model, test, regions, sites):
    import matplotlib.pyplot as plt

    fig, axes = plt.subplots(2, 3, figsize=(17, 10), layout="constrained")
    low = min(test[TARGET].min(), test["prediction"].min())
    high = max(test[TARGET].max(), test["prediction"].max())
    axes[0, 0].scatter(test[TARGET], test["prediction"], alpha=0.45)
    axes[0, 0].plot([low, high], [low, high], color="black", linestyle="--")
    axes[0, 0].set(xlabel="Measured SQM", ylabel="Predicted SQM", title="Measured and predicted brightness")
    axes[0, 1].scatter(test["prediction"], test["residual"], alpha=0.45)
    axes[0, 1].axhline(0, color="black", linestyle="--")
    axes[0, 1].set(xlabel="Predicted SQM", ylabel="Prediction − measurement", title="Residuals")
    axes[0, 2].hist(test["residual"], bins=25)
    axes[0, 2].set(xlabel="Residual (mag/arcsec²)", ylabel="Rows", title="Residual distribution")
    importance = pd.Series(model.get_feature_importance(), index=FEATURES).sort_values()
    importance.plot.barh(ax=axes[1, 0], title="CatBoost feature importance")
    for axis, table, label in ((axes[1, 1], regions, "region"), (axes[1, 2], sites, "site")):
        top = table.head(10).iloc[::-1]
        labels = [f"{name} (n={count})" for name, count in zip(top.index, top["rows"])]
        axis.barh(labels, top["mae"])
        axis.set(xlabel="MAE (mag/arcsec²)", title=f"Error by most sampled {label}")
    save_figure(fig, "evaluation.png")
    plt.show()
