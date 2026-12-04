# ArcGIS VIIRS extraction report

Run scope: **full dataset**. Product: VIIRS Nighttime Lights Monthly Cloud-Free Composite (VCMSLCFG). Source: [NighttimeLightsMDNB ImageServer](https://di-lawimagery1.img.arcgis.com/arcgis/rest/services/NighttimeLightsMDNB/ImageServer). This is a beta service. Availability, catalog contents and response behavior can change.

Original measurement rows: **1,421**. Unique request IDs: **1,354**. Invalid coordinates in inventory: **11**. Unique rows in this run: **1,354**. Success: **1231**. NoData: **6**. Failed requests: **106** (including unverified monthly rasters). Out-of-scope measurement rows retained as NOT_RUN: **0**.

## Results by month

```text
extraction_status  requests_in_input  INVALID_SUSPECT_COORDINATE  MISSING_MONTHLY_RASTER  NODATA  SUCCESS
year_month                                                                                               
2025-01                           84                           1                       0       0       83
2025-02                          115                           1                       0       6      108
2025-03                          125                           1                       0       0      124
2025-04                          136                           1                       0       0      135
2025-05                           45                           0                       0       0       45
2025-06                           60                           1                       0       0       59
2025-07                          166                           1                       0       0      165
2025-08                          147                           1                       0       0      146
2025-09                          144                           1                       0       0      143
2025-10                          123                           1                       0       0      122
2025-11                          107                           1                     106       0        0
2025-12                          102                           1                       0       0      101
```

## Verified catalog metadata

```text
                            status raster_id                                                    raster_name raster_year raster_month      raster_start_date_utc        raster_end_date_utc      composite_created_utc                                                  catalog_names
year_month                                                                                                                                                                                                                                                                          
2025-01                   VERIFIED     132.0  SVDNB_npp_20250101-20250131_global_vcmslcfg_v10_c202502181200      2025.0          1.0  2025-01-01T12:00:00+00:00  2025-01-31T12:00:00+00:00  2025-02-18T12:00:00+00:00  SVDNB_npp_20250101-20250131_global_vcmslcfg_v10_c202502181200
2025-02                   VERIFIED     133.0  SVDNB_npp_20250201-20250228_global_vcmslcfg_v10_c202503122200      2025.0          2.0  2025-02-01T12:00:00+00:00  2025-02-28T12:00:00+00:00  2025-03-12T22:00:00+00:00  SVDNB_npp_20250201-20250228_global_vcmslcfg_v10_c202503122200
2025-03                   VERIFIED     134.0  SVDNB_npp_20250301-20250331_global_vcmslcfg_v10_c202504200700      2025.0          3.0  2025-03-01T12:00:00+00:00  2025-03-31T12:00:00+00:00  2025-04-20T07:00:00+00:00  SVDNB_npp_20250301-20250331_global_vcmslcfg_v10_c202504200700
2025-04                   VERIFIED     135.0  SVDNB_npp_20250401-20250430_global_vcmslcfg_v10_c202505141200      2025.0          4.0  2025-04-01T12:00:00+00:00  2025-04-30T12:00:00+00:00  2025-05-14T12:00:00+00:00  SVDNB_npp_20250401-20250430_global_vcmslcfg_v10_c202505141200
2025-05                   VERIFIED     136.0  SVDNB_npp_20250501-20250531_global_vcmslcfg_v10_c202506111200      2025.0          5.0  2025-05-01T12:00:00+00:00  2025-05-31T12:00:00+00:00  2025-06-11T12:00:00+00:00  SVDNB_npp_20250501-20250531_global_vcmslcfg_v10_c202506111200
2025-06                   VERIFIED     137.0  SVDNB_npp_20250601-20250630_global_vcmslcfg_v10_c202507171500      2025.0          6.0  2025-06-01T12:00:00+00:00  2025-06-30T12:00:00+00:00  2025-07-17T15:00:00+00:00  SVDNB_npp_20250601-20250630_global_vcmslcfg_v10_c202507171500
2025-07                   VERIFIED     138.0  SVDNB_npp_20250701-20250731_global_vcmslcfg_v10_c202508181000      2025.0          7.0  2025-07-01T12:00:00+00:00  2025-07-31T12:00:00+00:00  2025-08-18T10:00:00+00:00  SVDNB_npp_20250701-20250731_global_vcmslcfg_v10_c202508181000
2025-08                   VERIFIED     139.0  SVDNB_npp_20250801-20250831_global_vcmslcfg_v10_c202509091100      2025.0          8.0  2025-08-01T12:00:00+00:00  2025-08-31T12:00:00+00:00  2025-09-09T11:00:00+00:00  SVDNB_npp_20250801-20250831_global_vcmslcfg_v10_c202509091100
2025-09                   VERIFIED     140.0  SVDNB_npp_20250901-20250930_global_vcmslcfg_v10_c202510142200      2025.0          9.0  2025-09-01T12:00:00+00:00  2025-09-30T12:00:00+00:00  2025-10-14T22:00:00+00:00  SVDNB_npp_20250901-20250930_global_vcmslcfg_v10_c202510142200
2025-10                   VERIFIED     141.0  SVDNB_npp_20251001-20251031_global_vcmslcfg_v10_c202511071000      2025.0         10.0  2025-10-01T12:00:00+00:00  2025-10-31T12:00:00+00:00  2025-11-07T10:00:00+00:00  SVDNB_npp_20251001-20251031_global_vcmslcfg_v10_c202511071000
2025-11     MISSING_MONTHLY_RASTER                                                                                                                                                                                                                                                  
2025-12                   VERIFIED     142.0  SVDNB_npp_20251201-20251231_global_vcmslcfg_v10_c202602181000      2025.0         12.0  2025-12-01T12:00:00+00:00  2025-12-31T12:00:00+00:00  2026-02-18T10:00:00+00:00  SVDNB_npp_20251201-20251231_global_vcmslcfg_v10_c202602181000
```

## Missing satellite values (%)

```text
                        run_unique_missing_pct  all_measurement_rows_missing_pct
avg_radiance_nw_cm2_sr                    9.08                              9.57
cf_cvg_days                               8.64                              9.15
```

Nearest-neighbor point sampling uses WGS84 coordinates and the verified raster ID. Only VCMSLCFG is eligible. Clouds, illumination and footprint gaps can reduce coverage. Radiance with zero or missing cloud-free coverage is unavailable. Observed zero coverage is retained as a count. No neighborhood statistics were calculated. The 0,0 requests remain flagged and were excluded from sampling. Missing percentages across measurement rows include out-of-scope rows.

Temporal policy: **SAME_MONTH_RETROSPECTIVE**. The composite creation timestamp comes from the raster name. This timestamp does not establish when the composite first became publicly available. The same-month composite can include nights after an SQM observation and cannot automatically be used for live predictions.

Outputs: [unique requests](../data/processed/viirs_features_unique.csv) and [measurement join](../data/processed/training_data_with_viirs.csv).
