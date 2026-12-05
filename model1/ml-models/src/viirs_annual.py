"""Read-only audit and conservative point extraction for the supplied VIIRS tile.

This workflow deliberately does not publish a model with unverified time provenance.
Legacy monthly extraction remains in src.viirs.
"""
import argparse
from contextlib import ExitStack
import hashlib
import json
from pathlib import Path
import shutil

import numpy as np
import pandas as pd
import rasterio
from rasterio.windows import Window
from rasterio.warp import transform

ROOT = Path(__file__).resolve().parents[1]
LAYERS = ("avg_rade9h", "cf_cvg", "cvg")


def digest(path):
    h = hashlib.sha256()
    with Path(path).open("rb") as f:
        for block in iter(lambda: f.read(8 * 1024 * 1024), b""):
            h.update(block)
    return h.hexdigest()


def inspect_raster(path):
    """Exact full-resolution finite, mask-valid statistics in bounded memory."""
    with rasterio.open(path) as ds:
        if ds.count != 1 or ds.crs is None:
            raise ValueError("Require a single-band georeferenced raster")
        count, total, low, high = 0, 0., np.inf, -np.inf
        zeros, negatives = 0, 0
        for row in range(0, ds.height, 128):
            data = ds.read(1, window=Window(0, row, ds.width, min(128, ds.height-row)), masked=True)
            values = data.compressed()
            values = values[np.isfinite(values)]
            if len(values):
                count += len(values)
                total += values.sum(dtype=np.float64)
                low, high = min(low, float(values.min())), max(high, float(values.max()))
                zeros += int((values == 0).sum())
                negatives += int((values < 0).sum())
        tags = {"default": ds.tags()}
        for ns in ds.tag_namespaces():
            tags[ns] = ds.tags(ns=ns)
        return dict(filename=Path(path).name, dimensions=[ds.width, ds.height], bands=ds.count,
                    descriptions=list(ds.descriptions), crs=ds.crs.to_string(), crs_wkt=ds.crs.to_wkt(),
                    resolution=list(ds.res), bounds=list(ds.bounds), nodata=ds.nodata,
                    dtype=ds.dtypes[0], valid_pixel_count=count, invalid_pixel_count=ds.width*ds.height-count,
                    minimum=low if count else None, maximum=high if count else None,
                    mean=total/count if count else None, zero_pixel_count=zeros, negative_pixel_count=negatives,
                    transform=list(ds.transform), profile={k:str(v) for k,v in ds.profile.items()},
                    band_tags=ds.tags(1), tags=tags, mask_flags=[[str(v) for v in flags] for flags in ds.mask_flag_enums])


def sample_point(ds, latitude, longitude):
    """EPSG:4326 input; inverse affine indices establish exact edge membership."""
    try:
        latitude, longitude = float(latitude), float(longitude)
    except (ValueError, TypeError):
        return None, "invalid_coordinates"
    if not np.isfinite([latitude, longitude]).all() or not -90 <= latitude <= 90 or not -180 <= longitude <= 180:
        return None, "invalid_coordinates"
    x, y = transform("EPSG:4326", ds.crs, [longitude], [latitude])
    if not np.isfinite([x[0], y[0]]).all():
        return None, "invalid_transform"
    row, col = ds.index(x[0], y[0])
    if not (0 <= row < ds.height and 0 <= col < ds.width):
        return None, "outside_tile"
    value = ds.read(1, window=Window(col, row, 1, 1), masked=True)[0, 0]
    if np.ma.is_masked(value) or not np.isfinite(value):
        return None, "nodata"
    return float(value), "ok"


def extract(frame, paths):
    if not {"measurement_id", "timestamp_utc", "latitude", "longitude"} <= set(frame):
        raise ValueError("Missing observation identity/date/coordinate columns")
    if frame.measurement_id.isna().any() or not frame.measurement_id.is_unique:
        raise ValueError("Measurement IDs must be unique and present")
    result = frame.copy()
    with ExitStack() as stack:
        rasters = {k:stack.enter_context(rasterio.open(p)) for k,p in paths.items()}
        reference = rasters["avg_rade9h"]
        for ds in rasters.values():
            if (ds.crs != reference.crs or ds.transform != reference.transform or ds.shape != reference.shape
                    or ds.count != 1):
                raise ValueError("Satellite grids must agree")
        rows = []
        for obs in frame.itertuples():
            samples = {k:sample_point(ds, obs.latitude, obs.longitude) for k,ds in rasters.items()}
            status = next((s for _,s in samples.values() if s != "ok"), "ok")
            rad, cf = samples["avg_rade9h"][0], samples["cf_cvg"][0]
            total = samples.get("cvg", (None, "absent"))[0]
            zero_coords = obs.latitude == 0 and obs.longitude == 0
            # Broad Caribbean bounding box is only a mismatch screen, not geocoding.
            region_mismatch = (getattr(obs, "reported_region", "") == "Puerto Rico"
                               and not (15 <= obs.latitude <= 22 and -70 <= obs.longitude <= -60))
            suspect = zero_coords or region_mismatch
            if status == "ok":
                if cf < 0 or cf % 1 or (total is not None and (total < cf or total % 1)):
                    status = "invalid_coverage"
                elif cf == 0:
                    status = "no_cloud_free_observations"
                elif cf < 3:
                    status = "low_cloud_free_coverage"
            if suspect and status == "ok":
                status = "suspect_zero_coordinates" if zero_coords else "coordinate_region_mismatch"
            rows.append({**{f"viirs_{k}":v for k,(v,_) in samples.items()},
                         **{f"viirs_{k}_status":s for k,(_,s) in samples.items()},
                         "viirs_sample_status":status, "viirs_in_tile":samples["avg_rade9h"][1] in ("ok", "nodata"),
                         "viirs_coordinate_suspect":suspect,
                         "viirs_coordinate_region_mismatch":region_mismatch,
                         "viirs_qc_pass":status == "ok", "viirs_temporal_status":"UNVERIFIED_PERIOD",
                         "viirs_training_eligible":False})
    additions = pd.DataFrame(rows, index=frame.index)
    if set(result) & set(additions):
        raise ValueError("Feature columns already present")
    return pd.concat([result, additions], axis=1)


def run(source_dir):
    source_dir = Path(source_dir).resolve()
    files = sorted(source_dir.glob("SVDNB_npp_20250101-20251231_00N060W_vcmcfg_v1*.tif"))
    if not files:
        raise FileNotFoundError(f"No supplied TIFFs in {source_dir}")
    audit, paths = {}, {}
    for source in files:
        print(f"Auditing {source.name}", flush=True)
        info = inspect_raster(source)
        document = info["tags"]["default"].get("TIFFTAG_DOCUMENTNAME", "")
        matches = [k for k in LAYERS if document.endswith(f".{k}.tif")]
        if len(matches) != 1:
            raise ValueError("Embedded document name does not identify one supported layer")
        layer = matches[0]
        if layer in paths:
            raise ValueError("Duplicate layer")
        if layer != "avg_rade9h" and (info["minimum"] < 0 or not info["dtype"].startswith("uint")):
            raise ValueError("Count layer data inconsistent with coverage identity")
        destination = ROOT / "data/raw/viirs" / "supplied_2025_period_unverified" / layer / source.name
        destination.parent.mkdir(parents=True, exist_ok=True)
        before = digest(source)
        if not destination.exists():
            shutil.copyfile(source, destination)
        if digest(destination) != before or digest(source) != before:
            raise ValueError("Source/copy checksum mismatch")
        info.update(source_path=str(source), copied_path=str(destination.relative_to(ROOT)), sha256=before,
                    layer_identity=layer, identity_confidence="Embedded EOG document suffix + dtype/statistics/grid; not independent vendor authentication")
        audit[layer] = info
        paths[layer] = destination
    if not {"avg_rade9h", "cf_cvg"} <= set(paths):
        raise ValueError("Radiance and cloud-free coverage required")
    reports = ROOT / "reports"
    (reports / "viirs_data_audit.json").write_text(json.dumps(audit, indent=2), encoding="utf-8")
    text = "# Supplied VIIRS audit\n\nOriginals opened read-only. Copies verified by streaming SHA-256. Statistics scan every pixel; mask-valid finite pixels include zeros. NoData=None does not imply all radiance is usable: cf_cvg determines observation support.\n\n"
    text += "Layer identities use embedded TIFFTAG_DOCUMENTNAME, numeric dtype/range, matching grids and EOG documentation, rather than external filenames alone. Band descriptions are absent. Vendor authenticity is not independently established.\n\n"
    text += "**Temporal blocker:** external and embedded basenames claim 20250101–20251231, but source directories say npp_202501 and TIFF creation tags are 2025-02-20 (creation code c202502181200). A completed 2025 annual composite cannot be established from these contradictory tags. Do not relabel these files January or annual without vendor provenance.\n\n"
    text += "[EOG product definitions](https://eogdata.mines.edu/products/vnl/index.html) and [VCMCFG catalog](https://developers.google.com/earth-engine/datasets/catalog/NOAA_VIIRS_DNB_MONTHLY_V1_VCMCFG) describe radiance and cloud-free counts. Radiance units are nW/cm²/sr; total cvg is a count, not a radiance feature.\n\n"
    for layer, info in audit.items():
        text += f"## {layer}\n\n```json\n{json.dumps(info, indent=2)}\n```\n\n"
    (reports / "viirs_data_audit.md").write_text(text, encoding="utf-8")
    original = pd.read_csv(ROOT / "data/processed/cleaned_data.csv", dtype={"measurement_id":"string", "station_id":"string"})
    candidate = extract(original, paths)
    output = ROOT / "data/processed/sqm_viirs_candidate.csv"
    candidate.to_csv(output, index=False)
    restored = pd.read_csv(output, dtype={"measurement_id":"string", "station_id":"string"})
    pd.testing.assert_frame_equal(original, restored[list(original)], check_exact=False, rtol=1e-12)
    dates = pd.to_datetime(original.timestamp_utc, utc=True, errors="raise")
    valid = candidate.loc[candidate.viirs_qc_pass]
    stats = dict(records=len(candidate), in_tile=int(candidate.viirs_in_tile.sum()),
                 valid_raster_samples=int(candidate.viirs_avg_rade9h_status.eq("ok").sum()),
                 qc_pass=len(valid), training_eligible=0,
                 suspect_zero_coordinates=int(((candidate.latitude == 0) & (candidate.longitude == 0)).sum()),
                 coordinate_region_mismatch=int(candidate.viirs_coordinate_region_mismatch.sum()),
                 status_counts=candidate.viirs_sample_status.value_counts().to_dict(),
                 observation_start=str(dates.min()), observation_end=str(dates.max()),
                 years=dates.dt.year.value_counts().sort_index().to_dict(),
                 temporal_compatible=False, enhanced_training_justified=False)
    (reports / "viirs_extraction_summary.json").write_text(json.dumps(stats, indent=2), encoding="utf-8")
    report = "# Real local VIIRS extraction\n\n" + json.dumps(stats, indent=2) + "\n\n"
    report += "Coordinates are latitude/longitude in WGS84; finite ranges checked before CRS transformation. Pixel indices come from the inverse affine transform with explicit row/column bounds. All original records, identifiers and columns are retained in order. No imputation is performed. Raw sampled zero radiance is retained.\n\n"
    report += "QC: require mask-valid finite radiance, integer cf_cvg >= 3 and, where present, integer cvg >= cf_cvg. cf_cvg=0 means no usable observations, never darkness. Counts 1–2 are flagged low support. Threshold 3 is a conservative screening choice, not an accuracy calibration. Negative radiance is retained (background/noise may be negative); no log transform is applied. (0,0) remains numerically valid but is flagged suspect because supplied region labels disagree; never silently relocate observations.\n\n"
    report += "All SQM dates are in 2025, matching the filename year only. Annual context is not monthly time matching and contains future information for earlier observations. The conflicting January source directory and February creation tags prevent temporal verification even for retrospective annual context. No enhanced model is fitted or published. Historical ArcGIS experiments are separate evidence and do not validate this tile.\n\n"
    report += "A nonzero coordinate labelled Puerto Rico falls in southern Africa and is flagged by a broad Caribbean bounding-box screen (15–22 N, 70–60 W). This flags disagreement, not a corrected location. Spatial coverage is limited to this tile's exact audited bounds; missing/outside values stay NaN. The candidate is an extraction artifact, not a ready training dataset. See viirs_data_audit.md for full tags and checksums.\n\n"
    report += "QC-passing feature summary:\n```\n" + valid[["viirs_avg_rade9h", "viirs_cf_cvg", "sqm_mag_arcsec2"]].describe().to_string() + "\n```\n\n"
    report += "Pearson/Spearman correlations are descriptive only, with repeated sites and no temporal validation:\n```\n"
    report += str({m:valid.viirs_avg_rade9h.corr(valid.sqm_mag_arcsec2, method=m) for m in ("pearson", "spearman")}) + "\n```\n"
    (reports / "viirs_extraction_report.md").write_text(report, encoding="utf-8")
    print(json.dumps(stats, indent=2), flush=True)
    return candidate, audit, stats


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--source-dir", type=Path, default=ROOT.parents[1])
    args = parser.parse_args(argv)
    run(args.source_dir)


if __name__ == "__main__":
    main()
