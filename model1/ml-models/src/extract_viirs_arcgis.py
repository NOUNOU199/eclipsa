"""Extract same-month retrospective VCMSLCFG point features from ArcGIS."""

import argparse
import json
import logging
import math
import re
from datetime import datetime, timezone

import pandas as pd
import requests
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry

from .sqm import PROCESSED, ROOT, code_table, write_report
from .viirs import REQUESTS

SERVICE = "https://di-lawimagery1.img.arcgis.com/arcgis/rest/services/NighttimeLightsMDNB/ImageServer"
PRODUCT = "VIIRS Nighttime Lights Monthly Cloud-Free Composite (VCMSLCFG)"
MODE = "SAME_MONTH_RETROSPECTIVE"
BATCH_SIZE = 50
KEYS = ["latitude", "longitude", "year_month"]
VALUES = ["avg_radiance_nw_cm2_sr", "cf_cvg_days"]
RASTER = ["raster_id", "raster_name", "raster_year", "raster_month", "raster_start_date_utc",
          "raster_end_date_utc", "composite_created_utc"]
REPORT = "viirs_arcgis_extraction_report.md"
LOG = logging.getLogger(__name__)


def load_requests():
    original = pd.read_csv(REQUESTS, dtype=str, keep_default_na=False)
    required = {"request_id", "measurement_id", "reported_region", *KEYS}
    if original.empty or not required <= set(original):
        raise ValueError("Missing extraction rows or required CSV columns.")
    for key in ("request_id", "measurement_id"):
        if original[key].str.strip().eq("").any():
            raise ValueError(f"Empty {key} in request CSV.")
    if original["measurement_id"].duplicated().any():
        raise ValueError("Duplicate measurement_id in request CSV.")
    if not original["year_month"].str.fullmatch(r"\d{4}-(0[1-9]|1[0-2])").all():
        raise ValueError("year_month must use YYYY-MM.")
    normalized = original[["request_id", *KEYS]].copy()
    for column in KEYS[:2]:
        normalized[column] = pd.to_numeric(original[column], errors="coerce")
        # Preserve conflicting invalid strings for the identity check.
        normalized[column] = normalized[column].astype(object).where(normalized[column].notna(), original[column])
    conflict = normalized.groupby("request_id", sort=False)[KEYS].nunique().gt(1).any(axis=1)
    if conflict.any():
        raise ValueError(f"Conflicting coordinates or month for {', '.join(conflict[conflict].index)}")
    unique = normalized.drop_duplicates("request_id").reset_index(drop=True)
    for column in KEYS[:2]:
        unique[column] = pd.to_numeric(unique[column], errors="coerce")
    valid = unique["latitude"].between(-90, 90) & unique["longitude"].between(-180, 180)
    suspect = unique["latitude"].eq(0) & unique["longitude"].eq(0)
    unique["extraction_status"] = "PENDING"
    unique.loc[~valid, "extraction_status"] = "INVALID_COORDINATE"
    unique.loc[suspect, "extraction_status"] = "INVALID_SUSPECT_COORDINATE"
    return original, unique


def api_json(session, endpoint, parameters, method="GET"):
    # Sending form-encoded POST avoids URL length limits for 50 coordinates.
    argument = "data" if method == "POST" else "params"
    response = session.request(method, f"{SERVICE}/{endpoint}", timeout=(10, 60),
                               **{argument: {"f": "json", **parameters}})
    if not response.ok:
        raise ValueError(f"ArcGIS {endpoint} returned HTTP {response.status_code}.")
    result = response.json()
    if not isinstance(result, dict):
        raise ValueError(f"ArcGIS {endpoint} did not return a JSON object.")
    if "error" in result:
        raise ValueError(f"ArcGIS {endpoint} error: {result['error']}")
    if result.get("exceededTransferLimit"):
        raise ValueError(f"ArcGIS {endpoint} response exceeded its transfer limit.")
    return result


def month_filter(period):
    return f"year = {period.year} AND month = {period.month}"


def catalog_month(session, period):
    result = api_json(session, "query", {
        "where": month_filter(period),
        "outFields": "OBJECTID,Name,year,month,start_date,end_date",
        "returnGeometry": "false",
    }, method="POST")
    rows = result.get("features")
    if not isinstance(rows, list):
        raise ValueError("Catalog response has no features array.")
    if not rows:
        return {}, "MISSING_MONTHLY_RASTER", ""
    items = [row["attributes"] for row in rows]
    names = ", ".join(item["Name"] for item in items)
    expected = re.compile(
        rf"SVDNB_npp_{period.start_time:%Y%m%d}-{period.end_time:%Y%m%d}_global_vcmslcfg_v10_c(\d{{12}})",
        re.IGNORECASE,
    )
    matching = [(item, match) for item in items if (match := expected.fullmatch(item["Name"]))]
    if not matching:
        return {}, "UNEXPECTED_PRODUCT_OR_PERIOD", names
    if len(matching) != 1:
        return {}, "AMBIGUOUS_MONTHLY_RASTER", names
    item, match = matching[0]
    start, end = (pd.to_datetime(item[field], unit="ms", utc=True) for field in ("start_date", "end_date"))
    if (item["year"] != period.year or item["month"] != period.month or pd.isna(start) or pd.isna(end)
            or start.date() != period.start_time.date() or end.date() != period.end_time.date()
            or type(item["OBJECTID"]) is not int or item["OBJECTID"] <= 0):
        raise ValueError("Catalog period or raster ID disagrees with the requested month.")
    created = datetime.strptime(match[1], "%Y%m%d%H%M").replace(tzinfo=timezone.utc)
    return dict(zip(RASTER, (item["OBJECTID"], item["Name"], item["year"], item["month"],
                             start.isoformat(), end.isoformat(), created.isoformat()))), "VERIFIED", names


def parse_samples(result, points, raster_id):
    samples = result.get("samples")
    if not isinstance(samples, list):
        raise ValueError("Sampling response has no samples array.")
    parsed = {}
    for sample in samples:
        location_id = sample["locationId"]
        if type(location_id) is not int or not 0 <= location_id < len(points) or location_id in parsed:
            raise ValueError("Unexpected or duplicated ArcGIS locationId.")
        point = sample["location"]
        if (not math.isclose(point["x"], points[location_id][0], rel_tol=0, abs_tol=1e-7)
                or not math.isclose(point["y"], points[location_id][1], rel_tol=0, abs_tol=1e-7)):
            raise ValueError("ArcGIS sample coordinate disagrees with its locationId.")
        value = sample["value"]
        nodata = {"nodata", "null", "nan", ""}
        if value is None or (isinstance(value, str) and value.strip().lower() in nodata):
            parsed[location_id] = (None, None, "NODATA")
            continue
        if sample.get("rasterId") != raster_id:
            raise ValueError("Sample rasterId differs from the verified monthly raster.")
        if not isinstance(value, str) or len(bands := value.split()) != 2:
            raise ValueError("Expected exactly two space-separated raw band values.")
        radiance, coverage = (None if band.lower() in nodata else float(band) for band in bands)
        if coverage is not None and (not math.isfinite(coverage) or coverage < 0 or not coverage.is_integer()):
            raise ValueError("Cloud-free coverage must be a nonnegative integer or NoData.")
        if radiance is not None and not math.isfinite(radiance):
            raise ValueError("Radiance must be finite or NoData.")
        supported = coverage is not None and coverage > 0 and radiance is not None
        parsed[location_id] = (radiance if supported else None, coverage, "SUCCESS" if supported else "NODATA")
    return parsed


def sample_batch(session, period, raster_id, batch):
    points = batch[["longitude", "latitude"]].to_numpy().tolist()
    window = [period.start_time.value // 1_000_000, period.end_time.value // 1_000_000]
    result = api_json(session, "getSamples", {
        "geometryType": "esriGeometryMultipoint",
        "geometry": json.dumps({"points": points, "spatialReference": {"wkid": 4326}}),
        "interpolation": "RSP_NearestNeighbor", "returnFirstValueOnly": "false",
        "time": ",".join(map(str, window)),
        "mosaicRule": json.dumps({"mosaicMethod": "esriMosaicLockRaster",
                                  "where": month_filter(period), "lockRasterIds": [raster_id]}),
        "renderingRule": json.dumps({"rasterFunction": "Average Monthly Radiance (Raw Values)"}),
    }, method="POST")
    return parse_samples(result, points, raster_id)


def extract(session, selected):
    result, catalog = [], []
    for month, group in selected.groupby("year_month", sort=True):
        period = pd.Period(month, freq="M")
        try:
            raster, catalog_status, names = catalog_month(session, period)
        except (requests.RequestException, ValueError, TypeError, KeyError) as error:
            LOG.error("%s catalog failed: %s", month, error)
            raster, catalog_status, names = {}, "CATALOG_FAILED", ""
        catalog.append({"year_month": month, "status": catalog_status, **raster, "catalog_names": names})
        rows = group.set_index("request_id", drop=False).to_dict("index")
        timestamp = datetime.now(timezone.utc).isoformat()
        for row in rows.values():
            row.update(dict.fromkeys(VALUES + RASTER))
            row.update(raster, source_product=PRODUCT, source_service=SERVICE,
                       temporal_mode=MODE, extraction_timestamp_utc=timestamp)
        pending = group[group["extraction_status"].eq("PENDING")]
        LOG.info("%s: %s, %d eligible points", month, catalog_status, len(pending))
        for offset in range(0, len(pending), BATCH_SIZE):
            batch = pending.iloc[offset:offset + BATCH_SIZE]
            LOG.info("%s: handling points %d–%d/%d", month, offset + 1, offset + len(batch), len(pending))
            try:
                samples = sample_batch(session, period, raster["raster_id"], batch) if raster else {}
                default = (None, None, "NODATA" if raster else catalog_status)
            except (requests.RequestException, ValueError, TypeError, KeyError) as error:
                LOG.error("%s sampling failed for batch starting at %s: %s", month, batch.iloc[0]["request_id"], error)
                samples, default = {}, (None, None, "REQUEST_FAILED")
            for index, identifier in enumerate(batch["request_id"]):
                rows[identifier].update(zip([*VALUES, "extraction_status"], samples.get(index, default)))
        result.extend(rows.values())
    frame = pd.DataFrame(result)
    for column in ("cf_cvg_days", "raster_id", "raster_year", "raster_month"):
        frame[column] = frame[column].astype("Int64")
    return frame, pd.DataFrame(catalog)


def save_outputs(original, inventory, features, catalog, partial):
    suffix = "_pilot" if partial else ""
    unique_path = PROCESSED / f"viirs_features_unique{suffix}.csv"
    joined_path = PROCESSED / f"training_data_with_viirs{suffix}.csv"
    joined = original.merge(features.drop(columns=KEYS), on="request_id", how="left",
                            validate="many_to_one", sort=False)
    flagged = inventory.loc[inventory["extraction_status"].str.startswith("INVALID")].set_index("request_id")
    joined["extraction_status"] = joined["extraction_status"].fillna(
        joined["request_id"].map(flagged["extraction_status"])
    ).fillna("NOT_RUN")
    joined["temporal_mode"] = MODE
    if len(joined) != len(original) or not joined[original.columns].equals(original):
        raise RuntimeError("Join did not preserve the original measurement rows and columns.")
    for path, data in ((unique_path, features), (joined_path, joined)):
        temporary = path.with_suffix(".csv.tmp")
        data.to_csv(temporary, index=False)
        temporary.replace(path)

    statuses = features["extraction_status"]
    by_month = pd.crosstab(features["year_month"], statuses)
    by_month.insert(0, "requests_in_input", inventory.groupby("year_month").size())
    failed = ~statuses.isin(["SUCCESS", "NODATA", "INVALID_COORDINATE", "INVALID_SUSPECT_COORDINATE"])
    missing = pd.DataFrame({
        "run_unique_missing_pct": features[VALUES].isna().mean().mul(100),
        "all_measurement_rows_missing_pct": joined[VALUES].isna().mean().mul(100),
    })
    write_report(REPORT, (
        "# ArcGIS VIIRS extraction report\n\n"
        f"Run scope: **{'pilot / partial' if partial else 'full dataset'}**. Product: {PRODUCT}. "
        f"Source: [NighttimeLightsMDNB ImageServer]({SERVICE}). This is a beta service. "
        "Availability, catalog contents and response behavior can change.\n\n"
        f"Original measurement rows: **{len(original):,}**. Unique request IDs: **{len(inventory):,}**. "
        f"Invalid coordinates in inventory: **{inventory['extraction_status'].str.startswith('INVALID').sum()}**. "
        f"Unique rows in this run: **{len(features):,}**. Success: **{statuses.eq('SUCCESS').sum()}**. "
        f"NoData: **{statuses.eq('NODATA').sum()}**. Failed requests: **{failed.sum()}** "
        "(including unverified monthly rasters). "
        f"Out-of-scope measurement rows retained as NOT_RUN: **{joined['extraction_status'].eq('NOT_RUN').sum():,}**.\n\n"
        "## Results by month\n" + code_table(by_month)
        + "\n## Verified catalog metadata\n" + code_table(catalog.astype(object).fillna("").set_index("year_month"))
        + "\n## Missing satellite values (%)\n" + code_table(missing.round(2))
        + "\nNearest-neighbor point sampling uses WGS84 coordinates and the verified raster ID. "
        "Only VCMSLCFG is eligible. Clouds, illumination and footprint gaps can reduce coverage. "
        "Radiance with zero or missing cloud-free coverage is unavailable. Observed zero coverage is retained "
        "as a count. No neighborhood statistics were calculated. The 0,0 requests remain flagged and were "
        "excluded from sampling. Missing percentages across measurement rows include out-of-scope rows.\n\n"
        "Temporal policy: **SAME_MONTH_RETROSPECTIVE**. The composite creation timestamp comes from the "
        "raster name. This timestamp does not establish when the composite first became publicly available. "
        "The same-month composite can include nights after an SQM observation and cannot automatically be "
        "used for live predictions.\n\n"
        f"Outputs: [unique requests](../data/processed/{unique_path.name}) and "
        f"[measurement join](../data/processed/{joined_path.name}).\n"
    ))
    return unique_path


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--month", help="Restrict extraction to a YYYY-MM observation month.")
    parser.add_argument("--limit", type=int, help="Maximum eligible points to send; flagged rows are retained.")
    args = parser.parse_args()
    if args.limit is not None and args.limit <= 0:
        parser.error("--limit must be positive.")
    logging.basicConfig(level=logging.INFO, format="%(levelname)s %(message)s")
    original, inventory = load_requests()
    selected = inventory if args.month is None else inventory[inventory["year_month"].eq(args.month)]
    if selected.empty:
        parser.error("No extraction requests for the selected month.")
    if args.limit is not None:
        eligible = selected[selected["extraction_status"].eq("PENDING")].head(args.limit)
        selected = selected.loc[eligible.index.union(selected.index[selected["extraction_status"].ne("PENDING")])]
    retries = Retry(total=3, backoff_factor=1, status_forcelist=[429, *range(500, 600)],
                    allowed_methods={"GET", "POST"})
    with requests.Session() as session:
        session.mount("https://", HTTPAdapter(max_retries=retries))
        features, catalog = extract(session, selected)
    path = save_outputs(original, inventory, features, catalog, args.month is not None or args.limit is not None)
    print(features[["request_id", "year_month", *VALUES, "raster_id", "extraction_status"]].to_string(index=False)
          if args.limit is not None else features["extraction_status"].value_counts().to_string())
    print(f"Saved {path.relative_to(ROOT)}")
    if features["extraction_status"].isin(["REQUEST_FAILED", "CATALOG_FAILED", "MISSING_MONTHLY_RASTER",
                                           "UNEXPECTED_PRODUCT_OR_PERIOD", "AMBIGUOUS_MONTHLY_RASTER"]).any():
        parser.exit(1, "Extraction contains failures. See the report and logs.\n")


if __name__ == "__main__":
    main()
