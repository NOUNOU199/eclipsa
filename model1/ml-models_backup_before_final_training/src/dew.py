"""Estimate dew risk from a weather snapshot with explicit deterministic rules."""

import argparse
from collections.abc import Mapping
from datetime import datetime, timezone
import json
import math
from pathlib import Path

VERSION = "1.0.0-rule"
WEATHER_RANGES = {
    "temperature_c": (-100, 70),
    "dew_point_c": (-120, 70),
    "relative_humidity_pct": (0, 100),
}


def utc_time(value):
    if not isinstance(value, str) or "T" not in value:
        raise ValueError("Expected an ISO 8601 timestamp with an explicit UTC offset.")
    parsed = datetime.fromisoformat(value)
    if parsed.tzinfo is None:
        raise ValueError("Timestamp needs an explicit UTC offset.")
    return parsed.astimezone(timezone.utc)


def estimate_dew_risk(record):
    """Return the DewRiskEstimate JSON contract for the supplied conditions."""
    if not isinstance(record, Mapping):
        raise ValueError("The dew-risk input must be a JSON object.")
    optional = {"valid_at_utc", "forecast_issued_at_utc", "weather_source"}
    if extra := set(record) - WEATHER_RANGES.keys() - optional:
        raise ValueError(f"Unexpected dew-risk fields: {', '.join(sorted(extra))}.")
    validity = {}
    for name in ("valid_at_utc", "forecast_issued_at_utc"):
        value = record.get(name)
        validity[name] = utc_time(value) if value is not None else None
    valid_time, issue_time = validity["valid_at_utc"], validity["forecast_issued_at_utc"]
    if valid_time and issue_time and issue_time > valid_time:
        raise ValueError("Forecast issue time must precede or equal the valid time.")
    source = record.get("weather_source")
    if source is not None and (not isinstance(source, str) or not source.strip()):
        raise ValueError("weather_source must be a nonempty string when supplied.")

    estimate = {
        "risk": "UNKNOWN", "method": "RULE_BASED", "model_version": VERSION,
        "prediction_timestamp_utc": datetime.now(timezone.utc).isoformat(),
        **{name: value.isoformat() if value else None for name, value in validity.items()},
        "weather_source": source, "dew_point_spread_c": None, "probability": None,
        "reason_codes": [],
    }
    values = {}
    for name, (lower, upper) in WEATHER_RANGES.items():
        value = record.get(name)
        if value is None:
            estimate["reason_codes"].append(f"MISSING_{name.upper()}")
        elif not isinstance(value, (int, float)) or isinstance(value, bool) or not lower <= value <= upper:
            estimate["reason_codes"].append(f"INVALID_{name.upper()}")
        else:
            values[name] = value
    if estimate["reason_codes"]:
        return estimate
    spread = values["temperature_c"] - values["dew_point_c"]
    humidity = values["relative_humidity_pct"]
    if spread < -0.5:
        estimate["reason_codes"] = ["DEW_POINT_ABOVE_AIR_TEMPERATURE"]
        return estimate
    spread = max(0, spread)  # Allow up to 0.5 °C difference from reported rounding.
    estimate["dew_point_spread_c"] = round(spread, 3)

    # These thresholds are heuristics, with separate reasons for each branch.
    if spread <= 2 or math.isclose(spread, 2, abs_tol=1e-9):
        risk, reason = "HIGH", "SPREAD_AT_MOST_2C"
    elif (spread <= 4 or math.isclose(spread, 4, abs_tol=1e-9)) and humidity >= 90:
        risk, reason = "HIGH", "SPREAD_AT_MOST_4C_AND_HUMIDITY_AT_LEAST_90"
    elif spread <= 5 or math.isclose(spread, 5, abs_tol=1e-9) or humidity >= 85:
        risk, reason = "MODERATE", "SPREAD_AT_MOST_5C_OR_HUMIDITY_AT_LEAST_85"
    else:
        risk, reason = "LOW", "WIDER_SPREAD_AND_LOWER_HUMIDITY"
    estimate.update(risk=risk, reason_codes=[reason])
    return estimate


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    source = parser.add_mutually_exclusive_group()
    source.add_argument("--input", type=Path)
    source.add_argument("--demo", "--example", action="store_true", help="Run a labelled illustrative example.")
    parser.add_argument("--temperature-c", type=float)
    parser.add_argument("--dew-point-c", type=float)
    parser.add_argument("--relative-humidity-pct", type=float)
    args = parser.parse_args()
    values = {name: getattr(args, name) for name in WEATHER_RANGES}
    if (args.demo or args.input) and any(value is not None for value in values.values()):
        parser.error("Use CLI weather fields, --input, or --demo independently.")
    try:
        if args.demo:
            record = {"temperature_c": 9.0, "dew_point_c": 7.5, "relative_humidity_pct": 90.0}
        elif args.input:
            record = json.loads(args.input.read_text(encoding="utf-8"))
        else:
            record = values
        estimate = estimate_dew_risk(record)
        if args.demo:
            estimate["run_mode"] = "DEMO"
        print(json.dumps(estimate, indent=2, allow_nan=False))
    except (OSError, ValueError, TypeError) as error:
        parser.exit(1, f"Dew-risk request failed: {error}\n")


if __name__ == "__main__":
    main()
