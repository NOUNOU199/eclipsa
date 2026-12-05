# AstroGaze Model 2 weather data cleaning

## Dataset overview

Supplied by the AstroGaze project organizers through CCDC. The exact weather provider and collection methodology have not been established.

The raw CSV has **6,000 records and 15 columns**, with 25 regions and 240 records per region. The previous notebook and CSVs serve as cross-checks. The raw file is the input for every new calculation.

Original CSV SHA-256: eeb6167c6be0f228c3a9b837c9ce8ac80035ecfd847d71a14ceb9029468e527e

The executed workflow is in [01_data_cleaning.ipynb](../notebooks/01_data_cleaning.ipynb). Original column names, units, timestamp text and source measurements are retained. The one-based source_row_id maps each exported row to its original record, excluding the header.

## Timestamp normalization

Z timestamps and Unix epochs use UTC. Naive ISO and year/month/day slash strings use Africa/Algiers before conversion. The parser supports epoch seconds and milliseconds, and flags ambiguous date order and invalid strings. The timestamp_original field preserves the source text. The reference date is 2026-12-04 in Algeria.

**6,000 valid and 0 invalid or missing timestamps.** UTC coverage is 2026-12-01 11:00 to 2026-12-11 11:00. 3,918 rows occur after December 4 in Algeria (3,894 after December 4 by UTC calendar date). 600 fall on the Algeria reference date itself. The CSV could include past observations, forecasts or mixed sources. It contains neither a source identifier nor a forecast issue timestamp, so chronology alone cannot establish source type or the time at which the weather values were available.

| timestamp_format | timestamp_status | rows |
| --- | --- | --- |
| iso_local | valid | 545 |
| iso_z | valid | 4360 |
| slash_year_first_local | valid | 864 |
| unix_seconds | valid | 231 |

| UTC date | rows |
| --- | --- |
| 2026-12-01 | 308 |
| 2026-12-02 | 599 |
| 2026-12-03 | 603 |
| 2026-12-04 | 596 |
| 2026-12-05 | 607 |
| 2026-12-06 | 594 |
| 2026-12-07 | 601 |
| 2026-12-08 | 599 |
| 2026-12-09 | 600 |
| 2026-12-10 | 599 |
| 2026-12-11 | 294 |

## Duplicate investigation

There are **4,794 distinct keys**, with 3,588 singletons and 1,206 unresolved groups containing 2,412 rows. All duplicated groups have two rows and 1,206 groups have at least one measured weather conflict. The prior range calculation includes a zero range when a group has just one measurement, and skips all-missing groups. The comparable mean uses groups with two available measurements, including equal pairs. The complete group audit is attached to both source rows in the unresolved export.

| variable | unit | groups with measured conflict | mixed availability | no available values | comparable groups | mean comparable range | legacy mean range |
| --- | --- | --- | --- | --- | --- | --- | --- |
| temp_c | °C | 1141 | 64 | 1 | 1141 | 1.0828 | 1.0253 |
| dew_point_c | °C | 1133 | 61 | 0 | 1145 | 2.9927 | 2.8413 |
| humidity_pct | percentage points | 1177 | 0 | 0 | 1206 | 14.0365 | 14.0365 |
| cloud_cover_pct | percentage points | 1087 | 0 | 0 | 1206 | 17.0929 | 17.0929 |
| wind_speed_kmh | km/h | 1201 | 0 | 0 | 1206 | 9.3144 | 9.3144 |

1,206 of 1,206 duplicate groups contain an ISO Z timestamp. The original format pairings are diagnostic evidence for source investigation. Time encoding alone cannot establish the origin of either measurement.

| timestamp formats | groups |
| --- | --- |
| iso_z + slash_year_first_local | 642 |
| iso_local + iso_z | 392 |
| iso_z + unix_seconds | 172 |

The recalculated UTC timestamps agree row for row with the previous inspection-stage CSV. The early conflict summary counted missing-versus-present values as differences. The later true-conflict audit corrected that distinction and agrees with the present measured-conflict counts. The previous workflow also repeated intermediate reads and used a permissive date parser. This workflow runs from raw input, uses explicit parsing rules and routes invalid keys before duplicate detection.

| variable | early audit differences | later audit measured conflicts | recalculated measured conflicts |
| --- | --- | --- | --- |
| temp_c | 1205 | 1141 | 1141 |
| dew_point_c | 1194 | 1133 | 1133 |
| humidity_pct | 1177 | 1177 | 1177 |
| cloud_cover_pct | 1087 | 1087 | 1087 |
| wind_speed_kmh | 1201 | 1201 | 1201 |

The unresolved export keeps both raw measurements, key size, and per-variable availability, distinct counts, conflict indicators and comparable range for every group.

## Missing-value analysis

Temperature is missing from 166 records and dew point from 122. Both are missing from 4 records, including 2 singletons and 2 duplicate rows. Humidity, wind speed and cloud cover have full recorded coverage. Use the available singleton values for preliminary variable-specific EDA and report its denominator. Use only jointly available temperature and dew point values for gap-based EDA. Missingness by region and date can affect comparability. Its cause is unknown.

| variable | rows | missing | missing % |
| --- | --- | --- | --- |
| region_id | 6000 | 0 | 0.0 |
| region_name | 6000 | 0 | 0.0 |
| lat | 6000 | 0 | 0.0 |
| lon | 6000 | 0 | 0.0 |
| timestamp | 6000 | 0 | 0.0 |
| temp_c | 6000 | 166 | 2.767 |
| dew_point_c | 6000 | 122 | 2.033 |
| cloud_cover_pct | 6000 | 0 | 0.0 |
| wind_speed_kmh | 6000 | 0 | 0.0 |
| humidity_pct | 6000 | 0 | 0.0 |
| sun_altitude_deg | 6000 | 0 | 0.0 |
| moon_illumination_pct | 6000 | 0 | 0.0 |
| moon_altitude_deg | 6000 | 0 | 0.0 |
| moon_ra_deg | 6000 | 0 | 0.0 |
| moon_dec_deg | 6000 | 0 | 0.0 |

| classification | rows | temperature_missing | dew_point_missing | both_missing | temperature_only | dew_point_only | neither_missing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| singleton | 3588 | 100 | 61 | 2 | 98 | 59 | 3429 |
| unresolved_duplicate | 2412 | 66 | 61 | 2 | 64 | 59 | 2287 |
| invalid_key | 0 | 0 | 0 | 0 | 0 | 0 | 0 |
| all records | 6000 | 166 | 122 | 4 | 162 | 118 | 5716 |

| classification | variable | rows | missing | missing % |
| --- | --- | --- | --- | --- |
| singleton | temp_c | 3588 | 100 | 2.787 |
| singleton | dew_point_c | 3588 | 61 | 1.7 |
| unresolved_duplicate | temp_c | 2412 | 66 | 2.736 |
| unresolved_duplicate | dew_point_c | 2412 | 61 | 2.529 |

Missingness rates by region, date and class are available in the executed notebook. No missing measurements were imputed.

## Physical validation

The range and relationship checks flagged 0 rows. The median absolute humidity discrepancy is **2.4665 percentage points** across 5,716 comparable rows. The median temperature–dew-point gap is 4.30 °C. The IQR screen flagged 234 distinct rows, including 151 singletons. These flags are contextual diagnostics. Discrepancies and statistical extremes alone provide insufficient evidence of measurement errors.

| variable | lower bound | upper bound | finite values | missing | nonnumeric | nonfinite | observed min | observed max | outside range |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| temp_c | -273.15 | inf | 5834 | 166 | 0 | 0 | -2.4 | 21.1 | 0 |
| dew_point_c | -273.15 | inf | 5878 | 122 | 0 | 0 | -10.5 | 20.0 | 0 |
| humidity_pct | 0.0 | 100.0 | 6000 | 0 | 0 | 0 | 57.0 | 98.0 | 0 |
| cloud_cover_pct | 0.0 | 100.0 | 6000 | 0 | 0 | 0 | 0.0 | 86.0 | 0 |
| wind_speed_kmh | 0.0 | inf | 6000 | 0 | 0 | 0 | 0.2 | 81.9 | 0 |

| diagnostic | evaluated rows | flagged rows |
| --- | --- | --- |
| Dew point above temperature | 5716 | 0 |
| Absolute Magnus residual above 10 pp | 5716 | 0 |

| variable | regions with usable fences | rows evaluated | flagged rows | flagged singleton rows |
| --- | --- | --- | --- | --- |
| temp_c | 25 | 5834 | 0 | 0 |
| dew_point_c | 25 | 5878 | 0 | 0 |
| humidity_pct | 25 | 6000 | 0 | 0 |
| cloud_cover_pct | 25 | 6000 | 53 | 27 |
| wind_speed_kmh | 25 | 6000 | 183 | 124 |

The Magnus estimate uses the liquid-water form with a = 17.625 and b = 243.04 °C. Absolute humidity discrepancies are expressed in percentage points. The IQR diagnostic uses 1.5 times the per-region interquartile range beyond each quartile, with at least four finite singleton observations and positive spread. Temperature and dew point use absolute zero as a hard lower bound plus joint and statistical checks.

## Astronomical validation

The angular and coordinate checks flagged 0 rows, and 0 regions have more than one valid coordinate pair. Right ascension is screened against the supplied inclusive 0–360 degree interval. The angular values and original region coordinates are preserved.

| variable | lower bound | upper bound | finite values | missing | nonnumeric | nonfinite | observed min | observed max | outside range |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| lat | -90 | 90 | 6000 | 0 | 0 | 0 | 22.5191 | 36.5912 | 0 |
| lon | -180 | 180 | 6000 | 0 | 0 | 0 | -2.0493 | 8.9655 | 0 |
| sun_altitude_deg | -90 | 90 | 6000 | 0 | 0 | 0 | -49.64 | 33.64 | 0 |
| moon_altitude_deg | -90 | 90 | 6000 | 0 | 0 | 0 | -48.0 | 48.0 | 0 |
| moon_illumination_pct | 0 | 100 | 6000 | 0 | 0 | 0 | 15.0 | 98.6 | 0 |
| moon_ra_deg | 0 | 360 | 6000 | 0 | 0 | 0 | 45.0 | 176.45 | 0 |
| moon_dec_deg | -90 | 90 | 6000 | 0 | 0 | 0 | -18.0 | 18.0 | 0 |

The check tests numeric completeness, angular bounds and within-region coordinate consistency. Ephemeris accuracy, timestamp alignment and coordinate reference metadata remain unverified.

## Temporal consistency

The full key inventory misses 1,206 region-hours within those windows. The singleton candidate misses 2,412 on the same windows. Raw source order has 0 backwards within-region steps. Hourly slots, gaps, duplicate groups and timestamp order inform coverage. Reliable continuous weather series require source provenance and explicit handling of gaps and duplicate groups. No weather trends were calculated.

| cohort | source rows | observed keys | backwards source steps | intervals exactly 1h | intervals below 1h | intervals above 1h | off-hour timestamps | missing clock hours | longest interval (h) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| all distinct keys | 6000 | 4794 | 0 | 3563 | 0 | 1206 | 0 | 1206 | 2.0 |
| singleton keys | 3588 | 3588 |  | 2378 | 0 | 1185 | 0 | 2412 | 11.0 |

| classification | rows after reference date |
| --- | --- |
| singleton | 2372 |
| unresolved_duplicate | 1546 |
| invalid_key | 0 |

Missing region-hours are counted on each region's UTC clock-hour grid inside the span defined by all its valid keys. No interpolation or trend calculation was applied.

## Cleaning decisions

| problem | affected records | action | scientific justification | eligibility | limitation |
| --- | --- | --- | --- | --- | --- |
| A. Unique region/time key | 3588 | Export as EDA candidate | There is one source record per canonical key | Preliminary EDA with applicable checks | Source validity and sample representativeness are unverified |
| B. Unresolved duplicate | 2412 | Retain both rows and group diagnostics | The source of each measurement cannot be inferred | Source audit and coverage review | Confirm source, issue time and measurement lineage before weather series use |
| C. Invalid or missing key | 0 | Retain in classification ledger | No defensible region/time join is available | Key-quality audit | Requires a recoverable region ID or timestamp |
| Temperature or dew point missing | 284 | Preserve blanks and indicators | Absence carries uncertainty | Preliminary EDA by available variable and record class | Missingness mechanism unknown |
| Physical or Magnus diagnostic | 0 | Preserve values and flags | Diagnostics require source context | Review before affected values are used | Sensor and reference conditions unknown |
| Weather IQR extremes | 234 | Preserve and flag | Rare values may reflect real conditions | EDA with distributional review | Fences are sample-dependent |
| Astronomy or coordinate diagnostic | 0 | Preserve values and flags | Corrections require a validated source | Review before affected values are used | No external ephemeris comparison |
| After project reference date | 3918 | Preserve and flag | A future valid time does not establish measurement provenance | Coverage and timestamp audit | Source type and availability time are unknown |

## Model 2 readiness and limitations

An hourly weather file cannot establish the telescope outcome during a 30-minute window. Collect timestamped device/session outcomes, observation coverage, telescope configuration and heater/shield states. Resolve weather source lineage, time semantics and forecast issue times where applicable before time-aligning predictors. Build trends only across coverage that meets an explicit gap rule and ends at the prediction time. Preserve unknown labels outside supervised fitting. Once enough positives and confirmed negatives are available, evaluate LightGBM with chronology and session grouping that prevent outcome-window and equipment-session leakage. The current exports contain no training labels.

| feature or evidence | status | preparation |
| --- | --- | --- |
| Temperature and dew point | Present, with gaps | Use recorded °C and preserve missingness |
| Temperature–dew-point gap | Derived in cleaning | Use °C difference where both measurements are available |
| Relative humidity, wind and cloud cover | Present | Use recorded %, km/h and % after applicable checks |
| Time and location | Present | Use UTC and local time as appropriate, plus region and coordinates |
| Temperature and humidity trends | Deferred | Use causal windows only on a resolved source with explicit gap rules |
| Telescope configuration | Requires collection | Record equipment and observation-session identifiers |
| Dew heater and dew shield status | Requires collection | Capture state and changes as of the prediction time |
| Confirmed dew and no-dew observations | Requires collection | Record confirmed events and follow-up coverage |

| dew_within_next_30m | definition |
| --- | --- |
| 1 | Confirmed telescope dew event within the next 30 minutes |
| 0 | Confirmed no-dew observation throughout the next 30 minutes |
| Unknown | Insufficient or missing evidence over the 30-minute observation window |

The source type, sensor methods, missingness mechanism and reasons for duplicate conflicts remain unknown. Candidate coverage and representativeness require review before treating the series as usable for model development.

## Verification

All three CSVs reloaded successfully. The processed exports contain 3,588 singleton rows and 2,412 unresolved rows. The ledger contains 0 invalid-key rows and reconciles to all 6,000 source records. Every duplicate group retains both original measurements. Original values and normalized timestamps survived the CSV round trip. The raw CSV, previous notebook and earlier audit files passed the checksum checks.

| reloaded CSV | rows |
| --- | --- |
| data/interim/record_classification.csv | 6000 |
| data/processed/weather_singleton_eda_candidate.csv | 3588 |
| data/processed/weather_unresolved_duplicates.csv | 2412 |
