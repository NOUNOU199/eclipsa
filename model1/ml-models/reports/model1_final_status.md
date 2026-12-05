# Model 1 final status

**EXPERIMENTAL baseline retained; local VIIRS enhancement blocked. Not production-ready.**

## Implemented and executed

Full-resolution Rasterio audits of all three supplied TIFFs; read-only originals and SHA-256 verified copies in descriptive layer folders; genuine coordinate sampling; preserved records/IDs; explicit spatial, mask, coverage and coordinate QC; executed nine-section notebook covering all ten requested activities; genuine baseline refit and evaluation on the unchanged frozen geographic split; automatic raster and prediction tests.

Validation: all nine notebook code cells have execution counts 1–9 and no error outputs. All 18 existing/new tests passed (reports/finalization_tests.txt). The CLI executed three genuine held-out prediction requests. Synthetic rasters exist only as in-memory unit-test fixtures; all model metrics and extracted candidate features use real data.

## Real layers and coverage

Embedded TIFF document names, single-band dtype/range and aligned georeferencing support avg_rade9h (radiance), cf_cvg (cloud-free count), and cvg (total count). Band descriptions are absent; identity is not independently vendor-authenticated. Each raster is 28800 x 15600 in EPSG:4326, about 15 arcseconds per pixel, with 449280000 finite mask-valid pixels and no declared NoData. Full tags/statistics are in viirs_data_audit.md/json.

1421 SQM records retained; 26 within tile and sampled; 4 pass coordinate and coverage screens. 1395 outside tile, 21 suspect (0,0), one Puerto Rico/southern Africa coordinate mismatch: 1417 excluded from the screened subset, none deleted. Four screened rows comprise three training records in one group (Uruguay) and one test record in one group (Kenya). All 1421 are ineligible for a verified time-matched training experiment.

## Temporal assessment and training decision

SQM timestamps span 2025-01-01 to 2025-12-30. Filenames claim the 2025 calendar year, but embedded source directories identify npp_202501 and creation tags are February 20, 2025. The period cannot be verified; neither annual nor monthly alignment is established. Even an authenticated annual composite would be retrospective context, not a monthly or prospective feature. Four screened records and only one training group are also insufficient. No enhanced CatBoost is fitted or saved. Existing ArcGIS retrospective artifacts remain unchanged and are not a substitute for a local-tile experiment. No hyperparameter tuning is justified against this sparse subset or the fixed test fold.

## Real held-out evaluation

```text
                        MAE      RMSE        R2      bias  group_macro_MAE
Existing CatBoost  1.031988  1.822098 -0.241921  0.293785         1.632815
Training median    1.062640  1.640078 -0.006189  0.128631         1.610685
```

1137 training observations in 232 groups; 284 identical held-out observations in 58 groups. Minimum training-to-test separation 22.288 km. Refitting original CatBoost parameters produced maximum held-out prediction difference 0.0. Original model bytes and metadata remain unchanged. Enhanced metrics are unavailable, not zero. Geographic generalization did not demonstrably improve: CatBoost has slightly lower row MAE than median but worse RMSE, R² and group-macro MAE. Per-observation and per-group errors and baseline feature importance are saved separately. These are descriptive feature importances, not causal effects.

## Prediction interface

Use BaselineSkyBrightnessPredictor and to_darkness_estimate in src.predict, or its existing CLI. The DarknessEstimate contract remains unchanged, satellite fields null, and status EXPERIMENTAL. Missing baseline inputs are rejected. The unavailable enhanced loader rejects use; no unsupported satellite model is silently substituted. No catboost_viirs.cbm/json is created.

## Exact PowerShell reproduction commands

```powershell
Set-Location C:\Users\CBBC\Desktop\eclipsa\model1\ml-models
$python = 'C:\Users\CBBC\Desktop\eclipsa\.venv\Scripts\python.exe'
& $python -m pip install -r requirements.txt
& $python -m src.viirs audit-annual --source-dir C:\Users\CBBC\Desktop\eclipsa
& $python -m src.run_viirs_notebook
& $python -m src.finalize_model1
& $python -m src.evaluate
& $python -m unittest discover -s tests -v
& $python -m src.predict --input-csv data/processed/real_prediction_inputs.csv
```

The notebook repeats audit/extraction offline. src.finalize_model1 refits and verifies without replacing the baseline. Avoid the legacy src.train command for preservation-sensitive reruns because it replaces baseline artifacts. Notebook dependencies are pinned in requirements.txt. On this managed Windows session Jupyter required execution outside sandbox ACL restrictions for secure connection-file setup; no Jupyter security settings were disabled.

## Preservation and file inventory

All original project/backup files were hashed before edits. No existing file was deleted; protected CSVs, models, original TIFFs and backup contents were verified unchanged. The inventory JSON enumerates all created/modified project files; generated Python caches are omitted.

Modified:

- `model1\ml-models\README.md`
- `model1\ml-models\requirements.txt`
- `model1\ml-models\docs\integration.md`
- `model1\ml-models\reports\baseline_evaluation.md`
- `model1\ml-models\src\evaluate.py`
- `model1\ml-models\src\viirs.py`
- `model1\ml-models\data\processed\predictions.csv`

Created:

- `model1\ml-models\data\processed\sqm_viirs_candidate.csv`
- `model1\ml-models\data\raw\viirs\supplied_2025_period_unverified\avg_rade9h\SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.avg_rade9h.tif`
- `model1\ml-models\data\raw\viirs\supplied_2025_period_unverified\cf_cvg\SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.cf_cvg.tif`
- `model1\ml-models\data\raw\viirs\supplied_2025_period_unverified\cvg\SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v10_c202502181200.cvg.tif`
- `model1\ml-models\notebooks\05_viirs_integration.ipynb`
- `model1\ml-models\reports\finalization_initial_hashes.json`
- `model1\ml-models\reports\finalization_tests.txt`
- `model1\ml-models\reports\model1_baseline_feature_importance.csv`
- `model1\ml-models\reports\model1_final_file_inventory.json`
- `model1\ml-models\reports\model1_final_metrics.json`
- `model1\ml-models\reports\model1_final_status.md`
- `model1\ml-models\reports\model1_geographic_errors.csv`
- `model1\ml-models\reports\model1_holdout_errors.csv`
- `model1\ml-models\reports\viirs_data_audit.json`
- `model1\ml-models\reports\viirs_data_audit.md`
- `model1\ml-models\reports\viirs_extraction_report.md`
- `model1\ml-models\reports\viirs_extraction_summary.json`
- `model1\ml-models\src\finalize_model1.py`
- `model1\ml-models\src\run_viirs_notebook.py`
- `model1\ml-models\src\viirs_annual.py`
- `model1\ml-models\tests\test_viirs.py`

## Remaining blockers

Obtain authoritative composite period/download provenance and tiles covering the observation locations; resolve suspect coordinates against original source evidence in a separate derived dataset; gather sufficient spatially independent matched observations; evaluate later-year temporal generalization and regional performance before promotion. Current baseline errors and uncalibrated uncertainty preclude production-readiness claims.
