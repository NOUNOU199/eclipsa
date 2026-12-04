"""Train and evaluate the retrospective ArcGIS VIIRS CatBoost experiment."""

from datetime import datetime, timezone
import numpy as np
import pandas as pd

from .extract_viirs_arcgis import MODE, PRODUCT, SERVICE, VALUES, load_requests
from .model import GROUP_RADIUS_KM, nearest_distance, scores, write_json
from .sqm import CLEAN_CSV, COORDS, MODELS, PROCESSED, TARGET, UNIT, code_table, csv_fingerprint, write_report
from .train import INPUTS, PARAMETERS, SPLIT_MANIFEST, load_cleaned, load_partitions
from .viirs import sha256_file

MATCHED = PROCESSED / "training_data_with_viirs.csv"
ARTIFACT = MODELS / "catboost_viirs_retrospective.cbm"
METADATA = MODELS / "catboost_viirs_retrospective.json"
FEATURES = [*INPUTS, *VALUES]
VERSION = "0.2.0-viirs-retrospective"


def load_matched_fold():
    original, _ = load_requests()
    matched = pd.read_csv(MATCHED, dtype=str, keep_default_na=False)
    if not matched[original.columns].equals(original):
        raise ValueError("ArcGIS join must preserve every row of the extraction request CSV.")
    if matched["extraction_status"].eq("NOT_RUN").any():
        raise ValueError("Full extraction is required for this experiment.")
    eligible = matched.loc[matched["extraction_status"].eq("SUCCESS")].copy()
    if (not eligible["temporal_mode"].eq(MODE).all()
            or not eligible["source_service"].eq(SERVICE).all()
            or not eligible["source_product"].eq(PRODUCT).all()
            or not eligible["raster_name"].str.contains(r"_vcmslcfg_", case=False).all()):
        raise ValueError("Unsupported ArcGIS provenance.")
    creation = pd.to_datetime(eligible["composite_created_utc"], utc=True, errors="raise")
    end = pd.to_datetime(eligible["raster_end_date_utc"], utc=True, errors="raise")
    if creation.isna().any() or end.isna().any() or (creation <= end).any():
        raise ValueError("Invalid composite dates.")
    for name in [*VALUES, TARGET]:
        eligible[name] = pd.to_numeric(eligible[name], errors="raise")
    if (not np.isfinite(eligible[[*VALUES, TARGET]]).all(axis=None)
            or not eligible["cf_cvg_days"].gt(0).all()):
        raise ValueError("Matched rows must have finite SQM, radiance, and positive coverage.")
    full_train, full_test = load_partitions(load_cleaned())
    parts = []
    columns = ["measurement_id", "request_id", *VALUES, "raster_name", "composite_created_utc", "year_month"]
    for fold in (full_train, full_test):
        part = fold.merge(eligible[columns], on="measurement_id", validate="one_to_one")
        source = eligible.set_index("measurement_id").loc[part["measurement_id"]]
        if (not np.allclose(part[TARGET], source[TARGET], rtol=0, atol=1e-10)
                or not all(np.allclose(part[name], pd.to_numeric(source[name]), rtol=0, atol=1e-10)
                           for name in COORDS)
                or not pd.to_datetime(part["timestamp_utc"], utc=True).dt.strftime("%Y-%m")
                .eq(part["year_month"]).all()):
            raise ValueError("Matched VIIRS observations disagree with the cleaned source.")
        if len(part) < 20 or part["spatial_group"].nunique() < 3:
            raise ValueError("Insufficient independent spatial support after ArcGIS matching.")
        parts.append(part)
    return *parts, matched["extraction_status"].value_counts().to_dict(), len(full_train), len(full_test)


def run():
    from catboost import CatBoostRegressor

    fingerprints = {"arcgis_join_sha256": csv_fingerprint(MATCHED),
                    "cleaned_sha256": csv_fingerprint(CLEAN_CSV),
                    "split_sha256": csv_fingerprint(SPLIT_MANIFEST)}
    train, test, extraction_status, original_train, original_test = load_matched_fold()
    if set(train["spatial_group"]) & set(test["spatial_group"]):
        raise ValueError("Geographic groups overlap.")
    distance = nearest_distance(train[COORDS].drop_duplicates(), test[COORDS])
    if distance.min() <= GROUP_RADIUS_KM:
        raise ValueError("Held-out distance separation is below 20 km.")
    if set(train["request_id"]) & set(test["request_id"]):
        raise ValueError("A satellite request spans both partitions.")

    model = CatBoostRegressor(**PARAMETERS).fit(train[FEATURES], train[TARGET])
    geographic = CatBoostRegressor(**PARAMETERS).fit(train[INPUTS], train[TARGET])
    prediction = model.predict(test[FEATURES])
    comparisons = {
        "VIIRS CatBoost": prediction,
        "Geographic CatBoost": geographic.predict(test[INPUTS]),
        "Training median": np.full(len(test), train[TARGET].median()),
    }
    metrics = {name: scores(test, values) for name, values in comparisons.items()}
    unseen = ~test["reported_region"].isin(train["reported_region"])
    unseen_metrics = {name: scores(test.loc[unseen], values[unseen.to_numpy()])
                      for name, values in comparisons.items()} if unseen.any() else {}
    example = test.iloc[0]
    example_result = {
        "measurement_id": str(example["measurement_id"]), "features": {
            name: float(example[name]) for name in FEATURES},
        "observation_month": example["year_month"], "predicted_sqm": float(prediction[0]),
        "measured_sqm": float(example[TARGET]), "unit": UNIT, "raster_name": example["raster_name"],
        "composite_created_utc": example["composite_created_utc"],
    }
    metadata = {
        "model_version": VERSION, "status": "EXPERIMENTAL", "temporal_mode": MODE,
        "trained_at_utc": datetime.now(timezone.utc).isoformat(), "target": TARGET, "unit": UNIT,
        "feature_names": FEATURES, "hyperparameters": PARAMETERS, "fingerprints": fingerprints,
        "satellite_source": PRODUCT, "source_service": SERVICE, "missing_policy": "exclude unmatched rows",
        "train_rows": len(train), "test_rows": len(test),
        "train_groups": int(train["spatial_group"].nunique()), "test_groups": int(test["spatial_group"].nunique()),
        "min_test_distance_km": float(distance.min()), "test_metrics": metrics,
        "unseen_region_rows": int(unseen.sum()), "unseen_region_metrics": unseen_metrics,
        "held_out_example": example_result,
    }
    if fingerprints != {"arcgis_join_sha256": csv_fingerprint(MATCHED),
                        "cleaned_sha256": csv_fingerprint(CLEAN_CSV),
                        "split_sha256": csv_fingerprint(SPLIT_MANIFEST)}:
        raise RuntimeError("Inputs changed during fitting.")
    temporary = ARTIFACT.with_suffix(".cbm.tmp")
    model.save_model(str(temporary), format="cbm")
    metadata["model_sha256"] = sha256_file(temporary)
    temporary.replace(ARTIFACT)
    write_json(METADATA, metadata)
    residuals = pd.DataFrame(metrics).T
    write_report("viirs_arcgis_model_evaluation.md", (
        "# Model 1 · Retrospective ArcGIS VIIRS CatBoost\n\n"
        f"Version `{VERSION}`. This is a **same-month retrospective experiment**. "
        "Features include coordinates, reported elevation, UTC month, point radiance and cloud-free days. "
        "The preserved geographic split assigns membership before selecting successfully matched rows. "
        "Both CatBoost variants use the same fixed parameters and matched training rows. "
        "All metrics use the same matched test rows.\n\n"
        f"Training: **{len(train)} of {original_train}** rows, {metadata['train_groups']} groups. "
        f"Test: **{len(test)} of {original_test}** rows, {metadata['test_groups']} groups. "
        f"Closest test location to a training point: {distance.min():.1f} km. "
        f"The matched train/test data contains {train['reported_region'].eq('Algeria').sum()} / "
        f"{test['reported_region'].eq('Algeria').sum()} Algerian observations.\n\n"
        "## Held-out scores\n" + code_table(residuals.round(4))
        + "\nMAE and RMSE are in mag/arcsec². Positive bias means the model predicted darker skies. "
        "Group-macro MAE weights each geographic group equally.\n\n"
        f"## Unseen region labels ({int(unseen.sum())} test rows)\n"
        + (code_table(pd.DataFrame(unseen_metrics).T.round(4)) if unseen_metrics else "\nNo observations.\n")
        + "## Extraction coverage by measurement\n" + code_table(pd.Series(extraction_status).to_frame("rows"))
        + f"\n## Example held-out output\n\nMeasurement {example_result['measurement_id']}: "
        f"predicted **{prediction[0]:.3f} mag/arcsec²**, measured **{example[TARGET]:.3f} mag/arcsec²**.\n\n"
        "## Limits\n\nThe match filter can change the evaluated population. Single-year sampling limits "
        "generalization over time and regional accuracy is unevenly supported. The beta service supplies point "
        "pixels. Same-month composites can contain nights after the observation and were created after the "
        "composite period. These results do not validate live predictions, calibrated intervals or Bortle classes.\n"
    ))
    print(residuals.round(4).to_string())
    print(f"Train: {len(train)}. Test: {len(test)}. Held-out groups: {metadata['test_groups']}.")
    print(f"Held-out example {example_result['measurement_id']}: predicted {prediction[0]:.3f}, "
          f"measured {example[TARGET]:.3f} {UNIT}.")


if __name__ == "__main__":
    run()
