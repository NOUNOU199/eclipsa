# AstroGaze model integration

| Component | Current evidence | Integration use |
| --- | --- | --- |
| Model 1 CatBoost `0.1.0-baseline` | Trained and tested on real SQM readings with a geographic holdout. Experimental. | Exercise the M3 contract in staging. Keep the system's dated darkness map as the user-facing estimate where applicable. |
| Local VIIRS VNL V1 extractor | Supplied TIFFs audited and sampled. Four records pass coordinate/coverage screens; period provenance is contradictory. | Offline candidate only. Enhanced training blocked; geographic baseline remains experimental. |
| Model 2 `1.0.0-rule` | Deterministic weather snapshot rule with tested input and output behavior. | M2 can expose a `RULE_BASED` warning with source and valid time. |
| Model 2 LightGBM | Field-report schema and gated offline training pipeline. Awaits verified labels. | Keep collecting evidence. |

The project uses the existing AstroGaze domain boundary. M3 returns a `DarknessEstimate` for the site and M2 can attach its dew warning to the existing weather snapshot. M7 and M8 consume the resulting domain records. The system design document and its diagrams were preserved.

## Model 1 · Sky brightness

Use `BaselineSkyBrightnessPredictor().predict(request)` from `src.predict`. Instantiate the predictor once per service process to load the weights and check the SHA-256 and feature order against the metadata. Use `to_darkness_estimate(prediction, estimate_id=...)` for the domain payload. The single-request CLI returns both under `prediction` and `darknessEstimate`.

| Required input | Type and meaning |
| --- | --- |
| `latitude`, `longitude` | Finite WGS84 coordinate numbers in decimal degrees. |
| `reported_elevation_m` | Finite site elevation in metres, from −500 through 9,000. Use a known elevation. |
| `date` | UTC calendar date in `YYYY-MM-DD`. The model uses its calendar month. |

Send exactly these four fields. Missing or invalid values raise `ValueError` or `TypeError`. The model uses no default elevation, date or coordinate. Treat missing or unavailable artifacts as a service error. Apply the app's existing dated-map fallback before showing an estimate to users.

The response contains brightness and units, UTC prediction timestamp, provenance (model version and hash, source, requested date, training time and data reference date), and geographical coverage. `DarknessEstimate.referenceDate` is the last training observation date. Satellite provenance and satellite coverage are null for this model. The geographic distance compares the request to the training sites. The distance flag uses the held-out distance distribution and should be treated as a descriptive indicator. Bortle values and uncertainty are unknown.

Real held-out request, measurement `327647`:

```json
{
  "latitude": 51.150580264675405,
  "longitude": -2.7240178779921664,
  "reported_elevation_m": 5.89,
  "date": "2025-01-01"
}
```

Selected response fields from the held-out example. Timestamps and generated IDs are assigned at execution. The actual SQM was 20.27 mag/arcsec².

```json
{
  "prediction": {
    "brightness": 19.451706729939485,
    "unit": "mag/arcsec²",
    "viewing_direction": "zenith",
    "status": "EXPERIMENTAL",
    "prediction_timestamp_utc": "2026-12-04T16:32:39.055673+00:00",
    "provenance": {
      "model_version": "0.1.0-baseline",
      "requested_date_utc": "2025-01-01",
      "reference_date": "2025-12-30",
      "satellite_source": null,
      "satellite_reference_date": null
    }
  },
  "darknessEstimate": {
    "id": "4ca60f3c-a9b0-4bb1-a866-cf2ce3be4c32",
    "estimatedBortle": null,
    "source": "Globe at Night annual campaign, GaN2025.csv reported SQM + AstroGaze geographic SQM baseline",
    "referenceDate": "2025-12-30",
    "method": "CatBoost 0.1.0-baseline",
    "viewingDirection": "zenith",
    "supportedBortleRange": null,
    "brightnessWithUnits": {"value": 19.451706729939485, "unit": "mag/arcsec²"},
    "uncertainty": null,
    "coverage": {
      "nearestTrainingLocationKm": 49.54127582976204,
      "heldOutDistanceP90Km": 182.36461695973935,
      "withinHeldOutDistanceP90": true,
      "satelliteCoverage": null
    }
  }
}
```

From `ml-models`, run `python -m src.predict --input-csv data/processed/real_prediction_inputs.csv` for batch predictions, or `python -m src.predict --input request.json` for a single JSON request. The optional CSV `measurement_id` is returned for traceability and is excluded from model inputs. The default CSV output is `data/processed/predictions.csv`. `python -m src.predict --demo` prints a labelled example. Exact SQM differences between nearby locations require evidence about local lighting. The baseline underperforms the median on RMSE and on the subset with unseen region labels. The evaluation is from a single campaign and includes only one Algerian record. [Model 1 evaluation](../reports/baseline_evaluation.md)

## Model 2 · DewRiskEstimate

Use `estimate_dew_risk(request)` from `src.dew` or run `python -m src.dew --input request.json`. The weather contract requires `temperature_c`, `dew_point_c`, and `relative_humidity_pct` for a concrete risk level. Temperatures are in degrees Celsius and humidity is on a 0–100 scale. The optional strings `weather_source`, `valid_at_utc`, and `forecast_issued_at_utc` identify the weather snapshot. Timestamps require an explicit timezone offset and are returned in UTC.

```json
{
  "temperature_c": 9.0,
  "dew_point_c": 7.5,
  "relative_humidity_pct": 90.0,
  "weather_source": "integration example forecast",
  "valid_at_utc": "2026-12-04T21:00:00Z",
  "forecast_issued_at_utc": "2026-12-04T18:00:00Z"
}
```

Example response for this illustrative input:

```json
{
  "risk": "HIGH",
  "method": "RULE_BASED",
  "model_version": "1.0.0-rule",
  "prediction_timestamp_utc": "2026-12-04T16:32:39.681107+00:00",
  "valid_at_utc": "2026-12-04T21:00:00+00:00",
  "forecast_issued_at_utc": "2026-12-04T18:00:00+00:00",
  "weather_source": "integration example forecast",
  "dew_point_spread_c": 1.5,
  "probability": null,
  "reason_codes": ["SPREAD_AT_MOST_2C"]
}
```

The ordered rules use air temperature minus dew point. High is a spread ≤2 °C, or ≤4 °C with humidity ≥90%. Moderate is a remaining spread ≤5 °C or humidity ≥85%. Low covers the remaining complete requests. Missing or out-of-range weather and dew point more than 0.5 °C above air temperature return `UNKNOWN` with reason codes. Small negative spreads within the rounding tolerance are treated as zero. Unavailable risk and low risk require distinct UI states. Invalid JSON, extra fields or invalid/reversed timestamps are request errors. Estimated probability stays null. These thresholds are uncalibrated and the ambient snapshot cannot measure the temperature of the optical surface or the effect of a dew heater. [Physical dew formation](https://weather.metoffice.gov.uk/learn-about/weather/types-of-weather/temperature/dew)

### Field reports and future LightGBM candidate

Use [dew_field_observation.schema.json](dew_field_observation.schema.json) for collection. Record the 30-minute window, trip/site/equipment IDs, protection, pre-window optic state, direct observation, timestamped weather available at prediction time, and `YES`, `NO` or `UNKNOWN` for new dew on the optics. Record when a verified positive event occurred. An explicit verified negative requires the full window to have been observed. The report review workflow sets `verification_status` independently of the weather estimate. Service activity, an unobserved window and skipped reports supply no label. Processing for training requires explicit approval.

`python -m src.dew_training --reports path/to/reports.jsonl` checks the schema, label eligibility and chronological unseen-site/trip split. The training portion excludes overlapping windows at the date cutoff. The split gate requires at least 60 eligible reports, at least two sites in each split, and at least 10 positives and 10 negatives in training and five of each in test. Only after the gate passes, install LightGBM and add `--fit` to fit an **experimental** candidate. It compares precision, recall and false alarms with the rule's high-risk threshold and records average precision and Brier score. The integration entry point remains the rule. [LightGBM classifier interface](https://lightgbm.readthedocs.io/en/stable/pythonapi/lightgbm.LGBMClassifier.html)

## Local enhancement · Official EOG VIIRS GeoTIFFs

Download monthly VNL V1 `vcm`/ `vcmcfg` pairs of `avg_rade9h` (or `avg_rade9`) and `cf_cvg` from EOG and unpack the GeoTIFFs locally. Preserve original filenames. The extractor accepts matching tiles or global rasters with the official 15 arc-second EPSG:4326 grid. Use `--product VCMSLCFG` separately for the stray-light corrected `vcmsl` variant. [EOG downloads, filename conventions and attribution](https://eogdata.mines.edu/products/vnl/index.html#monthly)

Create a local CSV manifest with the header `year_month,product,radiance_path,coverage_path`. Add one row per tile pair with a `YYYY-MM` satellite reference month, the selected product name and both paths. Relative paths resolve against the manifest directory. From `ml-models`, run:

```powershell
python -m src.viirs --manifest .\data\raw\viirs\eog_manifest.csv
```

By default, the script reads the existing interim request CSV and writes `data/processed/viirs_local_features.csv`. It samples each shared `request_id` once and preserves the measurement ID list for the local join. The reference lag defaults to three calendar months and `--lag 0` enables retrospective same-month sampling. A month without files retains the relevant rows with `no_local_month`. A geographically unmatched request reports `no_local_tile`. Supplied paths, tile grids, dates and file pairs are validated before sampling. The script reads windows only, stitches adjacent tile coverage and avoids counting overlapping pixels twice. Arithmetic buffer means include source pixel centers within 1, 5 and 10 km on a sphere.

Local point coverage, supported radiance, buffer coverage means, valid pixel counts, source file names and collection provenance are included. The source masks and the positive cloud-free count gate preserve missing radiance as null. An observed zero count is distinct from a masked coverage pixel. These local outputs preserve their own EOG provenance and are ready for a later join and validation, with no claim of numerical equivalence to other raster distributions. No official GeoTIFF pairs were present in this workspace during this run.

## Supplied local VIIRS finalization

The complete [audit](../reports/viirs_data_audit.md), [extraction report](../reports/viirs_extraction_report.md), executed [notebook](../notebooks/05_viirs_integration.ipynb), and [final status](../reports/model1_final_status.md) document the local inputs. The TIFFs were found in the workspace root, not `model1/`. Checksummed copies are under `data/raw/viirs/supplied_2025_period_unverified/{avg_rade9h,cf_cvg,cvg}/`.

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
