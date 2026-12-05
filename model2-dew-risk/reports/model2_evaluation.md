# AstroGaze Model 2 training and evaluation

Execution status is **BLOCKED_NO_VERIFIED_LABELS**.

Weather candidate rows: 3588. Collected rows: 0. Eligible labelled rows: 0.

The weather CSV has no verified telescope outcomes. Its provider, run lineage and availability times remain unknown. Weather source conflicts remain preserved in the existing cleaning outputs.

The implemented split orders whole trips 60/20/20, keeps sessions within trips, and purges older trips whose outcome windows overlap the next partition. Both classes must exist in each partition.

Training and tuning execute only after the eligibility and split checks pass. Validation average precision selects parameters. The untouched test supplies classification and calibration metrics. The baseline uses the existing AstroGaze HIGH heuristic.

Actual run results follow.

~~~json
{
  "status": "BLOCKED_NO_VERIFIED_LABELS",
  "weather_candidate_rows": 3588,
  "eligible_labelled_rows": 0,
  "collected_rows": 0,
  "features": [
    "temp_c",
    "dew_point_depression_c",
    "humidity_pct",
    "wind_speed_kmh",
    "cloud_cover_pct"
  ],
  "trained": false,
  "metrics": null,
  "blocker": "No verified direct telescope dew outcomes with as-of predictor provenance.",
  "protected_inputs_verified": 23
}
~~~

The header-only collection template is data/raw/dew_observations.csv. Append real records with verified outcomes and as-of weather/equipment evidence. UNKNOWN requires additional evidence. No model performance claim is supported until labelled observations pass these checks.
