# AstroGaze Model 2 feature engineering report

## Objective and input

Prepare exploratory features for future 30-minute telescope-dew prediction. A confirmed dew event in the next 30 minutes is positive, a verified entirely dew-free window is negative, and insufficient follow-up is unknown. The current weather candidate has no verified telescope outcome data.

The candidate has **3,588 records, 54 columns and 25 regions**. UTC coverage is 2026-12-01 11:00 through 2026-12-11 11:00. Every observed key is valid and unique. All 2,412 unresolved rows are outside the candidate. The original measurements and timestamp text match the raw CSV. The singleton selection remains subject to source and coverage limitations.

Input is data/processed/weather_singleton_eda_candidate.csv. SHA-256 hashes below identify the input files used for this run.

| input | SHA-256 |
| --- | --- |
| data/processed/weather_singleton_eda_candidate.csv | 2b593c425e5f8f858aaf797adc53041149fc14f381634c61149b440748c6f4d3 |
| data/processed/weather_unresolved_duplicates.csv | e485b9760cd7590780212bbc18180f33fb75ba824c0e46ec6b294816553fb2c9 |
| data/raw/hourly_weather_lunar_ephemeris_6000.csv | eeb6167c6be0f228c3a9b837c9ce8ac80035ecfd847d71a14ceb9029468e527e |
| notebooks/01_data_cleaning.ipynb | 3735c04cad71f90c8e89b03908f1866f0eea44e4dca048aad28c3deb21f12885 |
| reports/cleaning_report.md | 91a0834496c15b3eb2561e4f83a337951cb9c182bb6ce12f5fccc7ffa8fb9cfa |

## Exploratory analysis

Median air temperature is 9.9 °C and median relative humidity is 77.0%. Regional median temperatures range from 2.4 to 14.6 °C. Pearson r is 0.918 for temperature and dew point, and -0.006 for temperature and reported humidity. The median dew-point depression is 4.40 °C. The time panels show the available candidate snapshots at three region IDs across the ordering. Future-reference rows are included for descriptive EDA. The observed associations do not establish causation or telescope dew outcomes.

Regional median temperature ranges from 2.40 to 14.60 °C. Regional boxplots and selected weather time panels are saved inside the executed notebook.

| variable | count | mean | std | min | 50% | max |
| --- | --- | --- | --- | --- | --- | --- |
| temp_c | 3488.0 | 9.91 | 5.52 | -2.4 | 9.9 | 21.1 |
| dew_point_c | 3527.0 | 5.49 | 6.0 | -10.5 | 5.5 | 20.0 |
| humidity_pct | 3588.0 | 77.55 | 11.86 | 57.0 | 77.0 | 98.0 |
| wind_speed_kmh | 3588.0 | 14.04 | 9.31 | 0.2 | 11.9 | 81.9 |
| cloud_cover_pct | 3588.0 | 15.27 | 15.64 | 0.0 | 12.0 | 86.0 |
| sun_altitude_deg | 3588.0 | -7.29 | 29.66 | -49.64 | -2.52 | 33.64 |
| moon_altitude_deg | 3588.0 | -0.01 | 34.34 | -48.0 | 0.0 | 48.0 |
| moon_illumination_pct | 3588.0 | 57.06 | 24.24 | 15.0 | 57.7 | 98.6 |

## Meteorological formulas

The depression and paired pressure diagnostics are available for 3,429 rows. The reported humidity column is preserved, and the independently recomputed Magnus estimate matches the inherited diagnostic. The median absolute discrepancy with reported humidity is 2.4794 percentage points. Estimated humidity and the vapor pressures share the same underlying observations. The continuous depression retains the detail lost in the bins.

Use the liquid-water Magnus formula eₛ(T) = 6.1094 × exp(17.625 × T / (243.04 + T)) hPa over −40 through 50 °C. The depression bins are analyst-selected descriptors of proximity to saturation, with cutoffs at 2, 5 and 10 °C and no outcome calibration. [Magnus approximation](https://journals.ametsoc.org/view/journals/apme/35/4/1520-0450_1996_035_0601_imfaos_2_0_co_2.xml)

| feature | formula | units |
| --- | --- | --- |
| dew_point_depression_c | temp_c − dew_point_c | °C |
| humidity_fraction | humidity_pct / 100 | fraction |
| estimated_humidity_pct | 100 × eₛ(dew_point_c) / eₛ(temp_c) | % |
| saturation_vapor_pressure_hpa | eₛ(temp_c) | hPa |
| actual_vapor_pressure_hpa | eₛ(dew_point_c) | hPa |
| vapor_pressure_deficit_hpa | eₛ(temp_c) − eₛ(dew_point_c) | hPa |
| dew_point_depression_category | [0, 2], (2, 5], (5, 10], above 10 | category (°C cutoffs) |

## Temporal features and blocked changes

UTC hour, day of year and month come from the normalized key. Circular hour uses a 24-hour period. Circular ordinal date begins at zero phase on January 1 with the year-specific 365/366-day period.

A simplified Tunisia boundary contains 1 recorded site coordinate(s), including REG-14. This screen flags a site assignment to verify with the organizers. A dataset-wide Africa/Algiers local-hour feature is blocked pending verified per-site time zones. UTC features use the supplied cleaned timestamps. [Boundary data](https://raw.githubusercontent.com/johan/world.geo.json/master/countries/TUN.geo.json)

| region_id | region_name | latitude | longitude |
| --- | --- | --- | --- |
| REG-14 | Observation Sector 15 | 33.5976 | 8.8977 |

2,378 candidate rows have the exact preceding singleton hour, and 1,183 have all three preceding hourly slots as singleton keys. A window can touch both an unresolved key and an absent key. Absent history includes lookbacks outside the observed period. Even structurally complete windows lack provider, station or model, run identity, issue/availability time, and processing lineage. All six weather change features are blocked, and no differences were calculated.

| lookback (hours) | consecutive singleton hours | touch unresolved key | touch absent key | temperature | humidity | dew_point |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | 2378 | 322 | 888 | 2243 | 2378 | 2303 |
| 3 | 1183 | 1688 | 2154 | 1044 | 1183 | 1114 |

Blocked changes are temperature_change_1h, humidity_change_1h, dew_point_change_1h, temperature_change_3h, humidity_change_3h, dew_point_change_3h.

## Solar and lunar context

The geometric features identify 1,455 astronomical-night rows and 1,775 rows with the Moon above the geometric horizon. The dimensionless moonlight proxy combines illuminated fraction and sine of positive altitude. It omits extinction, scattering, clouds, Moon–target separation, and the instrument response. Its role is contextual, and calibrated sky brightness would require separate evidence.

Negative solar altitude signals below the geometric horizon. Civil, nautical and astronomical twilight use −6°, −12° and −18° boundaries, respectively, with this workflow assigning −18° to astronomical night. A geometric horizon is distinct from the apparent observed sunset convention. [US Naval Observatory twilight definitions](https://aa.usno.navy.mil/faq/RST_defs)

| solar_twilight_category | rows |
| --- | --- |
| at_or_above_horizon | 1523 |
| astronomical_night | 1455 |
| civil_twilight | 308 |
| astronomical_twilight | 302 |
| nautical_twilight | 0 |

## Feature validation

All 19 new columns and the reused Magnus humidity diagnostic passed formula, range and missingness checks. The depression, derived humidity and vapor-pressure deficit each have 159 missing results from incomplete inputs. The exported source columns are unchanged.

| feature | dtype | missing | infinite | invalid | observed | accepted |
| --- | --- | --- | --- | --- | --- | --- |
| dew_point_depression_c | float64 | 159 | 0 | 0 | 0.3 to 8.5 | 0 to inf |
| humidity_fraction | float64 | 0 | 0 | 0 | 0.57 to 0.98 | 0 to 1 |
| saturation_vapor_pressure_hpa | float64 | 100 | 0 | 0 | 5.1246 to 24.972 | 0 to inf |
| actual_vapor_pressure_hpa | float64 | 61 | 0 | 0 | 2.7566 to 23.334 | 0 to inf |
| vapor_pressure_deficit_hpa | float64 | 159 | 0 | 0 | 0.11261 to 10.312 | 0 to inf |
| dew_point_depression_category | category | 159 | 0 | 0 | >2–5, >5–10, 0–2 | 0–2, >2–5, >5–10, >10 |
| hour_utc | int16 | 0 | 0 | 0 | 0 to 23 | 0 to 23 |
| hour_sin | float64 | 0 | 0 | 0 | -1 to 1 | -1 to 1 |
| hour_cos | float64 | 0 | 0 | 0 | -1 to 1 | -1 to 1 |
| day_of_year | int16 | 0 | 0 | 0 | 335 to 345 | 1 to 366 |
| day_of_year_sin | float64 | 0 | 0 | 0 | -0.50867 to -0.35368 | -1 to 1 |
| day_of_year_cos | float64 | 0 | 0 | 0 | 0.86096 to 0.93537 | -1 to 1 |
| month | int16 | 0 | 0 | 0 | 12 to 12 | 1 to 12 |
| is_sun_below_horizon | boolean | 0 | 0 | 0 | False, True | False, True |
| is_astronomical_night | boolean | 0 | 0 | 0 | False, True | False, True |
| solar_twilight_category | category | 0 | 0 | 0 | at_or_above_horizon, civil_twilight, astronomical_twilight, astronomical_night | astronomical_night, astronomical_twilight, nautical_twilight, civil_twilight, at_or_above_horizon |
| is_moon_above_horizon | boolean | 0 | 0 | 0 | True, False | False, True |
| moon_illumination_fraction | float64 | 0 | 0 | 0 | 0.15 to 0.986 | 0 to 1 |
| moonlight_proxy | float64 | 0 | 0 | 0 | 0 to 0.69136 | 0 to 1 |
| estimated_humidity_pct | float64 | 159 | 0 | 0 | 52.654 to 98.132 | 0 to 100 |

## Correlation and recommended feature shortlist

9 pairs passed the absolute 0.90 review threshold in Pearson or Spearman. Reported and Magnus relative humidity have Pearson r = 0.994. Dew-point depression and reported humidity have r = -0.9996 on complete pairs. This near-perfect relationship warrants a source-lineage check. Saturation pressure is a monotone function of temperature, and actual pressure is a monotone function of dew point. The gap can capture relevant interactions in a compact form. The zero-variance diagnostic found 23 constant numeric or boolean columns, including cleaning flags or calendar fields where applicable. These diagnostics guide future ablations. They do not measure predictive power for dew.

| feature A | feature B | pairs | Pearson r | Spearman ρ |
| --- | --- | --- | --- | --- |
| temp_c | dew_point_c | 3429 | 0.9184 | 0.9195 |
| temp_c | actual_vapor_pressure_hpa | 3429 | 0.8971 | 0.9195 |
| temp_c | saturation_vapor_pressure_hpa | 3488 | 0.9853 | 1.0 |
| dew_point_c | actual_vapor_pressure_hpa | 3527 | 0.9778 | 1.0 |
| dew_point_c | saturation_vapor_pressure_hpa | 3429 | 0.903 | 0.9195 |
| dew_point_depression_c | humidity_pct | 3429 | -0.9996 | -0.9995 |
| dew_point_depression_c | estimated_humidity_pct | 3429 | -0.9946 | -0.996 |
| humidity_pct | estimated_humidity_pct | 3429 | 0.9942 | 0.9957 |
| actual_vapor_pressure_hpa | saturation_vapor_pressure_hpa | 3429 | 0.9097 | 0.9195 |

| Feature | Future shortlist status | Reason |
| --- | --- | --- |
| temp_c | Start here | Ambient thermal conditions |
| humidity_pct | Start here | Reported moisture measure with complete candidate coverage |
| dew_point_depression_c | Compare as a moisture input | Test it in place of humidity on comparable folds and check any incremental value |
| wind_speed_kmh, cloud_cover_pct | Start here | Environmental context for cooling and mixing |
| hour_sin, hour_cos, sun_altitude_deg | Conditional context | Use timing and one solar representation after alignment checks |
| lat, lon | Conditional context | Evaluate generalization across held-out locations |
| dew_point_c | Ablation alternative | Temperature with dew point and temperature with the gap encode overlapping information |
| actual_vapor_pressure_hpa, saturation_vapor_pressure_hpa, vapor_pressure_deficit_hpa | Ablation alternatives | Moisture transforms from temperature and dew point |
| estimated_humidity_pct, humidity_fraction, dew_point_depression_category | Diagnostic or EDA | Use original humidity and continuous depression in initial baseline |
| hour_utc, day_of_year, day_of_year_sin, day_of_year_cos, month | Defer | Prefer circular hour. Assess annual seasonality on broader date coverage |
| is_sun_below_horizon, is_astronomical_night, solar_twilight_category | Ablation alternatives | Use as alternatives to numeric solar altitude |
| moon_altitude_deg, moon_illumination_pct and lunar transforms | Low priority | Lunar context is more directly tied to Model 1 sky brightness |
| moon_ra_deg, moon_dec_deg | Exclude initially | Celestial coordinates have no established relevance for telescope condensation |
| region_id, region_name, timestamps and cleaning metadata | Join and audit only | Use for grouping, timing and QC. Avoid site identity shortcuts and future-date flags |
| weather changes, equipment configuration and telemetry | Defer | Require verified as-of weather history and real equipment data |

The shortlist is a modeling hypothesis. Compare feature groups with a chronological, session-aware split, including held-out sites where possible. Tree splits can use original feature scales. Keep the raw and derived candidates available for future ablations.

## Leakage and feature availability

**2,372 candidate rows** are after December 4 in the Algeria reference calendar. The file has no identified source, time semantics, forecast issue time or availability time. These rows support retrospective descriptive EDA. Historical replay as of the project reference date cannot use them without archived as-of evidence. Rows dated on or before the reference date also require as-of verification. A source snapshot's normalized UTC key alone cannot establish when its weather values were available.

| Feature | Available now? | Status | Leakage risk | Recommendation |
| --- | --- | --- | --- | --- |
| Original weather and same-row moisture features | True | CONDITIONALLY USABLE | High | Use only with as-of weather and known source, timestamps and units |
| UTC clock and calendar | True | CONDITIONALLY USABLE | Low from prediction clock | Recompute from prediction time or explicitly specified forecast valid time |
| Sun and lunar geometry and transforms | True | CONDITIONALLY USABLE | Timing and coordinate mismatch | Use aligned as-of ephemeris inputs with verified coordinates and time |
| Coordinates and region metadata | True | CONDITIONALLY USABLE | Geographic memorization | Validate site coordinates and use held-out-site evaluation |
| Weather QC, row IDs, future-reference flag | True | READY FOR EXPLORATORY ANALYSIS | Source and calendar shortcuts | Keep for audit and join integrity, outside predictors |
| Algeria local hour | False | BLOCKED PENDING PROVENANCE | Site timezone mismatch | Verify region-to-site and IANA zone assignments |
| Weather changes at 1 h and 3 h | False | BLOCKED PENDING PROVENANCE | Mixed runs and late-arriving data | Require exact, gap-free within-source histories available by prediction time |
| As-of replay with future-reference rows | False | BLOCKED PENDING PROVENANCE | Possible use of future information | Require archived issue and delivery timestamps and field-level provenance |
| Equipment configuration and optical telemetry | False | REQUIRES FUTURE EQUIPMENT DATA | Post-prediction state changes | Collect timestamped as-of configuration and telemetry |
| Confirmed 30-minute outcome | False | FUTURE LABEL ONLY | Direct target leakage | Collect separately and restrict to labels and evaluation |

## Equipment requirements

Link ConditionSnapshot using site/session, prediction time and weather source lineage. Join GearSnapshot using session and equipment identity plus configuration version, choosing the record effective and available by prediction time. Link sensor telemetry by equipment and optical surface, with both observation and availability times. Keep field reports about events during the following 30 minutes in the label workflow. For a negative, require confirmed coverage throughout that window. Post-dew heater changes and outcome fields stay outside predictors. The reviewed [field observation schema](../../ml-models/docs/dew_field_observation.schema.json) supplies join conventions, and actual equipment states and surface temperatures remain uncollected here.

| Future feature | Proposed entity | Current evidence | Required capture |
| --- | --- | --- | --- |
| telescope_type | GearSnapshot | equipment_type is present in the field observation schema | Use a controlled telescope type from the configuration active at t |
| optical_surface_type | GearSnapshot | No dedicated field in the reviewed schema | Identify the exposed surface, linked to equipment and configuration versions |
| dew_heater_enabled | GearSnapshot | dew_protection lists heater capability or configuration | Capture actual enabled state and its effective and available timestamps |
| dew_shield_enabled | GearSnapshot | dew_protection lists shield configuration | Capture actual deployed state at prediction time |
| optical_surface_temperature_c | ConditionSnapshot plus equipment telemetry | No dedicated field in the reviewed schema | Record the specific optical surface sensor, value, observed time and available time |
| equipment_configuration_id | GearSnapshot | equipment_id exists, with no configuration version field | Join a versioned configuration to equipment and session as of t |

## Remaining work before LightGBM

Confirm provider and station or model identity, observation and forecast valid times, run IDs, issue and delivery times, site coordinates and site time zones. Align predictors using what was available at prediction time. Resolve duplicate source lineages and explicitly handle incomplete trend windows. Collect verified telescope dew observations, complete dew-free follow-up windows, and equipment snapshots with effective and availability times. Keep unknown outcomes outside supervised fitting.

## Verification

The CSV reloaded with 3,588 unique singleton rows, 19 added columns and every inherited value intact. The dictionary matches its ordered header. The CSV has no infinities or target column. All five input fingerprints match the pre-run SHA-256 values.

The EDA export is data/processed/weather_features_eda_candidate.csv. Definitions and eligibility appear in the [feature dictionary](feature_dictionary.md). The [feature notebook](../notebooks/02_feature_engineering.ipynb) contains executable checks and inline figures.
