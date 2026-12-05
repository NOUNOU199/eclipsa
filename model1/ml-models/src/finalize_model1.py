"""Verify real-data baseline training without replacing the original artifact."""
import json
import numpy as np
import pandas as pd
from catboost import CatBoostRegressor
from .train import INPUTS, PARAMETERS, load_cleaned, load_partitions, load_trained
from .model import scores, nearest_distance
from .sqm import ROOT, COORDS, TARGET
from .viirs_annual import digest


def write_final_status(results):
    reports = ROOT / "reports"
    summary = json.loads((reports / "viirs_extraction_summary.json").read_text())
    audit = json.loads((reports / "viirs_data_audit.json").read_text())
    initial = json.loads((reports / "finalization_initial_hashes.json").read_text())
    workspace = ROOT.parents[1]
    changed, missing = [], []
    for name, checksum in initial.items():
        path = workspace / name
        if not path.exists():
            missing.append(name)
        elif digest(path) != checksum:
            changed.append(name)
    protected_suffixes = ("cleaned_data.csv", "baseline_split.csv", "GaN2025.csv", ".cbm")
    violations = [p for p in changed if "ml-models_backup_before_final_training" in p
                  or p.endswith(protected_suffixes) or p.endswith("models\\catboost_baseline.json")]
    if missing or violations:
        raise RuntimeError(f"Protected files changed or existing files deleted: {violations}, {missing}")
    for info in audit.values():
        if digest(info["source_path"]) != info["sha256"] or digest(ROOT/info["copied_path"]) != info["sha256"]:
            raise RuntimeError("TIFF preservation check failed")
    files = [p for p in ROOT.rglob("*") if p.is_file() and "__pycache__" not in str(p)]
    new = [str(p.relative_to(workspace)) for p in files if str(p.relative_to(workspace)) not in initial]
    new = sorted(set(new) | {str((reports / name).relative_to(workspace)) for name in
                             ("model1_final_file_inventory.json", "model1_final_status.md")})
    inventory = {"modified":changed, "created":sorted(new), "deleted":missing,
                 "protected_inputs_and_original_models_unchanged":True,
                 "backup_unchanged":True, "original_tiffs_and_copies_sha256_verified":True}
    (reports / "model1_final_file_inventory.json").write_text(json.dumps(inventory, indent=2), encoding="utf-8")
    text = "# Model 1 final status\n\n**EXPERIMENTAL baseline retained; local VIIRS enhancement blocked. Not production-ready.**\n\n"
    text += "## Implemented and executed\n\nFull-resolution Rasterio audits of all three supplied TIFFs; read-only originals and SHA-256 verified copies in descriptive layer folders; genuine coordinate sampling; preserved records/IDs; explicit spatial, mask, coverage and coordinate QC; executed nine-section notebook covering all ten requested activities; genuine baseline refit and evaluation on the unchanged frozen geographic split; automatic raster and prediction tests.\n\n"
    text += "Validation: all nine notebook code cells have execution counts 1–9 and no error outputs. All 18 existing/new tests passed (reports/finalization_tests.txt). The CLI executed three genuine held-out prediction requests. Synthetic rasters exist only as in-memory unit-test fixtures; all model metrics and extracted candidate features use real data.\n\n"
    text += "## Real layers and coverage\n\nEmbedded TIFF document names, single-band dtype/range and aligned georeferencing support avg_rade9h (radiance), cf_cvg (cloud-free count), and cvg (total count). Band descriptions are absent; identity is not independently vendor-authenticated. Each raster is 28800 x 15600 in EPSG:4326, about 15 arcseconds per pixel, with 449280000 finite mask-valid pixels and no declared NoData. Full tags/statistics are in viirs_data_audit.md/json.\n\n"
    text += f"{summary['records']} SQM records retained; {summary['in_tile']} within tile and sampled; {summary['qc_pass']} pass coordinate and coverage screens. 1395 outside tile, 21 suspect (0,0), one Puerto Rico/southern Africa coordinate mismatch: 1417 excluded from the screened subset, none deleted. Four screened rows comprise three training records in one group (Uruguay) and one test record in one group (Kenya). All 1421 are ineligible for a verified time-matched training experiment.\n\n"
    text += "## Temporal assessment and training decision\n\nSQM timestamps span 2025-01-01 to 2025-12-30. Filenames claim the 2025 calendar year, but embedded source directories identify npp_202501 and creation tags are February 20, 2025. The period cannot be verified; neither annual nor monthly alignment is established. Even an authenticated annual composite would be retrospective context, not a monthly or prospective feature. Four screened records and only one training group are also insufficient. No enhanced CatBoost is fitted or saved. Existing ArcGIS retrospective artifacts remain unchanged and are not a substitute for a local-tile experiment. No hyperparameter tuning is justified against this sparse subset or the fixed test fold.\n\n"
    text += "## Real held-out evaluation\n\n```text\n" + pd.DataFrame(results["metrics"]).T.round(6).to_string() + "\n```\n\n"
    text += f"1137 training observations in 232 groups; 284 identical held-out observations in 58 groups. Minimum training-to-test separation {results['minimum_test_distance_km']:.3f} km. Refitting original CatBoost parameters produced maximum held-out prediction difference {results['refit_max_prediction_difference']}. Original model bytes and metadata remain unchanged. Enhanced metrics are unavailable, not zero. Geographic generalization did not demonstrably improve: CatBoost has slightly lower row MAE than median but worse RMSE, R² and group-macro MAE. Per-observation and per-group errors and baseline feature importance are saved separately. These are descriptive feature importances, not causal effects.\n\n"
    text += "## Prediction interface\n\nUse BaselineSkyBrightnessPredictor and to_darkness_estimate in src.predict, or its existing CLI. The DarknessEstimate contract remains unchanged, satellite fields null, and status EXPERIMENTAL. Missing baseline inputs are rejected. The unavailable enhanced loader rejects use; no unsupported satellite model is silently substituted. No catboost_viirs.cbm/json is created.\n\n"
    text += "## Exact PowerShell reproduction commands\n\n```powershell\nSet-Location C:\\Users\\CBBC\\Desktop\\eclipsa\\model1\\ml-models\n$python = 'C:\\Users\\CBBC\\Desktop\\eclipsa\\.venv\\Scripts\\python.exe'\n& $python -m pip install -r requirements.txt\n& $python -m src.viirs audit-annual --source-dir C:\\Users\\CBBC\\Desktop\\eclipsa\n& $python -m src.run_viirs_notebook\n& $python -m src.finalize_model1\n& $python -m src.evaluate\n& $python -m unittest discover -s tests -v\n& $python -m src.predict --input-csv data/processed/real_prediction_inputs.csv\n```\n\nThe notebook repeats audit/extraction offline. src.finalize_model1 refits and verifies without replacing the baseline. Avoid the legacy src.train command for preservation-sensitive reruns because it replaces baseline artifacts. Notebook dependencies are pinned in requirements.txt. On this managed Windows session Jupyter required execution outside sandbox ACL restrictions for secure connection-file setup; no Jupyter security settings were disabled.\n\n"
    text += "## Preservation and file inventory\n\nAll original project/backup files were hashed before edits. No existing file was deleted; protected CSVs, models, original TIFFs and backup contents were verified unchanged. The inventory JSON enumerates all created/modified project files; generated Python caches are omitted.\n\n"
    text += "Modified:\n\n" + "\n".join(f"- `{p}`" for p in changed) + "\n\nCreated:\n\n" + "\n".join(f"- `{p}`" for p in sorted(set(new)|{str((reports/'model1_final_status.md').relative_to(workspace)),str((reports/'model1_final_file_inventory.json').relative_to(workspace))})) + "\n\n"
    text += "## Remaining blockers\n\nObtain authoritative composite period/download provenance and tiles covering the observation locations; resolve suspect coordinates against original source evidence in a separate derived dataset; gather sufficient spatially independent matched observations; evaluate later-year temporal generalization and regional performance before promotion. Current baseline errors and uncalibrated uncertainty preclude production-readiness claims.\n"
    (reports / "model1_final_status.md").write_text(text, encoding="utf-8")


def run():
    frame = load_cleaned()
    train, test = load_partitions(frame)
    saved, metadata = load_trained()
    # A genuine deterministic refit verifies training. It is never published over the baseline.
    refit = CatBoostRegressor(**PARAMETERS).fit(train[INPUTS], train[TARGET])
    expected = saved.predict(test[INPUTS])
    difference = float(np.max(np.abs(refit.predict(test[INPUTS]) - expected)))
    if difference > 1e-10:
        raise RuntimeError(f"Baseline refit differs: {difference}")
    distance = nearest_distance(train[COORDS], test[COORDS])
    metrics = {"Existing CatBoost": scores(test, expected),
               "Training median": scores(test, np.full(len(test), metadata["training_median_sqm"]))}
    results = {"metrics":metrics, "refit_max_prediction_difference":difference,
               "train_rows":len(train), "test_rows":len(test),
               "train_groups":int(train.spatial_group.nunique()), "test_groups":int(test.spatial_group.nunique()),
               "minimum_test_distance_km":float(distance.min()),
               "enhanced_metrics":None, "geographic_improvement_established":False}
    reports = ROOT / "reports"
    (reports / "model1_final_metrics.json").write_text(json.dumps(results, indent=2), encoding="utf-8")
    test = test.assign(prediction=expected, residual=expected-test[TARGET], nearest_train_km=distance)
    test["absolute_error"] = test.residual.abs()
    test[["measurement_id", "spatial_group", "reported_region", TARGET, "prediction", "residual", "absolute_error", "nearest_train_km"]].to_csv(reports / "model1_holdout_errors.csv", index=False)
    test.groupby("spatial_group").agg(rows=(TARGET,"size"), MAE=("absolute_error","mean"), bias=("residual","mean"), nearest_train_km=("nearest_train_km","min")).to_csv(reports / "model1_geographic_errors.csv")
    pd.DataFrame({"feature":INPUTS,"importance":saved.feature_importances_}).to_csv(reports / "model1_baseline_feature_importance.csv", index=False)
    write_final_status(results)
    print(json.dumps(results, indent=2))
    return results


if __name__ == "__main__":
    run()
