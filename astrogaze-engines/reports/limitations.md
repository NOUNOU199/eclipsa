# Known limitations and capability status

This package is a reusable decision-system implementation, not a validated field recommendation product. Passing tests establishes the tested behavior, not universal scientific accuracy or forecast reliability. No training occurs.

| Capability | Status | Limit |
| --- | --- | --- |
| Four engines, contracts, deterministic schedule/ranking, CLI | IMPLEMENTED_AND_TESTED | Test evidence in engine_validation.md and pytest XML |
| Solar system Sun/Moon/Mercury–Neptune | IMPLEMENTED_AND_TESTED | Offline Astropy builtin ephemerides; no Pluto/minor-body orbit solution bundled |
| Fixed stars, doubles/variables, clusters, nebulae, galaxies | PARTIALLY_IMPLEMENTED | Real supplied ICRS coordinates calculate; two real OpenNGC demo records cached. No full star catalogue, proper-motion/variable-light-curve or double-orbit solution bundled |
| Comets/minor planets | BLOCKED_BY_PROVIDER for unresolved bodies | Sourced, site-specific topocentric TETE ephemeris tables can be interpolated; no extrapolation, orbit integration or automatic Horizons connection |
| Eclipses, occultations, transits, showers/events | PARTIALLY_IMPLEMENTED | Apply supplied authoritative event windows and geometry. Local events need matching site applicability. No invented contacts, local eclipse path or meteor rate. Catalogue/window absence is BLOCKED_BY_DATA |
| Solar safety | IMPLEMENTED_AND_TESTED | User attestation of certified compatible protection; package cannot inspect the physical filter or instrument |
| Rise/set/transit and twilight | IMPLEMENTED_AND_TESTED | Center/geometric, airless. Crossings within interval, interpolated on fine grid; no exact limb/refraction solution |
| Horizon | IMPLEMENTED_AND_TESTED | User directional profiles interpolate around 360°. Unknown skyline is geometric only. No automatic DEM panorama generation |
| Local DEM elevation/slope | IMPLEMENTED_AND_TESTED on synthetic raster | Real DEM BLOCKED_BY_DATA; caller supplies metre raster and vertical datum. 3×3 terrain slope is not access certification |
| OSM and curated sites | PARTIALLY_IMPLEMENTED | File-backed supplied OSM GeoJSON/curated records. No verified observing-site catalogue or live Overpass discovery bundled |
| openrouteservice | IMPLEMENTED_BUT_NOT_VALIDATED against live service | Directed requests, missing key/network handling tested with fixtures. Requires API key and supplied final walk; no live traffic guarantee |
| Live weather, measured seeing/transparency/dust | BLOCKED_BY_PROVIDER | Supplied timestamped snapshots accepted. No live forecast provider bundled, no historical CSV substituted |
| Model 1 | IMPLEMENTED_AND_TESTED adapter, EXPERIMENTAL estimate | Original negative geographic R² remains; opt-in only, not a validated artificial-light map. No enhanced artifact |
| Model 2 | IMPLEMENTED_AND_TESTED operational adapter | Real original RULE_BASED rules, typed outputs, no trained LightGBM. Rule thresholds are not telescope-outcome calibrated |
| Gust blocking | IMPLEMENTED_AND_TESTED | Versioned configurable positive m/s threshold; default 30 km/h equivalent. Independent instrument limit also enforced |
| Weather/target suitability and ranking weights | IMPLEMENTED_BUT_NOT_VALIDATED scientifically | Engineering policy, no confidence probability or expected success accuracy |
| Replanning | IMPLEMENTED_AND_TESTED | Calculation/proposed revision only. Protects actual records; no live GPS, session tracking or persistence backend |
| Global schedule optimality | NOT_IMPLEMENTED | Greedy heuristic can miss better reorderings; no CP-SAT optimization claim |

The Skyfield data package emits a warning that its ancillary `finals2000A.all` file is expired. Reference calculations explicitly use `load.timescale(builtin=True)` and do not load that ancillary file. The actual comparison is limited to the documented 2025 cases; future Earth-orientation precision and leap-second changes still require maintenance. Skyfield also emits a NumPy 2.5 deprecation warning. These are retained in test logs, not silently suppressed.

The external-kernel notebook launch initially could not pass automatic approval review because the session refresh token was revoked. It was not executed under elevated permissions. The supported in-process Jupyter runner stays inside the sandbox, uses in-memory history and a workspace IPython runtime, and captures actual kernel outputs. Its final execution status is recorded independently; if execution fails, the runner records BLOCKED with the traceback and propagates the error.

Further development should add vetted observing-site records, authoritative local event/ephemeris services, validated live forecast contracts, maintained catalogue proper motions, physical equipment/pier-state validation, finer horizon boundary root finding where necessary, and field validation of the suitability policy. Atmospheric directionality, optics temperature, aerosol wavelength and sub-hour forecasts remain evidence gaps rather than inferred values.
