# SQM cleaning report

Original rows: 13,402. Retained: 1,421. Removed: 11,981. Retained Algeria rows: 1. Coordinate sites: 1,263.

The audit gives one first exclusion per source row. A measurement event is a five-decimal coordinate plus UTC minute. Conflicting readings or cloud categories exclude the entire event. Identical event readings keep the lowest lexically sorted source ID. Numeric screening uses the nominal 7–23 SQM-L range. Reported clear conditions, Sun altitude ≤ −18° and Moon altitude ≤ −1° apply to the surviving events. Astropy uses offline ephemerides with geometric topocentric altitudes at the WGS84 ellipsoid.

Zenith is the campaign instruction. Individual pointing, calibration, verified cloud conditions and station identity are unavailable. Readings are observer-reported instrument values and remain subject to source entry errors. A limited review of source notes excluded explicit cases of aurora and ambiguous pointing.
Retained readings flagged as atypical (outside 16–22): 75.

```text
                                                            rows
outcome                                                         
missing SQM reading                                        10410
retained                                                    1421
cloud cover missing or reported other than clear             531
outside nominal SQM-L range [7, 23]                          514
Sun above -18 degrees                                        374
Moon above -1 degree                                         114
aurora observed or suspected in source comment                14
conflicting readings or cloud reports for one site-minute     13
duplicate reading at one site-minute                          10
ambiguous off-zenith meter direction in source comment         1
```

## Remaining missing values

```text
                          missing  percent
measurement_id                  0     0.00
station_id                   1421   100.00
coordinate_site                 0     0.00
timestamp_utc                   0     0.00
latitude                        0     0.00
longitude                       0     0.00
reported_elevation_m            0     0.00
sqm_mag_arcsec2                 0     0.00
reported_region                 0     0.00
sqm_serial                   1421   100.00
reported_cloud_cover            0     0.00
sun_altitude_deg                0     0.00
moon_altitude_deg               0     0.00
pointing_evidence               0     0.00
measurement_quality_flag     1421   100.00
atypical_sqm_review_flag        0     0.00
source                          0     0.00
SkyComment                    396    27.87
LocationComment               409    28.78
```

## Final SQM distribution (mag/arcsec²)

```text
       sqm_mag_arcsec2
count         1421.000
mean            19.354
std              2.001
min              7.000
25%             18.361
50%             19.730
75%             20.930
max             23.000
```

[Row-level audit](cleaning_audit.csv) and [SQM histogram](cleaned_sqm.png).
