# AstroGaze Model 1 · Baseline sky brightness

AstroGaze estimates zenith sky brightness in **mag/arcsec²** using CatBoost. Higher values mean darker skies. The target is the reading a Sky Quality Meter reports under clear, moonless conditions. It includes natural sky brightness as well as skyglow. The model estimates an observation-planning baseline. A later AstroGaze module can apply the current Moon and weather conditions through `ConditionSnapshot`.

The existing project root is `ml-models/`. The untouched input is `data/RAW/GaN2025.csv`. On systems with case-sensitive paths, both `raw` and the existing `RAW` spelling are supported.

## Run in VS Code

From `ml-models`, use Python 3.13 and the existing workspace environment. If you need a new environment, use `py -3.13 -m venv .venv` and substitute `.\.venv` for `..\.venv` below.

```powershell
..\.venv\Scripts\python.exe -m pip install -r requirements.txt
```

1. Select the environment's Python kernel in VS Code and run `01_data_inspection.ipynb`, then `02_data_cleaning.ipynb`. Notebook 02 writes `data/processed/cleaned_data.csv`. Reports and plots go to `reports/`. The cleaning audit lists the first exclusion for each measurement.
2. Enable the Earth Engine API on a Google Cloud project registered for Earth Engine and authenticate locally. The authenticated account needs permission to use the project. The extraction command uses only public query coordinates and temporary request numbers. It joins results to SQM, timestamps, station fields, and comments locally. [Google Earth Engine setup and authentication](https://developers.google.com/earth-engine/guides/auth)

   ```powershell
   ..\.venv\Scripts\earthengine.exe authenticate --auth_mode=localhost
   ..\.venv\Scripts\python.exe viirs.py --project YOUR_PROJECT_ID
   ```

3. Run `03_model_training.ipynb` and then `04_model_testing.ipynb`. Step 03 uses eligible rows in `data/processed/training_data.csv` and produces a training candidate plus validation metrics. Step 04 evaluates on the final holdout. It publishes `models/catboost_model.cbm` and `models/catboost_model.json` only when the comparative validation and test gate passes.
4. Once a model is published, run its real held-out example from the project root.

   ```powershell
   ..\.venv\Scripts\python.exe predict.py --example
   ```

Use `predict.py --input path/to/record.json` for another prepared record. The input object takes `features`, `as_of` (ISO UTC date or timestamp), `satellite_reference_date` (the source month as an ISO first-of-month date), and `satellite_image` (the source image identifier). The exact feature names come from `feature_names` in the model metadata. `viirs.sample_locations` can also sample an authorized coordinate request using the same processing as training. Pass a DataFrame with `latitude`, `longitude` and a unique integer request index, plus the period from `viirs.reference_period(as_of)`.

## Measurements and quality

This is Globe at Night's annual campaign file. `SQMReading` is the optional, observer-reported instrument field, while `LimitingMag` comes from comparing visible stars to charts. The formal monitoring network publishes a separate dataset with SQM-LE station and instrument metadata. The annual file lacks populated serials, station IDs, row-level pointing evidence and calibration flags. The documented SQM observing instructions specify zenith. Treat the retained measurements as protocol-based zenith observations with unverified individual pointing. Confirming absolute calibration or field direction requires a better-documented source. [Annual campaign](https://globeatnight.org/maps-data/) · [Monitoring network](https://globeatnight.org/gan-mn/) · [SQM campaign instructions](https://www.lettherebenight.com/DVD/Globe%20at%20Night%20%26%20NOAO/GaN2009_using_SQM.pdf)

Filters follow the SQM-L nominal 7–23 mag/arcsec² range, a clear observer cloud report, geometric Sun altitude ≤ −18° and geometric Moon altitude ≤ −1°. Values outside 16–22 within the nominal range carry an additional review flag for atypical nighttime readings. Astropy computes the altitudes locally using its built-in solar system ephemeris and bundled IERS data. The source's UT columns establish UTC. Same-site, same-minute events with conflicting measurements or cloud categories are excluded. Source notes reporting observed or suspected aurora and ambiguous pointing are handled by measurement ID. Observer-reported cloud cover and the available notes leave residual risks from haze, snow, obstruction and transient lights. [SQM-L manufacturer guidance](https://www.unihedron.com/projects/darksky/faqsqml.php)

## Satellite and elevation features

VIIRS VCMCFG is an approximately 463.83 m Earth Engine catalog product. Its `avg_rad` band measures average radiance in nW·cm⁻²·sr⁻¹. The `cf_cvg` band is the number of cloud-free observations in the composite pixel. The catalog checked for this implementation lists coverage from April 2012 through September 2026. The workflow checks for the exact monthly image at runtime. VCMCFG can include temporary emissions such as fires and has gaps in months or places affected by stray light or limited coverage. [Earth Engine VIIRS catalog](https://developers.google.com/earth-engine/datasets/catalog/NOAA_VIIRS_DNB_MONTHLY_V1_VCMCFG)

| Feature | Meaning |
| --- | --- |
| `radiance_local` | `avg_rad` at the native-grid pixel containing the location. |
| `radiance_1km`, `radiance_5km`, `radiance_10km` | Arithmetic means of qualifying native pixels whose centers fall in geodesic buffers of radius 1, 5 and 10 km. |
| `cloud_free_count` | Local `cf_cvg` count. A pixel must have positive coverage and available radiance. A supported zero and an unsupported zero have different meanings. Negative supported radiance remains unchanged. |
| `valid_fraction_1km`, `valid_fraction_5km`, `valid_fraction_10km` | Fraction of buffer pixel centers with both available radiance and positive coverage. Extraction requires at least 50% support in each buffer and a valid local pixel. |
| `latitude`, `longitude` | Decimal degrees. Enable learning broad geographic patterns subject to spatially separate evaluation. |
| `elevation_m` | Native-grid point sample of `elevation` from the 30 m NASADEM. Areas outside its coverage are excluded. [NASADEM catalog](https://developers.google.com/earth-engine/datasets/catalog/NASA_NASADEM_HGT_001) |
| `observation_month` | UTC calendar month of the measurement in training or `as_of` at prediction time. |

The satellite reference month is the UTC observation month minus **three months**. This consistent lag avoids using later satellite observations and gives the product time to appear. The catalog gives sensing periods but does not expose reliable historical first-published timestamps, so the lag is a documented availability assumption. If the required month is missing, the record stays unmatched with a reason. A trainable row requires valid VIIRS coverage and NASADEM elevation. The matched file preserves IDs, source timestamp, reference month, image identity, actual coverage, target and reasons for ineligibility.

The existing `export_viirs_features_gee.js` script points to the separate stray-light-corrected VCMSLCFG product and an Earth Engine table asset. For Model 1 use `viirs.py`, which requests the specified VCMCFG product directly using the cleaned coordinates and needs no uploaded table.

## Validation, publication and integration

Training requires at least 100 eligible observations and 12 independent spatial groups, with at least 20 observations and three groups in each split. Components link sites within 20 km and join records from a common station when an ID is available. The fixed seed is 42. The split targets 80/20 by observations, subject to complete groups. A validation subset of the development split selects depth and iteration count using early stopping. CatBoost is refitted on development data and compared with a median estimator and a linear model of the asinh-transformed 5 km radiance. Publication requires CatBoost to beat both baselines on MAE, RMSE and group-balanced MAE on validation and test. These comparative criteria do not establish a service-level accuracy target for Algeria. Location, region and error breakdowns are recorded in the reports.

`SkyBrightnessPredictor.predict()` validates the feature record and returns the estimate, its unit, model and satellite provenance, and both satellite and geographical support. Use `to_darkness_estimate()` to map into the existing `DarknessEstimate` for M3, M7 and M8. `brightnessWithUnits` holds the predicted brightness, `referenceDate` the source month, and `viewingDirection` is `zenith`. Coverage includes cloud-free pixel observations, valid-pixel fractions and distance to the closest development location. The validation-distance flag compares that distance against the 90th percentile distance of validation locations from their fitting data. It is a geographical support indicator. Prediction intervals and Bortle conversions have not been validated, so `uncertainty`, `estimatedBortle` and `supportedBortleRange` are null.

## Attribution and commercial use

- Globe at Night makes the campaign data available under CC BY 4.0. Credit Globe at Night, link to the license and indicate the filtering and other changes when distributing derived data. CC BY 4.0 allows commercial use under its terms. [Source and license notice](https://globeatnight.org/maps-data/) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/)
- The VIIRS VCMCFG catalog marks the Earth Observation Group data public domain. Cite the product and credit EOG, Payne Institute for Public Policy, Colorado School of Mines. [VIIRS terms](https://developers.google.com/earth-engine/datasets/catalog/NOAA_VIIRS_DNB_MONTHLY_V1_VCMCFG#terms-of-use)
- NASADEM is produced by NASA JPL and available under NASA's open data policy. Credit NASA JPL and use the dataset citation in the catalog. [NASADEM terms](https://developers.google.com/earth-engine/datasets/catalog/NASA_NASADEM_HGT_001#terms-of-use)
- Earth Engine service access has separate commercial and noncommercial terms and quotas. Check the project tier before using the service commercially. [Earth Engine pricing and terms](https://cloud.google.com/earth-engine/pricing)
