# Model 1 · Geographic CatBoost baseline evaluation

Version `0.1.0-baseline` is a trained, tested **experimental** integration baseline. The target is the retained instrument-reported SQM in mag/arcsec². Features are latitude, longitude, observer-reported elevation and UTC month. There are no VIIRS or weather inputs. CatBoost's fixed parameters were set before the held-out evaluation. The comparator predicts the median SQM of the training set.

## Held-out results

```text
                   MAE   RMSE     R2   bias  group_macro_MAE
CatBoost         1.032  1.822 -0.242  0.294            1.633
Training median  1.063  1.640 -0.006  0.129            1.611
```

CatBoost improved these error metrics over the training median: MAE. Group-macro MAE weights each spatial group equally. Positive bias means predicted skies were darker than measured on average. MAE and RMSE are in mag/arcsec².

## Geographic split and support
Seed 42. The 80/20 split preserves groups of sites connected within 20 km. Development share: 80.0%. No group spans the split. The closest test point was 22.3 km from a training point and the median was 85.4 km. Station identity is absent from the export.

```text
       observations  spatial_groups  reported_regions  Algeria_observations
Train          1137             232                60                     0
Test            284              58                36                     1
```

Test check spans 2025-01-01 through 2025-12-27, within the same annual campaign as training. Future-year performance was not evaluated. The test fold has 20 rows from region labels absent in training. Region names mix countries and subdivisions. One cleaned Algerian reading cannot validate Algerian accuracy.

### Region labels absent in training

```text
                   MAE   RMSE     R2   bias  group_macro_MAE
CatBoost         1.133  1.343 -1.139  0.588            1.519
Training median  0.645  0.924 -0.011 -0.096            1.177
```

### Regional errors by reported label

```text
                                rows  groups     MAE    bias
reported_region                                             
United States - Missouri         162       4   0.583   0.137
Mexico                            15       5   0.572   0.038
United Kingdom                    12       3   1.080  -0.726
United States - Utah              12       1   0.876   0.876
United States - Colorado           9       1   2.118   2.118
United States - Alabama            6       5   1.121  -0.434
United States - Arizona            6       2   1.826   1.498
United States - Nevada             5       1   7.369   6.960
United States - Florida            5       1   2.877  -2.877
United States - Virginia           5       3   1.171  -0.030
Germany                            4       1   1.278  -0.762
United States - California         4       3   2.258   0.969
United States - Oregon             3       1   0.647   0.647
Italy                              3       3   1.775   1.609
Austria                            3       1   0.373  -0.373
Australia                          3       3   1.137   0.511
France                             3       3   0.716   0.238
United States - Pennsylvania       3       2   0.854   0.345
Spain                              2       2   0.988   0.903
United States - Massachusetts      2       2   0.419  -0.419
Turkey                             2       1   0.880  -0.880
Algeria                            1       1   1.363   1.363
China                              1       1   0.704  -0.704
Puerto Rico                        1       1  10.443  10.443
Hungary                            1       1   0.665  -0.665
Costa Rica                         1       1   6.604  -6.604
Israel                             1       1   2.372   2.372
Kenya                              1       1   2.891   2.891
United States - Alaska             1       1   0.101   0.101
Sweden                             1       1   0.245  -0.245
United States - North Carolina     1       1   3.706  -3.706
United States - Kentucky           1       1   2.824   2.824
United States - Tennessee          1       1   2.993  -2.993
United States - Ohio               1       1   0.742   0.742
United States - Vermont            1       1   1.743  -1.743
Vietnam                            1       1   0.071   0.071
```

## Integration limitations

Coordinates and elevation can learn broad spatial patterns but cannot distinguish local lighting, land use, or adjacent bright and dark sites. UTC month can encode campaign sampling patterns. Submitted pointings and instrument calibration were unavailable at row level. The raw site elevation has no common surveyed source. The distance indicator describes support in this split and supplies neither confidence nor uncertainty. No Bortle conversion was validated. Use for integration and comparison with a dated darkness map. A geographically independent lighting-aware dataset and an independent temporal test are needed before a service release.
