"""Sample paired, official EOG monthly VNL V1 GeoTIFFs entirely offline."""

import argparse
from contextlib import ExitStack
import csv
from datetime import date
import hashlib
import json
import math
from pathlib import Path
import re

import numpy as np
import pandas as pd

from .sqm import COORDS, PROCESSED, ROOT

# Existing enhanced artifact contract. Local EOG outputs have separate provenance.
VIIRS_SOURCE = "NOAA/VIIRS/DNB/MONTHLY_V1/VCMCFG"
DEM_SOURCE = "NASA/NASADEM_HGT/001"
EXTRACTION_VERSION = "1"
LAG_MONTHS = 3
RADII_KM = (1, 5, 10)
RADIANCE = ["radiance_local", *[f"radiance_{k}km" for k in RADII_KM]]
FRACTIONS = [f"valid_fraction_{k}km" for k in RADII_KM]
FEATURES = [*RADIANCE, "cloud_free_count", *FRACTIONS, *COORDS, "elevation_m", "observation_month"]
MIN_VALID_FRACTION = 0.5
STEP = 1 / 240  # 15 arc-seconds.
EARTH_KM = 6371.0088
EOG_PREFIX = "EOG/VIIRS/VNL/MONTHLY_V1"
REQUESTS = ROOT / "data" / "interim" / "viirs_extraction_requests.csv"
OUTPUT = PROCESSED / "viirs_local_features.csv"


def sha256_file(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def reference_period(as_of, lag=LAG_MONTHS):
    timestamp = pd.to_datetime(as_of, utc=True, errors="raise")
    if not isinstance(timestamp, pd.Timestamp):
        raise ValueError("A valid date is required.")
    return timestamp.tz_localize(None).to_period("M") - lag


def load_manifest(path, product):
    months = {}
    seen = set()
    with path.open(newline="", encoding="utf-8-sig") as file:
        reader = csv.DictReader(file)
        if not {"year_month", "product", "radiance_path", "coverage_path"} <= set(reader.fieldnames or []):
            raise ValueError("Manifest needs year_month, product, radiance_path and coverage_path.")
        for row in reader:
            if row["product"] != product:
                raise ValueError(f"Expected {product} in every manifest row. Run products separately.")
            month = row["year_month"]
            if date.fromisoformat(month + "-01").strftime("%Y-%m") != month:
                raise ValueError("Manifest months must use YYYY-MM.")
            pair = tuple((path.parent / row[name]).resolve() for name in ("radiance_path", "coverage_path"))
            avg = re.fullmatch(r"(.+)\.avg_rade9h?\.tiff?", pair[0].name, re.IGNORECASE)
            cvg = re.fullmatch(r"(.+)\.cf_cvg\.tiff?", pair[1].name, re.IGNORECASE)
            if not avg or not cvg or avg[1] != cvg[1]:
                raise ValueError("Pair the matching original .avg_rade9[h].tif and .cf_cvg.tif filenames.")
            config = "vcm(?:cfg)?" if product == "VCMCFG" else "vcmsl(?:cfg)?"
            stem = avg[1].lower()
            if (not stem.startswith("svdnb_") or not re.search(rf"_{config}_v10(?:_|$)", stem)
                    or not re.search(rf"_{month.replace('-', '')}(?:\d{{2}}-\d{{8}})?_", stem)):
                raise ValueError(f"GeoTIFF name does not match the selected EOG V1 configuration and month: {avg[1]}")
            date_range = re.search(r"_(\d{8})-(\d{8})_", stem)
            if date_range and date_range[2][:6] != month.replace("-", ""):
                raise ValueError(f"Expected a monthly, not multi-month, GeoTIFF: {avg[1]}")
            if pair in seen:
                raise ValueError(f"Duplicate EOG tile pair in manifest: {pair[0].name}")
            for raster in pair:
                if not raster.is_file():
                    raise FileNotFoundError(raster)
            seen.add(pair)
            months.setdefault(month, []).append(pair)
    return months


def open_tiles(stack, pairs):
    import rasterio

    tiles = []
    for pair in pairs:
        rad, cov = [stack.enter_context(rasterio.open(path)) for path in pair]
        grid = rad.transform
        if (rad.crs is None or rad.crs.to_epsg() != 4326 or cov.crs != rad.crs
                or cov.transform != grid or rad.shape != cov.shape or rad.count != 1 or cov.count != 1
                or grid.b != 0 or grid.d != 0
                or not math.isclose(grid.a, STEP, abs_tol=1e-9)
                or not math.isclose(grid.e, -STEP, abs_tol=1e-9)):
            raise ValueError(f"Expected a matched, north-up EOG EPSG:4326 15 arc-second pair: {rad.name}")
        for offset in ((grid.c + 180) / STEP, (90 - grid.f) / STEP):
            if not math.isclose(offset, round(offset), rel_tol=0, abs_tol=1e-4):
                raise ValueError(f"EOG tile is misaligned with the global grid: {rad.name}")
        tiles.append((rad, cov))
    return tiles


def bbox(lat, lon, km):
    delta = km / EARTH_KM
    dy = math.degrees(delta)
    dx = (180 if abs(lat) + dy >= 90 else
          math.degrees(math.asin(math.sin(delta) / math.cos(math.radians(lat)))))
    return lon - dx, max(-90, lat - dy), lon + dx, min(90, lat + dy)


def distance_km(lat, lon, other_lat, other_lon):
    a = np.sin(np.radians(other_lat - lat) / 2) ** 2
    a = a + np.cos(np.radians(lat)) * np.cos(np.radians(other_lat)) * np.sin(np.radians(other_lon - lon) / 2) ** 2
    return 2 * EARTH_KM * np.arcsin(np.sqrt(np.clip(a, 0, 1)))


def keep_pixel(store, key, value):
    if key not in store:
        store[key] = value
        return
    existing = store[key]
    for old, new in zip(existing, value):
        if old is not None and new is not None and not math.isclose(old, new, rel_tol=1e-6, abs_tol=1e-7):
            raise ValueError("Overlapping local EOG tiles disagree. Use matching editions for the month.")
    store[key] = tuple(old if old is not None else new for old, new in zip(existing, value))


def sample_tile(rad, cov, lat, lon, pixels, point):
    from rasterio.windows import Window, from_bounds

    west, south, east, north = bbox(lat, lon, max(RADII_KM))
    bounds = rad.bounds
    intersected = False
    for shift in (-360, 0, 360):
        w, s = max(west + shift, bounds.left), max(south, bounds.bottom)
        e, n = min(east + shift, bounds.right), min(north, bounds.top)
        if w >= e or s >= n:
            continue
        intersected = True
        extent = from_bounds(w, s, e, n, rad.transform)
        left, top = max(0, math.floor(extent.col_off)), max(0, math.floor(extent.row_off))
        right = min(rad.width, math.ceil(extent.col_off + extent.width))
        bottom = min(rad.height, math.ceil(extent.row_off + extent.height))
        window = Window(left, top, right - left, bottom - top)
        radiance = rad.read(1, window=window, masked=True).astype(float).filled(np.nan)
        coverage = cov.read(1, window=window, masked=True).astype(float).filled(np.nan)
        if (coverage[np.isfinite(coverage)] < 0).any():
            raise ValueError(f"Unexpected negative cloud-free observation count: {cov.name}")
        x = rad.transform.c + (np.arange(left, right) + 0.5) * rad.transform.a
        y = rad.transform.f + (np.arange(top, bottom) + 0.5) * rad.transform.e
        distances = distance_km(lat, lon, y[:, None], x[None, :])
        if bounds.left <= lon + shift < bounds.right and bounds.bottom < lat <= bounds.top:
            pr, pc = rad.index(lon + shift, lat)
            if top <= pr < bottom and left <= pc < right:
                row, col = pr - top, pc - left
                keep_pixel(point, "local", tuple(float(v) if np.isfinite(v) else None
                                                for v in (radiance[row, col], coverage[row, col])))
        for row, col in zip(*np.nonzero(distances <= max(RADII_KM))):
            # The same physical pixel can appear on two overlapping tiles.
            key = (round(y[row], 8), round((x[col] + 180) % 360 - 180, 8))
            values = tuple(float(v) if np.isfinite(v) else None
                           for v in (radiance[row, col], coverage[row, col]))
            keep_pixel(pixels, key, (*values, float(distances[row, col])))
    return intersected


def sample_location(tiles, lat, lon):
    pixels, point = {}, {}
    sources = []
    point_lon = (lon + 180) % 360 - 180
    for rad, cov in tiles:
        if sample_tile(rad, cov, lat, point_lon, pixels, point):
            sources.append([Path(rad.name).name, Path(cov.name).name])
    avg, count = point.get("local", (None, None))
    local = avg if count is not None and count > 0 else None
    row = {"radiance_local": local, "cloud_free_count": count,
           "source_rasters": json.dumps(sources) if sources else None}
    for radius in RADII_KM:
        supported = [(rad, cov) for rad, cov, distance in pixels.values() if distance <= radius and cov is not None]
        valid = [rad for rad, cov in supported if cov > 0 and rad is not None]
        row[f"radiance_{radius}km"] = float(np.mean(valid)) if valid else None
        row[f"cf_cvg_{radius}km"] = float(np.mean([cov for _, cov in supported])) if supported else None
        row[f"valid_pixel_count_{radius}km"] = len(valid) if supported else None
        row[f"coverage_pixel_count_{radius}km"] = len(supported) if supported else None
    available = sum(row[name] is not None for name in RADIANCE)
    row["extraction_status"] = ("no_local_month" if not tiles else "no_local_tile" if not sources else
                                "no_valid_pixels" if not available else "ok" if available == len(RADIANCE) else "partial")
    return row


def extract_local(manifest_path, requests_path, output_path, product, lag):
    manifest_path, requests_path, output_path = map(Path, (manifest_path, requests_path, output_path))
    if output_path.resolve() in {requests_path.resolve(), manifest_path.resolve(), (PROCESSED / "cleaned_data.csv").resolve()}:
        raise ValueError("Choose an output path distinct from the project inputs.")
    inventory = load_manifest(manifest_path, product)
    if output_path.resolve() in {p for pairs in inventory.values() for pair in pairs for p in pair}:
        raise ValueError("Output must not overwrite source rasters.")
    cols = ["request_id", "coordinate_site", *COORDS, "year_month", "source_measurement_ids"]
    requests = pd.read_csv(requests_path, usecols=cols, dtype={"request_id": "string"}).drop_duplicates()
    if (requests.empty or requests[cols].isna().any(axis=None) or requests["request_id"].duplicated().any()
            or requests.duplicated([*COORDS, "year_month"]).any()
            or not requests["latitude"].between(-90, 90).all()
            or not requests["longitude"].between(-180, 180).all()):
        raise ValueError("Request IDs and coordinates/months must map one-to-one, with valid coordinates and provenance.")
    if not requests["year_month"].str.fullmatch(r"\d{4}-(0[1-9]|1[0-2])").all():
        raise ValueError("Request year_month must be YYYY-MM.")
    requests["satellite_reference_month"] = (pd.PeriodIndex(requests["year_month"], freq="M") - lag).astype(str)
    result = []
    for month, part in requests.groupby("satellite_reference_month", sort=True):
        with ExitStack() as stack:
            tiles = open_tiles(stack, inventory.get(month, []))
            for request in part.to_dict(orient="records"):
                fields = sample_location(tiles, request["latitude"], request["longitude"])
                result.append({**request, "viirs_product": f"{EOG_PREFIX}/{product}", **fields})
    frame = pd.DataFrame(result)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    temporary = output_path.with_suffix(output_path.suffix + ".tmp")
    frame.to_csv(temporary, index=False)
    temporary.replace(output_path)
    return frame


if __name__ == "__main__":
    import sys
    if len(sys.argv) > 1 and sys.argv[1] == "audit-annual":
        from .viirs_annual import main as annual_main
        annual_main(sys.argv[2:])
        sys.exit(0)
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--manifest", required=True, type=Path)
    parser.add_argument("--requests", default=REQUESTS, type=Path)
    parser.add_argument("--output", default=OUTPUT, type=Path)
    parser.add_argument("--product", choices=["VCMCFG", "VCMSLCFG"], default="VCMCFG")
    parser.add_argument("--lag", type=int, choices=[0, 3], default=LAG_MONTHS)
    args = parser.parse_args()
    try:
        features = extract_local(args.manifest, args.requests, args.output, args.product, args.lag)
    except (ImportError, OSError, ValueError) as error:
        parser.exit(1, f"Local VIIRS extraction failed: {error}\n")
    print(features["extraction_status"].value_counts().to_string())

