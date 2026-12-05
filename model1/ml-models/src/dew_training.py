"""Prepare verified telescope dew labels and optionally fit an offline LightGBM candidate."""

import argparse
from collections import Counter
from datetime import datetime, timedelta, timezone
import json
from pathlib import Path

import pandas as pd

from .dew import WEATHER_RANGES, estimate_dew_risk, utc_time
from .model import write_json
from .sqm import MODELS, ROOT

SCHEMA = ROOT / "docs" / "dew_field_observation.schema.json"
FEATURES = [*WEATHER_RANGES, "dew_point_spread_c", "wind_kmh"]
MIN_LABELS = 60


def load_verified(path):
    from jsonschema import Draft202012Validator, FormatChecker

    validator = Draft202012Validator(json.loads(SCHEMA.read_text(encoding="utf-8")),
                                     format_checker=FormatChecker())
    reasons, rows = Counter(), []
    ids, windows = set(), set()
    with path.open(encoding="utf-8-sig") as file:
        for number, line in enumerate(file, 1):
            if not line.strip():
                continue
            try:
                report = json.loads(line)
                error = next(validator.iter_errors(report), None)
                if error is not None:
                    raise ValueError(f"{error.json_path}: {error.message}")
                start = utc_time(report["prediction_time_utc"])
                end = utc_time(report["window_end_utc"])
                reported = utc_time(report["reported_at_utc"])
                event = utc_time(report["event_at_utc"]) if report.get("event_at_utc") is not None else None
                weather = report["weather"]
                issued, valid = (utc_time(weather[name]) for name in ("issued_at_utc", "valid_at_utc"))
            except (ValueError, TypeError) as error:
                raise ValueError(f"Field report line {number}: {error}") from error
            key = (report["trip_id"], report["equipment_id"], start)
            if report["observation_id"] in ids or key in windows:
                raise ValueError(f"Duplicate report ID or equipment window at line {number}.")
            ids.add(report["observation_id"])
            windows.add(key)

            label = report["outcome"]
            if not report["approved_for_training"]:
                reason = "no_training_approval"
            elif (label == "UNKNOWN" or report["evidence"] != "DIRECT_OPTICS_INSPECTION"
                  or report["verification_status"] != "VERIFIED"):
                reason = "no_independent_verified_outcome"
            elif report["optics_dry_at_start"] is not True:
                reason = "dry_optics_at_start_unverified"
            elif end - start != timedelta(minutes=30) or reported < end:
                reason = "invalid_observation_window"
            elif label == "YES" and (event is None or not start < event <= end):
                reason = "event_time_outside_prediction_window"
            elif label == "NO" and (not report["full_window_observed"] or event is not None):
                reason = "negative_requires_complete_window"
            elif issued > start or not start <= valid <= end:
                reason = "weather_not_available_for_prediction_window"
            else:
                snapshot = {name: weather[name] for name in WEATHER_RANGES}
                rule = estimate_dew_risk(snapshot)
                if rule["risk"] == "UNKNOWN":
                    reason = "missing_or_invalid_weather"
                else:
                    rows.append({
                        **snapshot, "wind_kmh": weather.get("wind_kmh"),
                        "dew_point_spread_c": rule["dew_point_spread_c"],
                        "rule_risk": rule["risk"], "dew_event": int(label == "YES"),
                        "prediction_time": start, "window_end": end,
                        "site_id": report["site_id"], "trip_id": report["trip_id"],
                    })
                    reason = "eligible"
            reasons[reason] += 1
    return pd.DataFrame(rows), dict(reasons)


def chronological_holdout(rows):
    if len(rows) < MIN_LABELS:
        raise ValueError(f"Need at least {MIN_LABELS} eligible field labels. Found {len(rows)}.")
    rows = rows.sort_values("prediction_time")
    cutoff = rows.iloc[int(len(rows) * 0.8)]["prediction_time"]
    test = rows[rows["prediction_time"].ge(cutoff)]
    train = rows[rows["prediction_time"].lt(cutoff) & rows["window_end"].le(cutoff)
                 & ~rows["site_id"].isin(test["site_id"]) & ~rows["trip_id"].isin(test["trip_id"])]
    for name, part, minimum in (("train", train, 10), ("test", test, 5)):
        if part["site_id"].nunique() < 2 or part["dew_event"].value_counts().reindex([0, 1], fill_value=0).min() < minimum:
            raise ValueError(f"The chronological unseen-site {name} split needs two sites and {minimum} of each class.")
    return train, test


def fit_candidate(train, test, counts):
    from lightgbm import LGBMClassifier
    from sklearn.metrics import average_precision_score, brier_score_loss, precision_score, recall_score

    candidate = LGBMClassifier(n_estimators=150, num_leaves=7, learning_rate=0.05, random_state=42, verbosity=-1)
    candidate.fit(train[FEATURES].astype(float), train["dew_event"])
    probability = candidate.predict_proba(test[FEATURES].astype(float))[:, 1]
    truth = test["dew_event"]

    def metrics(predicted):
        return {
            "precision": float(precision_score(truth, predicted, zero_division=0)),
            "recall": float(recall_score(truth, predicted, zero_division=0)),
            "false_alarm_rate": float(predicted[truth.eq(0)].mean()),
        }

    results = {
        "status": "EXPERIMENTAL", "model_version": "0.1.0-dew-candidate",
        "trained_at_utc": datetime.now(timezone.utc).isoformat(),
        "labels": counts, "train": len(train), "test": len(test),
        "features": FEATURES, "threshold": 0.5,
        "LightGBM": {**metrics(probability >= 0.5), "average_precision": float(average_precision_score(truth, probability)),
                     "brier_score": float(brier_score_loss(truth, probability))},
        "Rule HIGH only": metrics(test["rule_risk"].eq("HIGH")),
    }
    MODELS.mkdir(exist_ok=True)
    candidate.booster_.save_model(str(MODELS / "lightgbm_dew_candidate.txt"))
    write_json(MODELS / "lightgbm_dew_candidate.json", results)
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--reports", type=Path, help="JSON Lines export matching the dew field observation schema.")
    parser.add_argument("--fit", action="store_true", help="Fit only after verified label and holdout checks pass.")
    args = parser.parse_args()
    if args.reports is None:
        parser.exit(2, "Dew training awaiting field reports. No LightGBM model was fitted.\n")
    try:
        rows, counts = load_verified(args.reports)
        print(json.dumps(counts, sort_keys=True))
        train, test = chronological_holdout(rows)
        if args.fit:
            print(json.dumps(fit_candidate(train, test, counts), indent=2))
        else:
            print(f"Label gate passed with {len(train)} training and {len(test)} holdout rows. No model was fitted.")
    except (ImportError, OSError, ValueError) as error:
        parser.exit(2, f"Dew candidate unavailable: {error}\n")


if __name__ == "__main__":
    main()
