# Real local VIIRS extraction

{
  "records": 1421,
  "in_tile": 26,
  "valid_raster_samples": 26,
  "qc_pass": 4,
  "training_eligible": 0,
  "suspect_zero_coordinates": 21,
  "coordinate_region_mismatch": 2,
  "status_counts": {
    "outside_tile": 1395,
    "suspect_zero_coordinates": 21,
    "ok": 4,
    "coordinate_region_mismatch": 1
  },
  "observation_start": "2025-01-01 00:20:00+00:00",
  "observation_end": "2025-12-30 11:40:00+00:00",
  "years": {
    "2025": 1421
  },
  "temporal_compatible": false,
  "enhanced_training_justified": false
}

Coordinates are latitude/longitude in WGS84; finite ranges checked before CRS transformation. Pixel indices come from the inverse affine transform with explicit row/column bounds. All original records, identifiers and columns are retained in order. No imputation is performed. Raw sampled zero radiance is retained.

QC: require mask-valid finite radiance, integer cf_cvg >= 3 and, where present, integer cvg >= cf_cvg. cf_cvg=0 means no usable observations, never darkness. Counts 1–2 are flagged low support. Threshold 3 is a conservative screening choice, not an accuracy calibration. Negative radiance is retained (background/noise may be negative); no log transform is applied. (0,0) remains numerically valid but is flagged suspect because supplied region labels disagree; never silently relocate observations.

All SQM dates are in 2025, matching the filename year only. Annual context is not monthly time matching and contains future information for earlier observations. The conflicting January source directory and February creation tags prevent temporal verification even for retrospective annual context. No enhanced model is fitted or published. Historical ArcGIS experiments are separate evidence and do not validate this tile.

A nonzero coordinate labelled Puerto Rico falls in southern Africa and is flagged by a broad Caribbean bounding-box screen (15–22 N, 70–60 W). This flags disagreement, not a corrected location. Spatial coverage is limited to this tile's exact audited bounds; missing/outside values stay NaN. The candidate is an extraction artifact, not a ready training dataset. See viirs_data_audit.md for full tags and checksums.

QC-passing feature summary:
```
       viirs_avg_rade9h  viirs_cf_cvg  sqm_mag_arcsec2
count          4.000000      4.000000         4.000000
mean          62.575001     12.000000        16.080000
std           15.780795      2.708013         4.270706
min           48.310001      8.000000        10.000000
25%           51.812500     11.750000        15.250000
50%           59.175001     13.000000        17.160000
75%           69.937502     13.250000        17.990000
max           83.639999     14.000000        20.000000
```

Pearson/Spearman correlations are descriptive only, with repeated sites and no temporal validation:
```
{'pearson': np.float64(-0.9561539273955137), 'spearman': np.float64(-1.0)}
```
