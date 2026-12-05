"""Hourly weather suitability assessment with configurable deterministic rules."""
import argparse
import json
import math
import sys

from .predict import instant

DEFAULT_THRESHOLDS = {
    "cloud_cover_pct": [25, 70],
    "precipitation_mm_1h": [0, 0.5],
    "humidity_pct": [85, 95],
    "wind_speed_kmh": [15, 30],
    "dew_point_depression_c": [2, 5],
    "temperature_c": [-10, 0, 30, 40],
}
BOUNDS = {
    "temp_c": (-100, 70), "dew_point_c": (-120, 70),
    "humidity_pct": (0, 100), "cloud_cover_pct": (0, 100),
    "wind_speed_kmh": (0, 500), "precipitation_mm_1h": (0, 2000),
}
UNITS = {
    "cloud_cover": "%", "precipitation": "mm/1h", "temperature": "°C",
    "humidity": "%", "dew": "°C", "wind": "km/h",
}
DEFAULT_FRESHNESS_POLICY = {"max_age_hours": 6.0, "providers": {}}
WEATHER_KINDS = {"OBSERVATION", "FORECAST", "ORGANIZER", "ESTIMATE", "UNKNOWN"}


def freshness_policy_from(overrides=None):
    """Validate the default freshness limit and optional provider-specific limits."""
    if overrides is not None and not isinstance(overrides, dict):
        raise ValueError("Freshness policy must be a JSON object.")
    unknown = set(overrides or {}) - {"max_age_hours", "providers"}
    if unknown:
        raise ValueError(f"Unknown freshness policy fields: {sorted(unknown)}")
    max_age = (overrides or {}).get("max_age_hours", DEFAULT_FRESHNESS_POLICY["max_age_hours"])
    if isinstance(max_age, bool) or not isinstance(max_age, (int, float)) or not math.isfinite(max_age) or max_age <= 0:
        raise ValueError("max_age_hours must be a positive finite number.")
    providers = (overrides or {}).get("providers", {})
    if not isinstance(providers, dict):
        raise ValueError("Freshness providers must be a JSON object.")
    checked = {}
    for name, hours in providers.items():
        if not isinstance(name, str) or not name.strip():
            raise ValueError("Freshness provider names must be non-empty strings.")
        if isinstance(hours, bool) or not isinstance(hours, (int, float)) or not math.isfinite(hours) or hours <= 0:
            raise ValueError(f"Freshness limit for {name} must be a positive finite number.")
        checked[name.strip().lower()] = float(hours)
    return {"max_age_hours": float(max_age), "providers": checked}


def max_age_hours_for(source, policy):
    if not source:
        return policy["max_age_hours"]
    normalized = source.strip().lower()
    for name, hours in policy["providers"].items():
        if name == normalized or name in normalized:
            return hours
    return policy["max_age_hours"]


def thresholds_from(overrides=None):
    """Validate partial overrides and return fresh lists."""
    if overrides is not None and not isinstance(overrides, dict):
        raise ValueError("Threshold overrides must be a JSON object.")
    settings = {key: list(value) for key, value in DEFAULT_THRESHOLDS.items()}
    for name, values in (overrides or {}).items():
        if name not in settings:
            raise ValueError(f"Unknown threshold: {name}")
        if not isinstance(values, list) or len(values) != len(settings[name]):
            raise ValueError(f"Invalid threshold list for {name}")
        if any(isinstance(v, bool) or not isinstance(v, (int, float)) or not math.isfinite(v)
               for v in values):
            raise ValueError(f"Thresholds must be finite numbers: {name}")
        if any(left >= right for left, right in zip(values, values[1:])):
            raise ValueError(f"Thresholds must be strictly increasing: {name}")
        bounds = BOUNDS.get(name, (0, 170))
        if name == "temperature_c":
            bounds = BOUNDS["temp_c"]
        if values[0] < bounds[0] or values[-1] > bounds[1]:
            raise ValueError(f"Thresholds outside input bounds: {name}")
        settings[name] = list(values)
    return settings


def assess_hour(record, thresholds=None, freshness_policy=None):
    """Assess one supplied hourly snapshot. No interpolation or target labels."""
    if not isinstance(record, dict):
        raise ValueError("Each hourly input must be a JSON object.")
    settings = thresholds_from(thresholds)
    policy = freshness_policy_from(freshness_policy)
    values, missing, invalid, warnings = {}, [], [], []
    for name, (lower, upper) in BOUNDS.items():
        value = record.get(name)
        if value is None:
            missing.append(name)
            values[name] = None
        elif (isinstance(value, bool) or not isinstance(value, (float, int))
              or not math.isfinite(value) or not lower <= value <= upper):
            invalid.append(name)
            values[name] = None
        else:
            values[name] = value

    def optional_time(name, *, required=False):
        raw = record.get(name)
        if raw is None:
            if required:
                missing.append(name)
            return None
        try:
            return instant(raw)
        except (ValueError, TypeError, OverflowError):
            invalid.append(name)
            return None

    time = optional_time("timestamp_utc", required=True)
    requested = optional_time("requested_observation_time_utc") or time
    as_of = optional_time("as_of_utc")
    issued = optional_time("weather_issued_at_utc")
    retrieved = optional_time("weather_retrieved_at_utc")
    valid_from = optional_time("weather_valid_from_utc")
    valid_to = optional_time("weather_valid_to_utc")

    raw_kind = record.get("weather_kind")
    if raw_kind is None:
        kind = "UNKNOWN"
    elif not isinstance(raw_kind, str) or raw_kind.strip().upper() not in WEATHER_KINDS:
        invalid.append("weather_kind")
        kind = "UNKNOWN"
    else:
        kind = raw_kind.strip().upper()
    run_id = record.get("forecast_run_id")
    forecast_run_missing = kind == "FORECAST" and (
        not isinstance(run_id, str) or not run_id.strip()
    )

    source = record.get("weather_source")
    if not isinstance(source, str) or not source.strip():
        source = None
        warnings.append("Weather source was not supplied.")

    temperature, dew_point = values["temp_c"], values["dew_point_c"]
    gap = None
    if temperature is not None and dew_point is not None:
        if dew_point > temperature:
            invalid.append("dew_point_above_temperature")
        else:
            gap = temperature - dew_point

    risks = {}

    def add(name, value, level, explanation):
        risks[name] = {
            "risk": level, "value": value, "unit": UNITS[name], "explanation": explanation,
        }

    for name, field in [
        ("cloud_cover", "cloud_cover_pct"), ("precipitation", "precipitation_mm_1h"),
        ("humidity", "humidity_pct"), ("wind", "wind_speed_kmh"),
    ]:
        value = values[field]
        low, high = settings[field]
        if value is None:
            add(name, None, "UNKNOWN", f"{field} is missing or invalid.")
        else:
            # Zero measured precipitation remains LOW under the default [0, 0.5] rule.
            risk = "LOW" if value <= low else "HIGH" if value >= high else "MODERATE"
            add(name, value, risk,
                f"{field}={value}; LOW at or below {low}, HIGH at or above {high}.")
    if temperature is None:
        add("temperature", None, "UNKNOWN", "Air temperature is missing or invalid.")
    else:
        extreme_cold, cold, hot, extreme_hot = settings["temperature_c"]
        level = ("HIGH" if temperature <= extreme_cold or temperature >= extreme_hot
                 else "MODERATE" if temperature < cold or temperature > hot else "LOW")
        add("temperature", temperature, level,
            f"Configured preferred air-temperature interval is {cold} to {hot} °C; "
            f"HIGH at or below {extreme_cold} or at or above {extreme_hot} °C.")
    if gap is None:
        add("dew", None, "UNKNOWN", "A consistent temperature and dew-point pair is required.")
    else:
        high, moderate = settings["dew_point_depression_c"]
        level = "HIGH" if gap <= high else "MODERATE" if gap <= moderate else "LOW"
        add("dew", gap, level,
            f"Air-temperature minus dew-point gap is {gap:g} °C; HIGH at or below {high}, "
            f"MODERATE through {moderate}. Optical surface temperature is unmeasured.")

    max_age = max_age_hours_for(source, policy)
    freshness_status, age_hours = "UNKNOWN", None
    if as_of is None:
        warnings.append("Weather as-of or retrieval time is missing; freshness is unverified.")
    else:
        reference = (issued or retrieved) if kind == "FORECAST" else (retrieved or issued)
        if reference is None:
            warnings.append("Weather issue and retrieval times are missing; freshness is unverified.")
        else:
            age_hours = (as_of - reference).total_seconds() / 3600
            if age_hours < 0:
                freshness_status = "FUTURE"
                warnings.append("Weather was not available at the requested as-of time.")
            elif age_hours > max_age:
                freshness_status = "STALE"
                warnings.append(
                    f"Weather is stale: {age_hours:g} hours old exceeds the {max_age:g}-hour limit."
                )
            else:
                freshness_status = "FRESH"
    if forecast_run_missing:
        warnings.append("Forecast run ID was not supplied; forecast provenance is unverified.")

    if valid_from is not None and valid_to is not None and valid_from > valid_to:
        invalid.extend(["weather_valid_from_utc", "weather_valid_to_utc"])
        coverage_status = "UNKNOWN"
    elif requested is None:
        coverage_status = "UNKNOWN"
        warnings.append("Requested observation time is missing; weather coverage is unverified.")
    elif valid_from is not None or valid_to is not None:
        start_ok = valid_from is None or requested >= valid_from
        end_ok = valid_to is None or requested <= valid_to
        coverage_status = "COVERED" if start_ok and end_ok else "OUTSIDE"
        if coverage_status == "OUTSIDE":
            warnings.append("Weather validity does not cover the requested observation time.")
        elif valid_from is None or valid_to is None:
            warnings.append("Only one weather coverage bound was supplied.")
    elif kind == "FORECAST":
        coverage_status = "UNKNOWN"
        warnings.append("Forecast coverage window was not supplied.")
    else:
        coverage_status = "NOT_PROVIDED"

    levels = [risk["risk"] for risk in risks.values()]
    if missing or invalid:
        overall = "UNKNOWN"
        explanation = "Essential hourly inputs are missing or invalid; inspect individual risks."
    elif coverage_status == "OUTSIDE":
        overall = "UNKNOWN"
        explanation = "Weather validity does not cover the requested observation time."
    elif freshness_status == "FUTURE":
        overall = "UNKNOWN"
        explanation = "Weather was not available at the requested as-of time."
    elif "HIGH" in levels:
        overall = "UNFAVORABLE"
        explanation = "At least one configured weather risk is HIGH."
    elif "MODERATE" in levels:
        overall = "MARGINAL"
        explanation = "At least one configured weather risk is MODERATE."
    else:
        overall = "FAVORABLE"
        explanation = "All supplied weather inputs meet the configured LOW-risk criteria."

    if missing or invalid:
        suitability_status = "UNKNOWN"
    elif coverage_status == "OUTSIDE" or freshness_status in {"STALE", "FUTURE"}:
        suitability_status = "UNKNOWN"
    elif (freshness_status != "FRESH" or coverage_status == "UNKNOWN" or kind == "UNKNOWN"
          or forecast_run_missing or source is None):
        suitability_status = "PROVISIONAL"
    else:
        suitability_status = "CONFIRMED"

    warnings.append("Source accuracy, forecast representativeness and within-hour changes remain unverified.")
    return {
        "method": "RULE_BASED", "rule_version": "1.0.0",
        "timestamp_utc": time.isoformat() if time is not None else None,
        "weather_source": source, "weather_kind": kind,
        "weather_suitability_status": suitability_status,
        "overall_suitability": overall, "explanation": explanation, "risks": risks,
        "freshness": {
            "status": freshness_status, "age_hours": age_hours,
            "max_age_hours": max_age,
            "as_of_utc": as_of.isoformat() if as_of is not None else None,
            "issued_at_utc": issued.isoformat() if issued is not None else None,
            "retrieved_at_utc": retrieved.isoformat() if retrieved is not None else None,
        },
        "coverage": {
            "status": coverage_status,
            "requested_observation_time_utc": requested.isoformat() if requested is not None else None,
            "valid_from_utc": valid_from.isoformat() if valid_from is not None else None,
            "valid_to_utc": valid_to.isoformat() if valid_to is not None else None,
        },
        "data_quality": {
            "status": "INCOMPLETE" if missing else "INVALID" if invalid else "COMPLETE",
            "missing_fields": missing, "invalid_fields": invalid, "warnings": warnings,
        },
        "thresholds": settings,
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", default="-", help="JSON object or array file; '-' reads stdin")
    parser.add_argument("--config", help="JSON file with partial threshold overrides")
    parser.add_argument("--freshness-config", help="JSON file with max_age_hours or provider limits")
    args = parser.parse_args()
    try:
        if args.input == "-":
            records = json.load(sys.stdin)
        else:
            with open(args.input, encoding="utf-8-sig") as file:
                records = json.load(file)
        settings = None
        if args.config:
            with open(args.config, encoding="utf-8-sig") as file:
                settings = json.load(file)
        policy = None
        if args.freshness_config:
            with open(args.freshness_config, encoding="utf-8-sig") as file:
                policy = json.load(file)
        result = ([assess_hour(row, settings, policy) for row in records]
                  if isinstance(records, list) else assess_hour(records, settings, policy))
        print(json.dumps(result, indent=2, allow_nan=False))
    except (ValueError, TypeError, OSError) as error:
        parser.exit(2, f"Conditions input error: {error}\n")


if __name__ == "__main__":
    main()

