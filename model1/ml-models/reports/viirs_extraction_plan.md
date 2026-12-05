# AstroGaze Model 1 · VIIRS extraction plan

This report preserves the original extraction planning and request audit. Current operations use the [local EOG GeoTIFF pipeline](../docs/integration.md#local-enhancement--official-eog-viirs-geotiffs).

## Input and validation

The request CSV was rebuilt exclusively from the 1,421 retained measurements in [cleaned_data.csv](../data/processed/cleaned_data.csv), using the [inspection report](inspection.md) and [cleaning report](cleaning.md) for source context. The cleaned file was unchanged. Its SHA-256 is `19cb536f198e3cf8ee4f3b6db04e2f240807e5beb33c49a7a9f62e0088624d0b`.

| Validation | Result |
| --- | ---: |
| Original measurements represented | 1,421 of 1,421 |
| Rows in the upload CSV | 1,421 |
| Unique coordinate-month requests | 1,354 |
| Requests shared by multiple measurements | 47 |
| Redundant satellite lookups avoided | 67 |
| Distinct observation months | 12 |
| Invalid coordinates | 0 |
| Missing values across all 11 output columns | 0 |
| Duplicate measurement IDs, full rows, or distinct request IDs for the same coordinate-month | 0 |

`year_month` comes from the UTC timestamp. The CSV preserves the original `measurement_id`, `coordinate_site`, coordinates, timestamp, SQM, reported elevation and reported region. Each exact numeric latitude/longitude pair and UTC month gets one `request_id`, assigned in ascending month, latitude and longitude order. The rounded `coordinate_site` is retained as provenance. Every measurement stays on its own row and carries the sorted JSON list `source_measurement_ids` for its shared request. Earth Engine samples the distinct request IDs. Later, concatenate the monthly exports for one product and lag, ensure they contain exactly one row per `request_id`, then join them to the local request CSV by `request_id` with a many-to-one join. This restores one row per SQM measurement.

## Products and month coverage

| Product | Catalog availability on 2026-12-04 | Use |
| --- | --- | --- |
| `NOAA/VIIRS/DNB/MONTHLY_V1/VCMCFG` | 2012-04-01 to 2026-09-01 | Default. Uses the requested Model 1 product and excludes observations affected by stray light before averaging. |
| `NOAA/VIIRS/DNB/MONTHLY_V1/VCMSLCFG` | 2014-01-01 to 2026-09-01 | Optional separate comparison. Corrects stray light to extend coverage closer to the poles and can introduce artifacts in twilight areas. |

Both monthly collections publish `avg_rad` in nW·cm⁻²·sr⁻¹ and `cf_cvg` as the number of cloud-free observations per pixel. Both give a nominal pixel size of 463.83 m. Use the structured **Dataset Availability** field for the date range. The catalog pages' generated summaries can show older end dates. The producer is the Earth Observation Group at the Payne Institute for Public Policy, Colorado School of Mines. The catalogs list the imagery as public domain. [VCMCFG catalog](https://developers.google.com/earth-engine/datasets/catalog/NOAA_VIIRS_DNB_MONTHLY_V1_VCMCFG) · [VCMSLCFG catalog](https://developers.google.com/earth-engine/datasets/catalog/NOAA_VIIRS_DNB_MONTHLY_V1_VCMSLCFG)

The public REST inventory calls for both collections returned HTTP 401 `UNAUTHENTICATED`. Both public STAC collection documents were accessible and provided collection metadata without individual image listings. The catalog range covers the requested dates, but the exact image counts below remain unverified. **Pending** means the count is unknown. After signing in, run the script with `CHECK_ONLY = true` to see both actual counts and their image indexes for each half-open UTC month. This check needs no uploaded table.

| UTC observation month | SQM rows | Unique requests | VCMCFG image count | VCMSLCFG image count |
| --- | ---: | ---: | --- | --- |
| 2025-01 | 92 | 84 | Pending | Pending |
| 2025-02 | 124 | 115 | Pending | Pending |
| 2025-03 | 135 | 125 | Pending | Pending |
| 2025-04 | 141 | 136 | Pending | Pending |
| 2025-05 | 49 | 45 | Pending | Pending |
| 2025-06 | 61 | 60 | Pending | Pending |
| 2025-07 | 170 | 166 | Pending | Pending |
| 2025-08 | 150 | 147 | Pending | Pending |
| 2025-09 | 154 | 144 | Pending | Pending |
| 2025-10 | 131 | 123 | Pending | Pending |
| 2025-11 | 110 | 107 | Pending | Pending |
| 2025-12 | 104 | 102 | Pending | Pending |
| **Total** | **1,421** | **1,354** | | |

The script uses `REFERENCE_LAG_MONTHS = 0` for the requested retrospective observation-month extraction. The composite can include dates later than an individual reading in that month. Set the lag to `3` if the eventual downstream training should follow the existing prediction-time Python workflow. That option checks the 2025 observation months and the additional October 2024 through September 2025 reference periods. Keep each product and lag identifiable and use the same policy for future train and inference data.

## Sampling and missing data

- **Point** samples the pixel under the original coordinates in the VIIRS image's native grid. `avg_rad` is available only when the image has radiance and `cf_cvg > 0`. Retain the source's point `cf_cvg`, including a real zero. Negative or zero radiance remains valid when supported by a positive count.
- **Buffers** have geodesic radii of 1, 5 and 10 km around the original site, using a 1 m geometry error tolerance. The reducer uses native-grid pixel centers and gives each included pixel equal weight. `radiance_*km` is the arithmetic mean of pixels with radiance and positive `cf_cvg`. `cf_cvg_*km` is the mean count over pixels with a published count, including published zeros.
- **Pixel counts** show coverage support. `valid_pixel_count_*km` counts pixels with usable radiance and positive `cf_cvg`. `coverage_pixel_count_*km` counts pixels whose source cloud-free count is available. If the latter count has no source pixels, the buffer fields are blank. A buffer with source coverage pixels and zero eligible radiance pixels has an observed valid-pixel count of zero and blank mean radiance.
- **Monthly availability** is assessed independently of pixel coverage. A month with zero images or multiple images retains its requests with blank satellite features and `monthly_image_missing` or `multiple_monthly_images`. The latter requires reviewing the image indexes before choosing a composite. An image can also yield `no_valid_pixels`, `buffer_only`, `point_only`, `partial_buffer_coverage`, or `ok`. Here `ok` means the point and each buffer have at least one valid pixel. Training-specific coverage thresholds are a later decision.
- **Provenance** includes the full product identifier, image identifier when available, monthly image count, observation month, reference start and exclusive end dates in UTC, request and site IDs, and source measurement IDs. Missing values become blank CSV cells. No satellite measurements were extracted for this preparation run.

VIIRS measures upward radiance. SQM measures brightness seen from the ground. Monthly composites have coverage gaps caused by clouds or solar illumination and can include temporary lights such as fires or boats. Cloud-free support at the pixel is separate from a cloud report for the time of the SQM reading. The single retained Algerian observation remains in the request file and provides limited local sampling. [Earth Engine regional reducer methods](https://developers.google.com/earth-engine/guides/reducers_reduce_region)

## Upload and run

1. Open the [Earth Engine Code Editor](https://code.earthengine.google.com/) and select an Earth Engine-enabled Cloud project. Paste [export_viirs_features_gee.js](../docs/export_viirs_features_gee.js) into a new script, leave `CHECK_ONLY = true`, and click **Run**. Expand the inventory in **Console** to see both products' image counts and indexes for all 12 months.
2. In **Assets**, open **NEW → Table Upload → CSV file**. Select [viirs_extraction_requests.csv](../data/interim/viirs_extraction_requests.csv) and choose an asset name such as `viirs_extraction_requests`. In **Advanced options**, use `longitude` for X and `latitude` for Y under WGS84. Start the upload, then wait for the ingestion to finish in **Tasks**. [Google CSV upload instructions](https://developers.google.com/earth-engine/guides/table_upload)
3. Copy the full asset ID, usually `projects/YOUR_PROJECT/assets/viirs_extraction_requests`, into `ASSET_ID`. Set `CHECK_ONLY = false`, keep `PRODUCT = 'VCMCFG'`, choose your lag, and click **Run**. The console should show 1,421 uploaded rows and 1,354 unique requests. For a first run with a single month, set `ONLY_MONTH = '2025-01'`. An empty value prepares all 12 monthly tasks.
4. Open **Tasks** and click **Run** on the desired exports. Finished CSVs appear in the **AstroGaze** folder in Google Drive. Using monthly tasks lets you retry one month independently if needed. Keep blank numeric values as null when you load the results. [Google Drive table exports](https://developers.google.com/earth-engine/apidocs/export-table-todrive)
