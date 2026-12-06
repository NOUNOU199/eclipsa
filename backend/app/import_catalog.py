"""Import versioned organizer assets as a single transaction."""

import argparse
import csv
import json
from collections import defaultdict
from pathlib import Path
from typing import Any
from uuid import NAMESPACE_URL, uuid5

from sqlalchemy import text
from sqlalchemy.orm import Session

from .db import engine
from .equipment import Gear
from .sites import SiteData

STAR_FILE = "bright_stars_catalog_15000.csv"
DSO_FILE = "deep_sky_objects_5000.csv"
SITE_FILE = "dark_sky_sites_5000.json"
PRESET_FILE = "equipment_and_bortle_quiz.json"


def number(value: str) -> float | None:
    return float(value) if value else None


def targets(path: Path, stars: bool):
    with path.open(newline="", encoding="utf-8-sig") as file:
        for row in csv.DictReader(file):
            key = row["star_id" if stars else "dso_id"]
            name = row.get("common_name") or None
            data = {
                "commonName": name,
                "raDegrees": float(row["ra_deg"]),
                "decDegrees": float(row["dec_deg"]),
                "apparentMagnitude": number(row["vmag"]),
                "objectType": "Star" if stars else row["object_type"],
            }
            if stars:
                data["spectralType"] = row["spectral_type"] or None
            else:
                data["angularSizeArcmin"] = number(row["angular_size_arcmin"])
                data["recommendedExposureMinutes"] = (
                    int(row["recommended_exposure_min"])
                    if row["recommended_exposure_min"]
                    else None
                )
            yield {"source_id": key, "name": name or key, "data": data}


def sites(path: Path):
    for row in json.loads(path.read_text()):
        sectors = [
            {
                "azimuthFromDeg": s["az_from"],
                "azimuthToDeg": s["az_to"],
                "minimumClearAltitudeDeg": s["min_alt_deg"],
            }
            for s in row["horizon_obstructions"]
        ]
        data = SiteData.model_validate(
            {
                "elevationMeters": row["elevation_m"],
                "estimatedBortle": row["estimated_bortle"],
                "bortleSource": SITE_FILE
                if row["estimated_bortle"] is not None
                else None,
                "roadAccess": row["road_access"] or None,
                "groundType": row["ground_type"] or None,
                "safetyRating": row["safety_rating"] or None,
                "notes": row["notes"] or None,
                "horizonSectors": sectors,
                "skylineCoverage": "partial" if sectors else "unknown",
            }
        )
        yield {
            "source_id": row["site_id"],
            "name": row["name"],
            "lat": row["lat"],
            "lon": row["lon"],
            "data": data.model_dump(),
        }


def presets(path: Path):
    instruments = {
        "EQ-EYE": "nakedEye",
        "EQ-BINO": "binoculars",
        "EQ-REFR": "telescope",
        "EQ-NEWT": "telescope",
    }
    for row in json.loads(path.read_text())["equipment_profiles"]:
        gear = Gear.model_validate(
            {
                "instrumentType": instruments[row["profile_id"]],
                "apertureMm": row["aperture_mm"],
                "focalLengthMm": row["focal_length_mm"],
                "mountType": row["mount_type"],
                "windThresholdKmh": row["max_safe_wind_kmh"],
                "slewSeconds": row["slew_time_sec"],
                "flipRequired": row.get("meridian_flip_required"),
            }
        )
        yield {
            "source_id": row["profile_id"],
            "name": row["label"],
            "data": gear.model_dump(),
        }


def sync_source(db: Session, table: str, source: str, rows) -> dict[str, Any]:
    groups: dict[str, list[dict]] = defaultdict(list)
    for row in rows:
        groups[row["source_id"]].append(row)
    columns = ["source_id", "name", "data"] + (
        ["lon", "lat"] if table == "sites" else []
    )
    existing = {
        r["source_id"]: dict(r)
        for r in db.execute(
            text(f"SELECT {','.join(columns)} FROM {table} WHERE source=:source"),
            {"source": source},
        ).mappings()
    }
    changes = []
    inserted = updated = skipped = conflicting = 0
    conflicts = []
    for key, group in groups.items():
        first = group[0]
        if any(row != first for row in group):
            conflicting += len(group)
            conflicts.append(key)
            continue
        skipped += len(group) - 1
        if first == existing.get(key):
            skipped += 1
            continue
        if key in existing:
            updated += 1
        else:
            inserted += 1
        changes.append(
            {
                **first,
                "id": uuid5(NAMESPACE_URL, f"astrogaze:{source}:{key}"),
                "source": source,
                "data": json.dumps(first["data"], allow_nan=False),
            }
        )
    if changes:
        names = ["id", "source", *columns]
        values = ["CAST(:data AS jsonb)" if c == "data" else ":" + c for c in names]
        updates = [f"{c}=excluded.{c}" for c in columns if c != "source_id"]
        db.execute(
            text(
                f"INSERT INTO {table} ({','.join(names)}) VALUES ({','.join(values)}) ON CONFLICT(source,source_id) DO UPDATE SET {','.join(updates)}"
            ),
            changes,
        )
    return {
        "inserted": inserted,
        "updated": updated,
        "skipped": skipped,
        "conflicting": conflicting,
        "conflictIds": sorted(conflicts),
    }


def import_catalog(directory: Path):
    with Session(engine()) as db, db.begin():
        db.execute(text("SELECT pg_advisory_xact_lock(53910612)"))
        return {
            file: sync_source(db, table, file, rows)
            for file, table, rows in [
                (STAR_FILE, "targets", targets(directory / STAR_FILE, True)),
                (DSO_FILE, "targets", targets(directory / DSO_FILE, False)),
                (SITE_FILE, "sites", sites(directory / SITE_FILE)),
                (PRESET_FILE, "presets", presets(directory / PRESET_FILE)),
            ]
        }


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--data-dir", type=Path, default=Path("../data/organizer"))
    print(json.dumps(import_catalog(parser.parse_args().data_dir), indent=2))
