# AstroGaze Model 2

Offline telescope dew-risk development. Run the training notebook to inspect current eligibility and evaluation status. The existing weather candidate contains 3,588 rows with no verified telescope outcomes. Training requires collected field observations.

## Operational hourly conditions MVP

`src.conditions` accepts actual supplied hourly weather values and returns deterministic assessments marked `RULE_BASED`. It works independently of the supervised model artifacts. Each hourly record has separate cloud, precipitation, air-temperature, humidity, dew-gap and wind risks, explanations, effective thresholds and data-quality information.

From the project directory, assess a JSON file containing one object or an array of hourly objects.

```powershell
..\.venv\Scripts\python.exe -m src.conditions --input path\to\hourly_weather.json
..\.venv\Scripts\python.exe -m src.conditions --input path\to\hourly_weather.json --config path\to\thresholds.json
..\.venv\Scripts\python.exe -m unittest discover -s tests -v
```

The following demonstration values illustrate the input contract. Replace them with the weather provider's actual values. The command reads this example through standard input.

```powershell
@'
{
  "timestamp_utc": "2026-12-04T20:00:00Z",
  "weather_source": "replace with actual provider",
  "temp_c": 12,
  "dew_point_c": 3,
  "humidity_pct": 55,
  "wind_speed_kmh": 6,
  "cloud_cover_pct": 10,
  "precipitation_mm_1h": 0
}
'@ | ..\.venv\Scripts\python.exe -m src.conditions
```

The response includes these fields. This excerpt omits five similarly structured risk objects and the effective thresholds for readability.

```json
{
  "method": "RULE_BASED",
  "rule_version": "1.0.0",
  "timestamp_utc": "2026-12-04T20:00:00+00:00",
  "weather_source": "replace with actual provider",
  "overall_suitability": "FAVORABLE",
  "explanation": "All supplied weather inputs meet the configured LOW-risk criteria.",
  "risks": {
    "dew": {
      "risk": "LOW",
      "value": 9,
      "unit": "°C",
      "explanation": "Air-temperature minus dew-point gap is 9 °C; HIGH at or below 2, MODERATE through 5. Optical surface temperature is unmeasured."
    }
  },
  "data_quality": {
    "status": "COMPLETE",
    "missing_fields": [],
    "invalid_fields": [],
    "warnings": ["Source accuracy, freshness, forecasts and within-hour changes are unverified."]
  }
}
```

All seven inputs (timestamp and six weather measurements) are essential. Supply explicit timezone offsets. `precipitation_mm_1h` means the precipitation accumulation in the hour starting at the timestamp. Map the provider's period convention explicitly, including liquid equivalent for snow. Probability of precipitation has different units and cannot substitute for this amount. Assessment does not guarantee dry conditions throughout the hour. Arrays are assessed independently and retain input order.

Missing/null fields, strings in numeric fields, booleans, infinities, out-of-range values, naive timestamps and dew point above air temperature produce quality flags and UNKNOWN overall suitability. Individual available risk assessments remain visible, including known adverse conditions. A missing weather source produces a provenance warning. COMPLETE means all essential values passed the basic checks, with provenance and freshness still unverified. The MVP does not fetch weather or infer zero precipitation. The existing weather CSV lacks precipitation, so using it without additional measurements produces UNKNOWN.

| Factor | Default rules |
| --- | --- |
| Cloud cover | LOW ≤25%, MODERATE >25% and <70%, HIGH ≥70% |
| Precipitation | LOW =0 mm/hour, MODERATE >0 and <0.5, HIGH ≥0.5 |
| Relative humidity | LOW ≤85%, MODERATE >85% and <95%, HIGH ≥95% |
| Wind speed | LOW ≤15 km/h, MODERATE >15 and <30, HIGH ≥30 |
| Air temperature | LOW 0–30 °C inclusive, MODERATE between −10 and 0 or 30 and 40, HIGH ≤−10 or ≥40 |
| Temperature minus dew point | HIGH ≤2 °C, MODERATE >2 and ≤5, LOW >5 |

With complete valid inputs, any HIGH yields UNFAVORABLE, otherwise any MODERATE yields MARGINAL, otherwise FAVORABLE. Any essential missing/invalid field yields UNKNOWN even when another risk is HIGH. Preserve individual warnings when deciding whether to observe.

Configuration is a JSON object with any subset of the following defaults. The response records the effective values. Overrides require finite numeric values, strictly increasing bounds and plausible ranges. Unsupported names fail explicitly.

```json
{
  "cloud_cover_pct": [25, 70],
  "precipitation_mm_1h": [0, 0.5],
  "humidity_pct": [85, 95],
  "wind_speed_kmh": [15, 30],
  "dew_point_depression_c": [2, 5],
  "temperature_c": [-10, 0, 30, 40]
}
```

These are configurable MVP policy thresholds selected for qualitative planning. They have no telescope outcome calibration or measured accuracy. Rain/snow can wet equipment, clouds obstruct targets, wind affects stability, and temperature tolerance depends on the instrument and observer. Even trace precipitation can be unacceptable for exposed equipment. The MODERATE precipitation band requires caution. Adjust thresholds to equipment specifications and local operating procedures.

Small dew-point depression describes air near saturation. Optical surfaces can cool below the air temperature, so even a LOW dew risk cannot guarantee dry optics. Wind, cloud, shielding and heater state affect surface cooling. The present rules do not estimate optical temperature or an event probability. The physical motivation is described by the National Weather Service. [Dew and frost development](https://www.weather.gov/source/zhu/ZHU_Training_Page/fog_stuff/Dew_Frost/Dew_Frost.htm)

Overall suitability covers these weather factors only. Darkness, seeing, transparency, lightning, gusts and local obstructions require additional information. This hourly assessment does not produce the supervised `dew_within_next_30m` target.

## Environment and execution

Open PowerShell in `C:\Users\CBBC\Desktop\eclipsa\model2-dew-risk`.

```powershell
..\.venv\Scripts\python.exe -m pip install -r requirements.txt
..\.venv\Scripts\python.exe -m unittest discover -s tests -v
..\.venv\Scripts\python.exe -m jupyter lab notebooks/03_model_training.ipynb
```

In VS Code open `notebooks/03_model_training.ipynb`, select `C:\Users\CBBC\Desktop\eclipsa\.venv\Scripts\python.exe`, and choose Run All. The completed cleaning and feature notebooks remain available for their documented workflows. Training reads the existing candidate and field collection file.

For unattended execution with the existing interpreter as kernel, use the following command from the project directory.

```powershell
..\.venv\Scripts\python.exe -c "import sys,nbformat; from jupyter_client import KernelManager; from nbclient import NotebookClient; p='notebooks/03_model_training.ipynb'; n=nbformat.read(p,4); k=KernelManager(kernel_name='python3'); k.kernel_spec.argv[0]=sys.executable; NotebookClient(n,km=k,timeout=240).execute(cwd='notebooks'); nbformat.write(n,p)"
```

## Collect actual observations

Append real records to `data/raw/dew_observations.csv`, initially a header-only template generated by the notebook. All header columns must be retained. Blank optional measurements remain blank. Use YES, NO or UNKNOWN for outcome, VERIFIED for independently reviewed records, DIRECT_OPTICS_INSPECTION for evidence, and true/false for boolean fields.

Record unique observation, trip, session, site, equipment and configuration IDs. Sessions must belong to exactly one trip. Supply coordinates, telescope and optical surface types, actual heater/shield states and optical temperature when measured. GearSnapshot should supply the versioned equipment state. ConditionSnapshot should link site/session and weather. Their implementations are absent from this checkout, so the links describe the required collection contract.

Use explicit UTC offsets for all timestamps. Weather must identify its source, record, source type (OBSERVATION or FORECAST), forecast run when applicable, valid time, issue time and delivery time. This initial model uses weather valid exactly at the prediction time. Issue and delivery must precede or equal prediction. Equipment state must also be effective and available by prediction time.

Confirm dry optics at prediction time. YES needs a new event in the following 30 minutes and its event timestamp. NO requires complete no-dew coverage throughout the next 30 minutes and an empty event timestamp. UNKNOWN remains excluded from supervised fitting. Report timestamps must be at or after the window end. Record changes to equipment during follow-up for later treatment analysis. Initial metadata fields describe state at prediction time.

## Training and evaluation

The notebook validates observations, creates a label audit, and exports a training dataset only when verified eligible rows exist. Whole trips are ordered by start time and divided approximately 60/20/20. Sessions stay within trips. Complete older trips are purged when their outcome windows reach the next partition. Each partition must contain both classes. Five trips is only the structural minimum. Collect more independent sessions and events to support meaningful estimates.

An eight-candidate LightGBM grid uses validation average precision for selection. The test remains untouched until selection completes. Threshold is fixed at 0.5. The initial features are air temperature, dew-point depression, reported humidity, wind and cloud cover. Wind/cloud NaN use LightGBM native handling. Core moisture fields are required. No scaling or imputation is fitted. Target and follow-up fields are excluded from predictors.

The test report includes confusion matrix, accuracy, precision, recall, F1, ROC-AUC, average precision, trapezoidal PR-AUC, Brier score, log loss and a reliability curve. The existing AstroGaze HIGH rule is the comparison baseline. Probability calibration is evaluated, with any fitted recalibration deferred to a separate calibration partition. Held-out sites and uncertainty estimates require additional observations.

## Prediction and artifacts

```powershell
..\.venv\Scripts\python.exe -m src.predict
..\.venv\Scripts\python.exe -m src.predict --input path\to\real_predictor_records.json
```

The first command reports model availability. The input file for the second command is a JSON array of actual predictor records containing the weather feature inputs and the as-of fields listed in the collection contract. Target and follow-up evidence are unnecessary for inference. Optional wind/cloud values use JSON null. A missing model returns MODEL_UNAVAILABLE and null probability.

After genuine fitting, artifacts are `models/lightgbm_dew.txt` and `models/model_metadata.json`. The metadata records feature order, preprocessing, library version, threshold, selected parameters, split sizes and collection checksum. Current executed results appear in `reports/training_status.json` and `reports/model2_evaluation.md`. No artifact or metric is implied by the existence of training code.

## Remaining evidence

The earlier weather provider, source conflicts, issue/availability timestamps and observation-versus-forecast semantics remain unresolved. Future dates alone do not identify forecasts. The candidate cannot supply telescope event ground truth. Collect verified field outcomes and as-of predictors before fitting. Tests use isolated contract fixtures and never train a model. Backend integration is outside this project phase.
