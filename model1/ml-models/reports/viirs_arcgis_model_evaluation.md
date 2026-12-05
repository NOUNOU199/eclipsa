# Model 1 · Retrospective ArcGIS VIIRS CatBoost

Version `0.2.0-viirs-retrospective`. This is a **same-month retrospective experiment**. Features include coordinates, reported elevation, UTC month, point radiance and cloud-free days. The preserved geographic split assigns membership before selecting successfully matched rows. Both CatBoost variants use the same fixed parameters and matched training rows. All metrics use the same matched test rows.

Training: **1030 of 1137** rows, 215 groups. Test: **255 of 284** rows, 53 groups. Closest test location to a training point: 22.3 km. The matched train/test data contains 0 / 1 Algerian observations.

## Held-out scores

```text
                        MAE    RMSE      R2    bias  group_macro_MAE
VIIRS CatBoost       0.8208  1.5389  0.1551  0.2507           0.9893
Geographic CatBoost  1.0815  1.8777 -0.2579  0.2591           1.6270
Training median      1.0864  1.6794 -0.0062  0.1322           1.6281
```

MAE and RMSE are in mag/arcsec². Positive bias means the model predicted darker skies. Group-macro MAE weights each geographic group equally.

## Unseen region labels (18 test rows)

```text
                        MAE    RMSE      R2    bias  group_macro_MAE
VIIRS CatBoost       0.3349  0.4339  0.7966 -0.0666           0.4749
Geographic CatBoost  0.8761  1.0393 -0.1672  0.7069           1.2016
Training median      0.6778  0.9641 -0.0043 -0.0633           1.2696
```
## Extraction coverage by measurement

```text
                            rows
SUCCESS                     1285
MISSING_MONTHLY_RASTER       109
INVALID_SUSPECT_COORDINATE    21
NODATA                         6
```

## Example held-out output

Measurement 327647: predicted **20.110 mag/arcsec²**, measured **20.270 mag/arcsec²**.

## Limits

The match filter can change the evaluated population. Single-year sampling limits generalization over time and regional accuracy is unevenly supported. The beta service supplies point pixels. Same-month composites can contain nights after the observation and were created after the composite period. These results do not validate live predictions, calibrated intervals or Bortle classes.
