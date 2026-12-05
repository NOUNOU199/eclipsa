"""Inspect and clean the Globe at Night annual campaign export."""

from hashlib import sha256
from pathlib import Path
import numpy as np
import pandas as pd

ROOT = Path(__file__).resolve().parents[1]
RAW = ROOT / "data" / "raw"
PROCESSED = ROOT / "data" / "processed"
REPORTS = ROOT / "reports"
MODELS = ROOT / "models"
RAW_CSV = RAW / "GaN2025.csv"
CLEAN_CSV = PROCESSED / "cleaned_data.csv"
TRAIN_CSV = PROCESSED / "training_data.csv"
TARGET = "sqm_mag_arcsec2"
UNIT = "mag/arcsec²"
SOURCE = "Globe at Night annual campaign (GaN2025.csv)"
COORDS = ["latitude", "longitude"]


def csv_fingerprint(path):
    """Hash CSV content independent of Git's Windows newline translation."""
    return sha256(path.read_bytes().replace(b"\r\n", b"\n").replace(b"\r", b"\n")).hexdigest()


def load_raw():
    frame = pd.read_csv(RAW_CSV, dtype={"ID": "string", "SQMSerial": "string"})
    expected = {
        "ID", "ObsType", "Latitude", "Longitude", "Elevation(m)", "LocalDate",
        "LocalTime", "UTDate", "UTTime", "LimitingMag", "SQMReading", "SQMSerial",
        "CloudCover", "Constellation", "SkyComment", "LocationComment", "Country",
    }
    if missing := expected - set(frame):
        raise ValueError(f"Expected campaign export columns are missing: {sorted(missing)}")
    return frame


def utc_timestamps(frame):
    return pd.to_datetime(
        frame["UTDate"] + " " + frame["UTTime"],
        format="%Y-%m-%d %H:%M", utc=True, errors="coerce",
    )


def missing_values(frame):
    return pd.DataFrame({
        "missing": frame.isna().sum(), "percent": frame.isna().mean().mul(100).round(2),
    })


def code_table(frame):
    return f"\n```text\n{frame.to_string()}\n```\n"


def write_report(filename, content):
    REPORTS.mkdir(exist_ok=True)
    (REPORTS / filename).write_text(content, encoding="utf-8")


def save_figure(fig, filename):
    REPORTS.mkdir(exist_ok=True)
    fig.savefig(REPORTS / filename, dpi=145, bbox_inches="tight")


def sun_moon_altitudes(frame):
    from astropy import units as u
    from astropy.coordinates import AltAz, EarthLocation, get_body, solar_system_ephemeris
    from astropy.time import Time
    from astropy.utils import iers

    observer = EarthLocation.from_geodetic(
        frame["Longitude"].to_numpy() * u.deg, frame["Latitude"].to_numpy() * u.deg,
    )
    # Pressure zero gives geometric altitude. Use the bundled IERS table offline.
    with iers.conf.set_temp("auto_download", False), solar_system_ephemeris.set("builtin"):
        times = Time(frame["timestamp_utc"].dt.strftime("%Y-%m-%dT%H:%M:%S").tolist(),
                     format="isot", scale="utc")
        horizon = AltAz(obstime=times, location=observer, pressure=0 * u.hPa)
        return {
            body: get_body(body, times, observer).transform_to(horizon).alt.deg
            for body in ("sun", "moon")
        }


def clean_sqm(raw):
    """Return eligible readings and the first exclusion reason for every source row."""
    data = raw.copy()
    data["timestamp_utc"] = utc_timestamps(data)
    data[TARGET] = pd.to_numeric(data["SQMReading"], errors="coerce")
    exclusion = pd.Series("retained", index=data.index, dtype="string")

    def reject(reason, mask):
        exclusion.loc[exclusion.eq("retained") & mask.fillna(False)] = reason

    reject("exact duplicate row", raw.duplicated())
    reject("unsupported observation type", ~data["ObsType"].eq("GAN"))
    reject("missing measurement ID", data["ID"].isna())
    reject("conflicting duplicate measurement ID", data.loc[exclusion.eq("retained"), "ID"]
           .duplicated(keep=False).reindex(data.index, fill_value=False))
    reject("invalid coordinates", ~(data["Latitude"].between(-90, 90)
                                    & data["Longitude"].between(-180, 180)))
    reject("invalid UTC timestamp", data["timestamp_utc"].isna())
    reject("missing SQM reading", data["SQMReading"].isna())
    reject("non-numeric or non-finite SQM reading", ~np.isfinite(data[TARGET]))
    reject("outside nominal SQM-L range [7, 23]", ~data[TARGET].between(7, 23))

    # Station IDs are absent. Use an exact-location event key (within about 1 m)
    # and the source's minute precision. Ambiguous labels for one event are removed.
    data["coordinate_site"] = (
        data["Latitude"].round(5).map("{:.5f}".format) + "," +
        data["Longitude"].round(5).map("{:.5f}".format)
    ).str.replace(r"(?<!\d)-0\.00000", "0.00000", regex=True)
    event = ["coordinate_site", "timestamp_utc"]
    available = data.loc[exclusion.eq("retained")]
    conflicts = available.groupby(event)[[TARGET, "CloudCover"]].transform("nunique").gt(1).any(axis=1)
    reject("conflicting readings or cloud reports for one site-minute",
           conflicts.reindex(data.index, fill_value=False))
    available = data.loc[exclusion.eq("retained")]
    duplicates = available.sort_values("ID").duplicated(event, keep="first")
    reject("duplicate reading at one site-minute", duplicates.reindex(data.index, fill_value=False))
    reject("cloud cover missing or reported other than clear", ~data["CloudCover"].eq("clear").fillna(False))

    # These campaign rows explicitly describe an ambiguous meter direction or aurora.
    # Free-text notes are not a comprehensive cloud, obstruction, or pointing log.
    aurora_ids = {
        "341491", "340062", "340061", "340029", "339974", "339973", "339971",
        "339963", "339962", "339961", "336977", "331528", "330489", "329303",
    }
    reject("aurora observed or suspected in source comment", data["ID"].isin(aurora_ids))
    reject("ambiguous off-zenith meter direction in source comment", data["ID"].eq("341609"))

    candidates = data.loc[exclusion.eq("retained")]
    for body in ("sun", "moon"):
        data[f"{body}_altitude_deg"] = np.nan
    if not candidates.empty:
        for body, altitudes in sun_moon_altitudes(candidates).items():
            data.loc[candidates.index, f"{body}_altitude_deg"] = altitudes
        eligible = exclusion.eq("retained")
        reject("unavailable ephemeris", eligible & ~np.isfinite(
            data[["sun_altitude_deg", "moon_altitude_deg"]]).all(axis=1))
        reject("Sun above -18 degrees", data["sun_altitude_deg"].gt(-18))
        reject("Moon above -1 degree", data["moon_altitude_deg"].gt(-1))

    data["station_id"] = pd.Series(pd.NA, index=data.index, dtype="string")
    data["pointing_evidence"] = "zenith instructed by campaign protocol; per-row pointing unverified"
    data["measurement_quality_flag"] = pd.Series(pd.NA, index=data.index, dtype="string")
    data["atypical_sqm_review_flag"] = ~data[TARGET].between(16, 22)
    data["source"] = SOURCE
    cleaned = data.loc[exclusion.eq("retained")].rename(columns={
        "ID": "measurement_id", "Latitude": "latitude", "Longitude": "longitude",
        "Country": "reported_region", "Elevation(m)": "reported_elevation_m",
        "SQMSerial": "sqm_serial", "CloudCover": "reported_cloud_cover",
    })
    columns = [
        "measurement_id", "station_id", "coordinate_site", "timestamp_utc", *COORDS,
        "reported_elevation_m", TARGET, "reported_region", "sqm_serial", "reported_cloud_cover",
        "sun_altitude_deg", "moon_altitude_deg", "pointing_evidence", "measurement_quality_flag",
        "atypical_sqm_review_flag",
        "source", "SkyComment", "LocationComment",
    ]
    audit = pd.DataFrame({"measurement_id": raw["ID"], "outcome": exclusion})
    return cleaned[columns].copy(), audit
