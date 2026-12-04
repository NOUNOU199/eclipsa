"""Evaluate the saved CatBoost model on the frozen geographic holdout."""

import argparse
import numpy as np
import pandas as pd

from .model import GROUP_RADIUS_KM, SEED, nearest_distance, scores
from .sqm import CLEAN_CSV, COORDS, TARGET, code_table, csv_fingerprint, write_report
from .train import INPUTS, SPLIT_MANIFEST, load_cleaned, load_partitions, load_trained


def evaluate_baseline():
    model, metadata = load_trained()
    if (metadata.get("dataset_sha256") != csv_fingerprint(CLEAN_CSV)
            or metadata.get("split_sha256") != csv_fingerprint(SPLIT_MANIFEST)):
        raise ValueError("The model was trained on a different dataset or split. Run python -m src.train.")
    frame = load_cleaned()
    train, test = load_partitions(frame)
    distance = nearest_distance(train[COORDS].drop_duplicates(), test[COORDS])
    test = test.assign(
        catboost=model.predict(test[INPUTS]),
        median=float(metadata["training_median_sqm"]),
    )
    results = {"CatBoost": scores(test, test["catboost"]),
               "Training median": scores(test, test["median"])}
    metrics = pd.DataFrame(results).T
    unseen_regions = test.loc[~test["reported_region"].isin(train["reported_region"])]
    dates = pd.to_datetime(test["timestamp_utc"], utc=True)
    summary = pd.DataFrame({
        name: {"observations": len(part), "spatial_groups": part["spatial_group"].nunique(),
               "reported_regions": part["reported_region"].nunique(),
               "Algeria_observations": part["reported_region"].eq("Algeria").sum()}
        for name, part in (("Train", train), ("Test", test))
    }).T
    residual = test["catboost"] - test[TARGET]
    regions = test.assign(absolute_error=residual.abs(), residual=residual).groupby("reported_region").agg(
        rows=(TARGET, "size"), groups=("spatial_group", "nunique"),
        MAE=("absolute_error", "mean"), bias=("residual", "mean"),
    ).sort_values("rows", ascending=False)
    wins = [metric for metric in ("MAE", "RMSE", "group_macro_MAE")
            if results["CatBoost"][metric] < results["Training median"][metric]]
    report = (
        "# Model 1 · Geographic CatBoost baseline evaluation\n\n"
        f"Version `{metadata['model_version']}` is an **experimental** integration baseline. "
        "The target is instrument-reported SQM in mag/arcsec². Inputs are latitude, longitude, "
        "observer-reported elevation and UTC month. CatBoost uses fixed parameters, with no holdout tuning. "
        "The comparator predicts the SQM median saved during training. All metrics below use held-out data.\n\n"
        "## Held-out results\n"
        + code_table(metrics.round(3))
        + f"\nCatBoost improved these error metrics over the training median: {', '.join(wins) or 'none'}. "
        "Group-macro MAE weights each geographic group equally. Positive bias means that predicted skies were darker "
        "than measured. Negative R² indicates greater squared error than a constant at the held-out mean.\n\n"
        "## Geographic split and support\n\n"
        f"Seed {SEED}. Groups are connected components of sites linked within {GROUP_RADIUS_KM} km by "
        "haversine distance. The split targets 80/20 of rows while keeping whole groups together. "
        f"The training share was {len(train) / len(frame):.1%}. The closest test site was "
        f"{distance.min():.1f} km from training and the median distance was {np.median(distance):.1f} km. "
        f"Membership is frozen in [baseline_split.csv](../data/processed/baseline_split.csv).\n"
        + code_table(summary)
        + f"\nThe test spans {dates.min().date()} through {dates.max().date()} within the training campaign year. "
        f"{len(unseen_regions)} test measurements have reported region labels absent from training. "
        "Region labels mix countries and subdivisions. One Algerian reading cannot validate local accuracy.\n"
    )
    if len(unseen_regions):
        report += "\n### Region labels absent in training\n" + code_table(pd.DataFrame({
            "CatBoost": scores(unseen_regions, unseen_regions["catboost"]),
            "Training median": scores(unseen_regions, unseen_regions["median"]),
        }).T.round(3))
    report += (
        "\n### Regional errors by reported label\n" + code_table(regions.round(3))
        + "\n## Limitations\n\n"
        "This split does not measure generalization to later years. The test sample is concentrated in a few "
        "regions, making group-weighted and unseen-region results important alongside overall MAE. "
        "Coordinates and reported elevation can learn broad patterns but do not resolve nearby lighting differences. "
        "The month can encode campaign sampling patterns. Station identities, instrument calibration and per-row "
        "pointing are unavailable. Quantitative uncertainty and Bortle conversion are unvalidated. "
        "The available features support integration testing. Local darkness recommendations require "
        "independent lighting data and separate temporal validation.\n"
    )
    write_report("baseline_evaluation.md", report)
    from .sqm import REPORTS
    if (REPORTS / "viirs_extraction_summary.json").exists():
        import json
        summary = json.loads((REPORTS / "viirs_extraction_summary.json").read_text())
        report += (
            "\n## Supplied local VIIRS finalization\n\n"
            f"The local tile produced {summary['in_tile']} within-tile samples and "
            f"{summary['qc_pass']} coordinate/coverage-screened records. "
            "Enhanced training is blocked by insufficient independent groups and conflicting period metadata. "
            "No enhanced metrics or geographic improvement can be claimed. The original model and frozen split "
            "remain unchanged. See [final status](model1_final_status.md), "
            "[audit](viirs_data_audit.md), and [extraction report](viirs_extraction_report.md).\n"
        )
        write_report("baseline_evaluation.md", report)
    return metrics


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.parse_args()
    try:
        metrics = evaluate_baseline()
    except (OSError, RuntimeError, ValueError, KeyError) as error:
        parser.exit(1, f"Evaluation failed: {error}\n")
    print(metrics.round(4).to_string())
    print("Saved reports/baseline_evaluation.md")


if __name__ == "__main__":
    main()
