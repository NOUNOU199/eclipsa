"""Refresh the organizer's hourly samples and activate its versioned visual quiz."""

import argparse
import csv
import hashlib
import json
from datetime import UTC, datetime
from pathlib import Path

from sqlalchemy import text
from sqlalchemy.orm import Session

from app.db import engine
from app.import_catalog import PRESET_FILE

WEATHER_FILE = "hourly_weather_lunar_ephemeris_6000.csv"
FIELDS = {
    "temperatureC": "temp_c",
    "dewPointC": "dew_point_c",
    "cloudCoverPct": "cloud_cover_pct",
    "windSpeedKmh": "wind_speed_kmh",
    "humidityPct": "humidity_pct",
    "sunAltitudeDeg": "sun_altitude_deg",
    "moonIlluminationPct": "moon_illumination_pct",
    "moonAltitudeDeg": "moon_altitude_deg",
    "moonRaDeg": "moon_ra_deg",
    "moonDecDeg": "moon_dec_deg",
}


def organizer_time(raw: str) -> datetime:
    if raw.isdigit():
        return datetime.fromtimestamp(int(raw), UTC)
    instant = datetime.fromisoformat(raw.replace("/", "-"))
    return (
        instant.replace(tzinfo=UTC)
        if instant.tzinfo is None
        else instant.astimezone(UTC)
    )


def refresh(directory: Path):
    questions = json.loads((directory / PRESET_FILE).read_text())[
        "visual_bortle_estimator_questions"
    ]
    content = json.dumps(questions, sort_keys=True)
    version = hashlib.sha256(content.encode()).hexdigest()
    with (directory / WEATHER_FILE).open(newline="") as file:
        rows = [
            {
                "region": r["region_id"],
                "name": r["region_name"],
                "lat": float(r["lat"]),
                "lon": float(r["lon"]),
                "at": organizer_time(r["timestamp"]),
                "raw": r["timestamp"],
                "data": json.dumps(
                    {k: float(r[v]) if r[v] else None for k, v in FIELDS.items()},
                    allow_nan=False,
                ),
            }
            for r in csv.DictReader(file)
        ]
    if not rows or not questions:
        raise ValueError("Empty organizer input")
    with Session(engine()) as db, db.begin():
        db.execute(text("SELECT pg_advisory_xact_lock(53910613)"))
        db.execute(text("DELETE FROM weather_samples"))
        db.execute(
            text(
                "INSERT INTO weather_samples VALUES (:region,:name,:lat,:lon,:at,:raw,CAST(:data AS jsonb))"
            ),
            rows,
        )
        db.execute(text("UPDATE quizzes SET active=false WHERE active"))
        db.execute(
            text(
                "INSERT INTO quizzes VALUES(:version,CAST(:questions AS jsonb),true) ON CONFLICT(version) DO UPDATE SET active=true"
            ),
            {"version": version, "questions": content},
        )
    return {
        "samples": len(rows),
        "regions": len({r["region"] for r in rows}),
        "quizVersion": version,
    }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--data-dir", type=Path, default=Path("../data/organizer"))
    print(json.dumps(refresh(parser.parse_args().data_dir)))
