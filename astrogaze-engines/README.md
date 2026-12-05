# AstroGaze decision engines

Four Python services calculate a feasible observing plan from **place + date + hour + target schedule**. They run independently and through a common orchestrator. No model training, backend, frontend, authentication or tracking is included.

The demonstration uses **SYNTHETIC DEMO DATA** for all locations, access permissions, routes, horizons, weather and darkness. M57/M31 coordinates are real cached OpenNGC records; their sky positions are calculated. This is an executable acceptance scenario, not a real trip recommendation.

## Windows PowerShell

Use the isolated engine environment. Do not install these packages into the model environment.

```powershell
Set-Location C:\Users\CBBC\Desktop\eclipsa\astrogaze-engines
py -3.13 -m venv .venv
$python = '.\.venv\Scripts\python.exe'
& $python -m pip install -e '.[validation]'

# Unit, integration, independent reference and entire suite
& $python -B -m pytest tests/unit -q -p no:cacheprovider
& $python -B -m pytest tests/integration -q -p no:cacheprovider
& $python -B -m pytest tests/regression -q -p no:cacheprovider
& $python -B -m pytest -q -p no:cacheprovider --junitxml=reports/pytest_results.xml

# Creates input, successful comparison and deliberately infeasible comparison JSON
& $python -B -m astrogaze_engines demo

# Execute the actual notebook in a sandboxed, in-process Jupyter kernel
& $python -B -m astrogaze_engines notebook

# Each engine independently, using the inspectable scenario
& $python -B -m astrogaze_engines geography --input scenarios/demo_plan.json
& $python -B -m astrogaze_engines astronomy --input scenarios/demo_plan.json --site nearer_open
& $python -B -m astrogaze_engines planning --input scenarios/demo_plan.json --site nearer_open
& $python -B -m astrogaze_engines selection --input scenarios/demo_plan.json

# Independent scientific comparison and preservation check
& $python -B -m astrogaze_engines validate
& $python -B -c 'from astrogaze_engines.preservation import verify; print(verify())'
```

`requirements-lock.txt` records the versions actually used, including validation dependencies. For a version-pinned fresh environment install it before `pip install -e '.[validation]'`. The application dependencies are specified separately in `pyproject.toml`.

Inspect [implementation report](reports/implementation_report.md), [validation](reports/engine_validation.md), [limitations](reports/limitations.md), [contracts](reports/data_contracts.md), [architecture](reports/architecture.md), and [executed notebook](notebooks/01_engine_validation.ipynb). The notebook calls the modules; it does not duplicate their algorithms. Its execution status, counts and errors are recorded in `reports/notebook_execution.json`.

## Python services and providers

```python
from astrogaze_engines.scenario import load_scenario
from astrogaze_engines.demo import services

scenario = load_scenario("scenarios/demo_plan.json")  # explicitly synthetic
result = services(scenario).recommend(scenario.request)
print(result.model_dump_json(indent=2))
```

The public services are `AstronomyEngine.calculate`, `GeographyEngine.candidates`, `ObservationPlanningEngine.build`, `SiteSelectionEngine.recommend`, and the calculation-only `observation_planning.replan`. Planning receives exactly one site and never calls site selection. Date/window options are alternative single observing sessions; the selector compares each site/session independently.

Provider protocols live in `adapters/providers/interfaces.py`. Supply verified records with provenance through `SuppliedWeather`, `SuppliedDarkness`, `CuratedSites`, `SuppliedRouting`, `SuppliedHorizon`, the file-backed `OpenNGCCatalogue`, `OSMGeoJSONSites`, or the optional `RasterDEM`. No site catalogue, DEM or live forecast is bundled. Unknown providers remain unknown. A route to a parking/access point and the final walk are separate; lack of a distinguished access point is flagged. Great-circle distances are geographic context and are never converted to driving times.

`OpenRouteService` makes two directed API requests when configured. `.env.example` lists variable names; the package does **not** automatically load `.env` files. Set the environment variable in the launching PowerShell session:

```powershell
$env:ORS_API_KEY = '<your key>'
```

Then construct `GeographyEngine(routing=OpenRouteService())` in Python. Remote routing also requires a supplied final walking distance; it never assumes zero. Routes are ordinary provider estimates without live traffic guarantees. Local tests and demo require no API key or internet. Provider network failures return explicit unknown/unavailable evidence. OSM is a supplied GeoJSON interface, not a web scraper, and OSM `access=yes` does not certify an astronomical site as open.

The existing sibling Model 2 interpreter runs `conditions.assess_hour` with `-B`, preserving six independent risks, method, thresholds and quality fields. Results are validated as `ConditionAssessment`. Model 1's optional adapter defaults to UNKNOWN unless a compatible dated-map source is supplied or `Model1Darkness(allow_experimental=True)` is explicitly selected. The latter preserves its original `DarknessEstimate` payload and EXPERIMENTAL status. No geographic accuracy or trained LightGBM is claimed. The existing projects are neither copied nor modified.

## Gust threshold and mount boundaries

The planning request carries a validated, versioned additional policy:

```json
"conditions_policy": {
  "version": "conditions-policy-0.1",
  "wind_gust_high_mps": 8.333333333333334
}
```

This default equals **30 km/h** and is an uncalibrated conservative engineering screen. A measured gust **at or above** this threshold blocks the slot. Set another strictly positive finite value for an explicitly justified policy; it is separate from, and does not modify, Model 2's sustained-wind rule. An equipment-specific `max_gust_mps` is also enforced: measurements **above** that instrument limit block the slot even if the general policy is looser. An unknown gust is flagged and never inferred from sustained wind. Missing weather reduces suitability and makes the plan provisional.

Meridian flips apply only to an explicitly configured equatorial mount with a positive declared flip duration. A crossing strictly inside an exposure cannot split that exposure. Several whole short exposures can bracket a reserved flip pause. A flip exactly at an exposure's end does not extend that completed exposure; one exactly at its start requires the proper pier side before beginning. The scheduler reserves a crossing at either pointing-transition boundary before starting the exposure. Alt-az and binocular/naked-eye modes receive no equatorial flip instruction. Dedicated tests cover equality and one-microsecond offsets.

## Scientific and ranking limits

Astronomy uses topocentric apparent vacuum AltAz, ICRS fixed-input coordinates, TETE output equatorial coordinates and offline bundled Earth-orientation data. Rise/set/transit refer only to crossings inside the calculation interval. Rise/set use geometric center altitude zero, not a refraction- or limb-corrected apparent horizon. Skyline windows are conservatively sampled, then exact candidate endpoints and sub-minute interior samples are rechecked. Default planning starts advance five minutes; default boundary checks are 30 seconds. Narrower obstructions may require finer sampling. A geometric horizon is never represented as the true skyline.

Target categories and techniques are separate. Faint deep-sky targets default to astronomical darkness and Moon separation; planets and the Moon use less restrictive twilight rules. The Moon is not penalized for being close to itself. Solar requests are blocked unless certified, instrument-compatible protection is explicitly confirmed. Events require sourced windows; location-dependent events also require site applicability. Unknown asteroid/comet ephemerides, event contacts and catalogue targets return capability statuses, never invented positions or dates.

The scheduler is deterministic and greedy, not globally optimal. Ranking is lexicographic: hard feasibility, must-see completion, priority coverage, duration-weighted schedule quality, useful duration, travel/access, evidence, stable ID and session time. The displayed engineering summary is `0.60 * schedule_quality + 0.25 * travel_accessibility + 0.15 * evidence_quality`; it does not replace the lexicographic hierarchy or represent a probability. Site selection does not add a second Moon/cloud/darkness penalty. See the contracts report for the target-level formula and missing-data handling.
