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


def assess_hour(record, thresholds=None):
    """Assess one supplied hourly snapshot. No interpolation or target labels."""
    if not isinstance(record, dict):
        raise ValueError("Each hourly input must be a JSON object.")
    settings = thresholds_from(thresholds)
    values, missing, invalid = {}, [], []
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
    time = None
    if record.get("timestamp_utc") is None:
        missing.append("timestamp_utc")
    else:
        try:
            time = instant(record["timestamp_utc"]).isoformat()
        except (ValueError, TypeError, OverflowError):
            invalid.append("timestamp_utc")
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

    levels = [risk["risk"] for risk in risks.values()]
    if missing or invalid:
        overall = "UNKNOWN"
        explanation = "Essential hourly inputs are missing or invalid; inspect individual risks."
    elif "HIGH" in levels:
        overall = "UNFAVORABLE"
        explanation = "At least one configured weather risk is HIGH."
    elif "MODERATE" in levels:
        overall = "MARGINAL"
        explanation = "At least one configured weather risk is MODERATE."
    else:
        overall = "FAVORABLE"
        explanation = "All supplied weather inputs meet the configured LOW-risk criteria."
    source = record.get("weather_source")
    warnings = []
    if not isinstance(source, str) or not source.strip():
        source = None
        warnings.append("Weather source was not supplied.")
    warnings.append("Source accuracy, freshness, forecasts and within-hour changes are unverified.")
    return {
        "method": "RULE_BASED", "rule_version": "1.0.0",
        "timestamp_utc": time, "weather_source": source,
        "overall_suitability": overall, "explanation": explanation, "risks": risks,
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
        result = ([assess_hour(row, settings) for row in records] if isinstance(records, list)
                  else assess_hour(records, settings))
        print(json.dumps(result, indent=2, allow_nan=False))
    except (ValueError, TypeError, OSError) as error:
        parser.exit(2, f"Conditions input error: {error}\n")


if __name__ == "__main__":
    main()

