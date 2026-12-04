"""Sample public VIIRS and NASADEM images and join them to eligible SQM rows."""

import argparse
import hashlib
import os
from pathlib import Path
import numpy as np
import pandas as pd
from sqm import CLEAN_CSV, COORDS, TRAIN_CSV, code_table, write_report

VIIRS_SOURCE = "NOAA/VIIRS/DNB/MONTHLY_V1/VCMCFG"
DEM_SOURCE = "NASA/NASADEM_HGT/001"
EXTRACTION_VERSION = "1"
LAG_MONTHS = 3
RADII_KM = (1, 5, 10)
RADIANCE = ["radiance_local", *[f"radiance_{k}km" for k in RADII_KM]]
FRACTIONS = [f"valid_fraction_{k}km" for k in RADII_KM]
FEATURES = [*RADIANCE, "cloud_free_count", *FRACTIONS,
            *COORDS, "elevation_m", "observation_month"]
# At least half of each buffer must have valid radiance and a positive count.
MIN_VALID_FRACTION = 0.5


def sha256_file(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def reference_period(as_of):
    date = pd.Timestamp(as_of)
    if pd.isna(date):
        raise ValueError("A valid as-of date is required.")
    if date.tzinfo:
        date = date.tz_convert("UTC").tz_localize(None)
    return date.to_period("M") - LAG_MONTHS


def initialize_ee(project):
    if not project:
        raise RuntimeError("Set ASTROGAZE_EE_PROJECT to an Earth Engine-enabled Google Cloud project ID.")
    import ee

    try:
        ee.Initialize(project=project)
    except ee.EEException as error:
        raise RuntimeError("Could not initialize Earth Engine. Check authentication and Cloud project access.") from error
    return ee


def sample_locations(ee, locations, period, batch_size=40):
    """Send public coordinates and temporary request numbers to Earth Engine."""
    collection = ee.ImageCollection(VIIRS_SOURCE).filterDate(
        str(period.start_time.date()), str((period + 1).start_time.date()),
    )
    image_count = collection.size().getInfo()
    if image_count == 0:
        return [{"request": key, "match_status": "monthly_image_missing"} for key in locations.index]
    if image_count != 1:
        raise ValueError(f"Expected one VIIRS image for {period}, found {image_count}.")

    image = ee.Image(collection.first())
    source_date = ee.Date(image.get("system:time_start")).format("YYYY-MM-dd").getInfo()
    source_image = image.id().getInfo()
    radiance = image.select("avg_rad")
    count = image.select("cf_cvg").rename("cloud_free_count")
    projection = radiance.projection()
    # A pixel qualifies only if both bands are available and cloud-free count > 0.
    valid = count.gt(0).And(radiance.mask()).unmask(0, sameFootprint=False)
    valid = valid.rename("valid_fraction")
    radiance = radiance.updateMask(valid).rename("radiance")
    local = radiance.rename("radiance_local").addBands(count)
    elevation = ee.Image(DEM_SOURCE).select("elevation").rename("elevation_m")
    dem_projection = elevation.projection()

    def sample(feature):
        point = feature.geometry()
        values = local.reduceRegion(
            ee.Reducer.first(), point, crs=projection, maxPixels=10,
        ).combine(elevation.reduceRegion(
            ee.Reducer.first(), point, crs=dem_projection, maxPixels=10,
        ))
        for radius in RADII_KM:
            buffer = point.buffer(radius * 1000, 1)
            spatial = radiance.rename(f"radiance_{radius}km").addBands(
                valid.rename(f"valid_fraction_{radius}km")
            )
            stats = spatial.reduceRegion(
                ee.Reducer.mean().unweighted(), buffer, crs=projection, maxPixels=100000,
            )
            values = values.combine(stats)
        return ee.Feature(None, values.set("request", feature.get("request")))

    records = []
    for start in range(0, len(locations), batch_size):
        part = locations.iloc[start:start + batch_size]
        points = [
            ee.Feature(ee.Geometry.Point([lon, lat]), {"request": int(key)})
            for key, lat, lon in part[COORDS].itertuples()
        ]
        response = ee.FeatureCollection(points).map(sample).getInfo()
        for item in response["features"]:
            records.append({
                **item["properties"], "satellite_source_date": source_date,
                "satellite_image": source_image, "match_status": "sampled",
            })
    return records


def extract_training_data(project):
    cleaned_hash = sha256_file(CLEAN_CSV)
    cleaned = pd.read_csv(CLEAN_CSV, dtype={"measurement_id": "string", "station_id": "string"})
    if cleaned.empty:
        raise ValueError("The cleaned dataset has no eligible instrument measurements.")
    timestamp = pd.to_datetime(cleaned["timestamp_utc"], utc=True)
    cleaned["observation_month"] = timestamp.dt.month
    cleaned["satellite_month"] = (timestamp.dt.tz_localize(None).dt.to_period("M") - LAG_MONTHS).astype(str)
    keys = [*COORDS, "satellite_month"]
    requests = cleaned[keys].drop_duplicates().reset_index(drop=True)

    ee = initialize_ee(project)
    records = []
    for month, locations in requests.groupby("satellite_month"):
        print(f"Sampling {len(locations)} unique locations for {month}", flush=True)
        records.extend(sample_locations(ee, locations, pd.Period(month, freq="M")))
    samples = pd.DataFrame(records)
    if sorted(samples["request"].tolist()) != requests.index.tolist():
        raise RuntimeError("Earth Engine response did not return one result per requested location.")
    samples = requests.join(samples.set_index("request"))
    matched = cleaned.merge(samples, on=keys, validate="many_to_one")
    for column in ["satellite_source_date", "satellite_image"]:
        if column not in matched:
            matched[column] = pd.NA
    for column in FEATURES:
        if column not in matched:
            matched[column] = np.nan
        matched[column] = pd.to_numeric(matched[column], errors="coerce")

    matched["satellite_available"] = matched["match_status"].eq("sampled")
    expected_date = matched["satellite_month"] + "-01"
    if not matched.loc[matched["satellite_available"], "satellite_source_date"].eq(
        expected_date[matched["satellite_available"]]
    ).all():
        raise RuntimeError("Unexpected VIIRS image timestamp.")
    matched["satellite_source"] = VIIRS_SOURCE
    matched["elevation_source"] = DEM_SOURCE
    matched["extraction_version"] = EXTRACTION_VERSION
    matched["cleaned_sha256"] = cleaned_hash

    def exclude(reason, condition):
        matched.loc[matched["match_status"].eq("sampled") & condition, "match_status"] = reason

    exclude("no_cloud_free_local_pixel", ~matched["cloud_free_count"].ge(1))
    exclude("insufficient_buffer_coverage", ~matched[FRACTIONS].ge(MIN_VALID_FRACTION).all(axis=1))
    exclude("missing_dem", ~np.isfinite(matched["elevation_m"]))
    exclude("missing_radiance", ~np.isfinite(matched[RADIANCE]).all(axis=1))
    matched["match_status"] = matched["match_status"].replace("sampled", "eligible")
    if sha256_file(CLEAN_CSV) != cleaned_hash:
        raise RuntimeError("The cleaned file changed during extraction. Run extraction again.")
    temporary = TRAIN_CSV.with_suffix(".csv.tmp")
    matched.to_csv(temporary, index=False)
    temporary.replace(TRAIN_CSV)
    write_report("viirs_matching.md", "# VIIRS and elevation matching\n\n"
                 f"Joined {len(matched):,} cleaned records using {len(requests):,} coordinate-month requests. "
                 "Rows with inadequate matching remain in the output with their exclusion reason.\n"
                 + code_table(matched["match_status"].value_counts().to_frame("rows"))
                 + code_table(matched.groupby(["satellite_month", "match_status"]).size().unstack(fill_value=0)))
    return matched


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--project", default=os.environ.get("ASTROGAZE_EE_PROJECT"))
    args = parser.parse_args()
    try:
        extract_training_data(args.project)
    except (RuntimeError, FileNotFoundError) as error:
        parser.exit(1, f"VIIRS extraction blocked: {error}\n")
