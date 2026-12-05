# AstroGaze ML

Model 1 estimates sky brightness from geographic inputs. It is a trained **experimental** CatBoost baseline. Model 2 returns a **rule-based** dew warning. The supplied local VIIRS tile has been audited and sampled; enhanced training is blocked by insufficient spatial support and contradictory period metadata. The LightGBM dew candidate awaits verified field reports.

## Project folders

| Folder | Contents |
| --- | --- |
| `data/raw/` | Original Globe at Night CSV. Add official VIIRS files under `data/raw/viirs/` when available. |
| `data/interim/` | VIIRS coordinate-month extraction requests. |
| `data/processed/` | The canonical cleaned SQM dataset, the frozen train/test split, real prediction inputs and generated CSV predictions. |
| `models/` | CatBoost weights and JSON preprocessing metadata. |
| `src/` | Data preparation, training, evaluation, inference, dew rules and offline VIIRS extraction. |
| `reports/` | Data inspection, cleaning and evaluation results, plus the VIIRS plan. |
| `docs/` | System design, integration contracts, field-observation schema and historical extraction script. |
| `tests/` | Automated checks for data, the split, artifact loading, real predictions, and dew rules. |

## Setup in Windows PowerShell

From the workspace directory that contains `ml-models`, enter the project and activate the existing Python 3.13 environment:

```powershell
Set-Location .\ml-models
& ..\..\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
```

For a fresh checkout without the parent environment, run these commands from `ml-models`:

```powershell
py -3.13 -m venv .venv
& .\.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
```

## Train, evaluate and predict

Run from the `ml-models` root with the environment active.

```powershell
python -m src.finalize_model1
python -m src.evaluate
python -m src.predict --input-csv data/processed/real_prediction_inputs.csv
python -m unittest discover -s tests -v
```

Training uses the real `cleaned_data.csv` and fits CatBoost only on the 1,137 training observations. The frozen `baseline_split.csv` assigns every measurement to exactly one partition and records its spatial group. Evaluation loads the saved model and scores it and the saved training median on the same 284 held-out observations. See [the evaluation report](reports/baseline_evaluation.md) for the results and limitations.

The saved CatBoost artifact is checked against its preprocessing metadata, `EXPERIMENTAL` publication status, `CATBOOST` method, and SQM target/unit. Every prediction must be finite and inside the documented training domain of 7-23 mag/arcsec^2. `predict_darkness` returns `EXPERIMENTAL` for a valid prediction and `INVALID_INPUT`, `INVALID_OUTPUT`, or `UNAVAILABLE` instead of emitting a fabricated brightness. Bortle class, supported Bortle ranges and uncertainty remain null; none are inferred from SQM.

The prediction CSV supplied with the project contains coordinates, date and reported elevation from three held-out observations. The command writes `data/processed/predictions.csv`. For your own CSV, use columns `latitude`, `longitude`, `reported_elevation_m`, `date` in UTC `YYYY-MM-DD` format, and optionally `measurement_id`. For an individual real request, supply its values directly or use `--input request.json`. For example, the command below uses a recorded site:

```powershell
python -m src.predict --latitude 51.150580264675405 --longitude -2.7240178779921664 --reported-elevation-m 5.89 --date 2025-01-01
```

## Dew fallback

```powershell
python -m src.dew
python -m src.dew --input weather.json
```

With no weather inputs, the response is `UNKNOWN`. Supply `temperature_c`, `dew_point_c`, and `relative_humidity_pct` in your JSON. You can also pass `--temperature-c`, `--dew-point-c`, and `--relative-humidity-pct`. For a labelled demonstration, use `python -m src.dew --demo`. Brightness also supports `--demo`. Neither demo runs training or evaluation.

## Data preparation and integration

The [ArcGIS VIIRS pilot report](reports/viirs_arcgis_extraction_report.md) records the
retrospective point extraction. To reproduce the January pilot:

```powershell
python -m src.extract_viirs_arcgis --month 2025-01 --limit 5
```

Limited runs save `_pilot.csv` outputs. The join keeps every original measurement and
labels rows outside the pilot `NOT_RUN`. Only coordinates and the raster selection
are sent to the beta ImageServer.

To reproduce the retrospective VIIRS experiment:

```powershell
python -m src.extract_viirs_arcgis
python -m src.train_viirs_arcgis
```

The extraction writes CSVs and a report even if catalog or sampling failures cause a
nonzero exit. The training module fits on verified matches and uses the frozen
geographic holdout. Its artifacts and [evaluation](reports/viirs_arcgis_model_evaluation.md)
are separate from the geographic baseline. The same-month composite is retrospective
and the existing live predictor continues to use its original geographic artifact.

```powershell
python -m src.prepare inspect
python -m src.prepare clean --output data/interim/regenerated_cleaned.csv
```

The preparation commands reproduce the inspection and cleaning reports, audit and plots. The clean command produces a separate CSV and protects the canonical cleaned input. See the [integration contracts](docs/integration.md) for application calls, JSON examples and local VIIRS extraction. Use the [dew field-observation schema](docs/dew_field_observation.schema.json) to collect outcome labels.

Globe at Night provides the campaign data under CC BY 4.0. When sharing derived data, credit the source, link to the license and indicate the changes. [Campaign data](https://globeatnight.org/maps-data/) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)

## Supplied local VIIRS finalization

The complete [audit](reports/viirs_data_audit.md), [extraction report](reports/viirs_extraction_report.md), executed [notebook](notebooks/05_viirs_integration.ipynb), and [final status](reports/model1_final_status.md) document the local inputs. The TIFFs were found in the workspace root, not `model1/`. Checksummed copies are under `data/raw/viirs/supplied_2025_period_unverified/{avg_rade9h,cf_cvg,cvg}/`.

All 1,421 SQM records remain in `sqm_viirs_candidate.csv`. 26 have raster samples; 1,395 are outside the tile. Excluding 21 suspect (0,0) locations and one coordinate/region mismatch leaves four records passing coordinate and coverage screens. These comprise three training records in one geographic group and one test record in one group. This cannot support an enhanced training comparison.

Although every SQM record is from 2025, the TIFF filenames' annual range conflicts with January source directories and February 2025 creation tags. Temporal compatibility is unverified. No `catboost_viirs.cbm/json` is created. The historical ArcGIS retrospective artifact is separate and is not promoted by this work. The original baseline remains experimental, with unchanged artifact and `DarknessEstimate` contract.

Run the following commands from PowerShell. The audit is fully offline and scans all pixels; the notebook repeats it. `src.finalize_model1` performs a genuine refit on the frozen training fold and verifies identical held-out predictions without saving over the original model. `src.train` is the legacy artifact-replacing command; use the preservation-safe finalization command for this workflow.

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
