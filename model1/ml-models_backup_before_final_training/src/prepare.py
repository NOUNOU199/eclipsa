"""Inspect the original SQM data or rebuild cleaning outputs in a separate file."""

import argparse
from pathlib import Path
import matplotlib.pyplot as plt
import numpy as np
import pandas as pd

from .sqm import (CLEAN_CSV, RAW_CSV, REPORTS, ROOT, TARGET, UNIT, clean_sqm,
                  code_table, load_raw, missing_values, save_figure, utc_timestamps, write_report)


def inspect():
    raw = load_raw()
    print(raw.head(10))
    print(f"{len(raw):,} rows and {raw.shape[1]} columns")
    schema = missing_values(raw).assign(dtype=raw.dtypes.astype(str))[["dtype", "missing", "percent"]]
    print(schema)
    print(raw.describe(include="all").T)
    print(f"Exact duplicate rows: {raw.duplicated().sum()}")
    print(f"Repeated measurement IDs: {raw['ID'].duplicated().sum()}")

    time = utc_timestamps(raw)
    sqm = pd.to_numeric(raw["SQMReading"], errors="coerce")
    reported = raw["SQMReading"].notna()
    algeria = raw["Country"].str.strip().str.casefold().eq("algeria").fillna(False)
    coordinate_valid = raw["Latitude"].between(-90, 90) & raw["Longitude"].between(-180, 180)
    coverage = raw.assign(sqm_reported=reported).groupby("Country", dropna=False).agg(
        rows=("ID", "size"), sqm_reported=("sqm_reported", "sum")
    ).sort_values("rows", ascending=False)
    print(f"UTC range: {time.min()} through {time.max()}. Invalid timestamps: {time.isna().sum()}.")
    print(f"Invalid coordinates: {(~coordinate_valid).sum()}. Reported region labels: {len(coverage)}.")
    print(raw["ObsType"].value_counts(dropna=False).to_frame("rows"))
    print(pd.crosstab(raw["CloudCover"], reported))
    print(coverage)
    print(raw.loc[algeria, ["ID", "Latitude", "Longitude", "UTDate", "UTTime", "SQMReading", "CloudCover"]])
    if raw["SQMSerial"].notna().any():
        print(raw.loc[reported, "SQMSerial"].dropna().value_counts().head(15).to_frame("rows"))
    else:
        print("Station counts are unavailable. Coordinate sites are shown as a proxy for repeat locations.")

    fig, axes = plt.subplots(2, 3, figsize=(17, 9), layout="constrained")
    schema["percent"].sort_values().plot.barh(ax=axes[0, 0], title="Missing values (%)")
    for axis, name in [(axes[0, 1], "Elevation(m)"), (axes[0, 2], "LimitingMag")]:
        axis.hist(raw[name].replace([np.inf, -np.inf], np.nan).dropna(), bins=25)
        axis.set(xlabel=name, ylabel="Rows", title=f"Raw {name} distribution")
    nominal = sqm.between(7, 23)
    axes[1, 0].hist(sqm[nominal], bins=25)
    axes[1, 0].set(xlabel="Reported SQM (mag/arcsec²)", ylabel="Rows",
                  title=f"Nominal SQM range ({int((reported & ~nominal).sum())} reported values outside)")
    for mask, label, color, size in [
        (coordinate_valid, "All campaign rows", "lightgray", 6),
        (coordinate_valid & reported, "Reported SQM", "#245d99", 8),
        (coordinate_valid & algeria, "Algeria", "#d05c22", 19),
    ]:
        axes[1, 1].scatter(raw.loc[mask, "Longitude"], raw.loc[mask, "Latitude"],
                           label=label, color=color, s=size, alpha=0.65)
    axes[1, 1].legend()
    axes[1, 1].set(xlabel="Longitude", ylabel="Latitude", title="Observation locations")
    sqm_sites = raw.loc[reported & coordinate_valid, ["Latitude", "Longitude"]].round(5).value_counts()
    axes[1, 2].barh([str(site) for site in sqm_sites.head(10).index[::-1]], sqm_sites.head(10).values[::-1])
    axes[1, 2].set(xlabel="Rows with a reported SQM", title="Most sampled coordinate sites")
    save_figure(fig, "inspection.png")
    plt.close(fig)

    report = (
        "# Globe at Night data inspection\n\n"
        f"Workspace input: `{RAW_CSV.relative_to(ROOT).as_posix()}`. The local snapshot has {len(raw):,} rows "
        f"and {raw.shape[1]} columns. It is the mixed annual campaign export. "
        f"{reported.sum():,} rows have a reported optional instrument reading and {(~reported).sum():,} are missing it. "
        "The label unit is mag/arcsec². Visual limiting magnitude is a separate field. "
        "The monitoring-network export instead has `nsb`, `device_code`, and SQM-LE serial fields.\n\n"
        f"Exact duplicates: {raw.duplicated().sum():,}. Repeated IDs: {raw['ID'].duplicated().sum():,}. "
        f"Invalid coordinates: {(~coordinate_valid).sum():,}. Invalid UTC timestamps: {time.isna().sum():,}. "
        f"UTC coverage: {time.min()} through {time.max()}. "
        f"Region labels: {len(coverage)}. Algeria: {algeria.sum()} observations, {(algeria & reported).sum()} with a reported SQM.\n\n"
        f"SQM serials present: {raw['SQMSerial'].notna().sum()}. Station IDs and structured instrument quality "
        f"flags are absent. Range among parsed SQM readings: {sqm.min():g} to {sqm.max():g}. "
        f"{(reported & ~nominal).sum()} submitted values fall outside the nominal [7, 23] range or fail parsing.\n\n"
        "## Column completeness\n" + code_table(schema) +
        "\n## Observation types and cloud categories\n" + code_table(raw["ObsType"].value_counts(dropna=False).to_frame("rows")) +
        code_table(pd.crosstab(raw["CloudCover"], reported)) +
        "\n## Coordinate ranges\n" + code_table(raw[["Latitude", "Longitude", "Elevation(m)"]].describe().round(3)) +
        "\n## Regions\n" + code_table(coverage) +
        "\nSee [the inspection plot](inspection.png) for distributions and coordinate coverage.\n\n"
        "Sources: [Globe at Night annual campaign](https://globeatnight.org/maps-data/), "
        "[monitoring network schema](https://globeatnight.org/gan-mn/), "
        "[SQM-L operating range](https://www.unihedron.com/projects/darksky/faqsqml.php).\n"
    )
    write_report("inspection.md", report)


def rebuild_cleaned(output):
    if output.suffix.lower() != ".csv" or output.resolve() in {CLEAN_CSV.resolve(), RAW_CSV.resolve()}:
        raise ValueError("Choose a separate .csv output. The original and canonical cleaned files are preserved.")
    raw = load_raw()
    cleaned, audit = clean_sqm(raw)
    counts = audit["outcome"].value_counts().to_frame("rows")
    missing = missing_values(cleaned)
    summary = cleaned[TARGET].describe().to_frame(TARGET)
    print(counts, missing, summary)
    print(cleaned.head(10))

    output.parent.mkdir(exist_ok=True, parents=True)
    REPORTS.mkdir(exist_ok=True)
    temporary = output.with_suffix(".csv.tmp")
    cleaned.to_csv(temporary, index=False)
    temporary.replace(output)
    audit.to_csv(REPORTS / "cleaning_audit.csv", index=False)
    fig, ax = plt.subplots(figsize=(8, 4), layout="constrained")
    ax.hist(cleaned[TARGET], bins=25, color="#245d99")
    ax.set(xlabel=f"SQM ({UNIT})", ylabel="Rows", title="Eligible campaign SQM readings")
    save_figure(fig, "cleaned_sqm.png")
    plt.close(fig)

    algeria = cleaned["reported_region"].eq("Algeria")
    write_report("cleaning.md", (
        "# SQM cleaning report\n\n"
        f"Original rows: {len(raw):,}. Retained: {len(cleaned):,}. Removed: {len(raw) - len(cleaned):,}. "
        f"Retained Algeria rows: {algeria.sum()}. Coordinate sites: {cleaned['coordinate_site'].nunique():,}.\n\n"
        "The audit gives one first exclusion per source row. A measurement event is a five-decimal coordinate plus "
        "UTC minute. Conflicting readings or cloud categories exclude the entire event. Identical event readings "
        "keep the lowest lexically sorted source ID. Numeric screening uses the nominal 7–23 SQM-L range. "
        "Reported clear conditions, Sun altitude ≤ −18° and Moon altitude ≤ −1° apply to the surviving events. "
        "Astropy uses offline ephemerides with geometric topocentric altitudes at the WGS84 ellipsoid.\n\n"
        "Zenith is the campaign instruction. Individual pointing, calibration, verified cloud conditions and "
        "station identity are unavailable. Readings are observer-reported instrument values and remain subject "
        "to source entry errors. A limited review of source notes excluded explicit cases of aurora and ambiguous pointing.\n"
        f"Retained readings flagged as atypical (outside 16\u201322): {cleaned['atypical_sqm_review_flag'].sum()}.\n"
        + code_table(counts) + "\n## Remaining missing values\n" + code_table(missing)
        + "\n## Final SQM distribution (mag/arcsec²)\n" + code_table(summary.round(3))
        + "\n[Row-level audit](cleaning_audit.csv) and [SQM histogram](cleaned_sqm.png).\n"
    ))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    commands.add_parser("inspect", help="Summarize the source and regenerate its report and plots.")
    commands.add_parser("clean", help="Rebuild observations in a separate CSV.").add_argument(
        "--output", required=True, type=Path
    )
    args = parser.parse_args()
    try:
        if args.command == "inspect":
            inspect()
        else:
            rebuild_cleaned(args.output)
    except (OSError, ValueError) as error:
        parser.exit(1, f"SQM preparation failed: {error}\n")


if __name__ == "__main__":
    main()
