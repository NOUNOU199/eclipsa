# AstroGaze ML

Model 1 estimates sky brightness from geographic inputs. It is a trained **experimental** CatBoost baseline. Model 2 returns a **rule-based** dew warning. The optional VIIRS enhancement still needs local EOG GeoTIFFs, and the LightGBM dew candidate awaits verified field reports.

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
& ..\.venv\Scripts\Activate.ps1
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
python -m src.train
python -m src.evaluate
python -m src.predict --input-csv data/processed/real_prediction_inputs.csv
python -m unittest discover -s tests -v
```

Training uses the real `cleaned_data.csv` and fits CatBoost only on the 1,137 training observations. The frozen `baseline_split.csv` assigns every measurement to exactly one partition and records its spatial group. Evaluation loads the saved model and scores it and the saved training median on the same 284 held-out observations. See [the evaluation report](reports/baseline_evaluation.md) for the results and limitations.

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
