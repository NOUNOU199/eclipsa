# AstroGaze implementation report

Delivery is a runnable four-engine system with explicit data/provider gaps. No production-readiness, calibrated ranking weights, globally optimal schedule, trained LightGBM or validated geographic darkness accuracy is claimed.

## 1. Actual structure

`src/astrogaze_engines/` contains contracts, astronomy, geography, observation_planning, site_selection, adapters/providers, config, CLI, demo, validation, notebook, preservation and verification runners. Root pyproject/README/.env.example/lockfile configure the isolated environment. Tests have unit, integration and regression suites. Scenarios retain the inspectable request and actual OpenNGC source subset. Reports contain outputs, reference comparisons, logs, schemas, preservation and Git evidence. No existing model project was duplicated. Exact created-file inventory follows below.

## 2. Astronomy engine

**IMPLEMENTED_AND_TESTED** offline positions, apparent RA/Dec, altitude/azimuth, geometric rise/set/transit, civil/nautical/astronomical darkness, Sun/Moon geometry, Moon phase/separation, moving planets, target-specific windows, directional horizon interpolation, UTC/local time labels, midnight/polar behavior and strict solar protection gates. Results retain input and algorithm provenance. Geometry is vectorized and cached per site/time grid. All requested target categories have contracts. Catalogue/event/minor-body coverage is **PARTIALLY_IMPLEMENTED**: sourced fixed coordinates and topocentric time tables work; unresolved targets return BLOCKED_BY_PROVIDER or BLOCKED_BY_DATA. No event dates, contacts or orbit solutions were invented.

## 3. Geography engine

**IMPLEMENTED_AND_TESTED** origin/manual/curated candidates, fixed-site mode, alternative sessions, coordinate validation, great-circle distance, distinct missing/zero routes, directed route legs, walking, setup, packing, access/opening hours, buffers, custom limits and return deadlines. Local DEM CRS sampling/slope and supplied horizon/OSM files are tested. Real DEM and verified-site catalogue remain **BLOCKED_BY_DATA**. Live ORS integration is **IMPLEMENTED_BUT_NOT_VALIDATED** against the service; request contracts/failures are tested without keys. Unknown access/evidence stays provisional, known private/closed sites cannot win. No driving time is inferred from straight-line distance.

## 4. Observation planning engine

**IMPLEMENTED_AND_TESTED** one-site deterministic scheduling, must-see/priority/closing-window ordering, complete-duration validation, exact endpoints plus sub-minute checks, distinct atmosphere/darkness/Moon handling, equipment compatibility, movement/settling reservations, configured equatorial flips and explicit missed reasons. Whole exposures never cross a reserved flip; equality and microsecond boundary cases are tested. Alt-az has no equatorial flip. Completed/in-progress times are preserved by the proposed-revision service; running exposures require explicit interruption. The scheduler is a greedy heuristic, not a global optimizer. Suitability weights remain **IMPLEMENTED_BUT_NOT_VALIDATED** scientifically.

## 5. Site selection engine

**IMPLEMENTED_AND_TESTED** orchestration of geographically feasible site/session options, hard constraints before ranking, required must-see policy, priority coverage, duration-weighted quality, travel/access and evidence hierarchy, deterministic ties, alternatives and no-winner explanations. Numeric summary is subordinate to this hierarchy. It consumes combined schedule quality and does not apply raw weather/Moon/darkness again. Missing geographic and environmental evidence receives no positive evidence credit.

## 6. Shared data contracts

Pydantic v2 models cover every requested request, target, equipment, geography, astronomy, environmental, schedule, recommendation and revision object. Numeric booleans/NaN/infinities, invalid coordinates/units/ranges, naive times, nonexistent local times, overlaps and truncated durations are rejected. UTC comparisons and IANA displays are explicit. Conditions are typed as ConditionAssessment/ConditionRisks/ConditionRisk/ConditionDataQuality/IndependentAtmosphericFactors, preserving Model 2's JSON names and independent UNKNOWN fields. Physical/equipment and meridian boundary tests passed. Generated schemas and data_contracts.md document the contract.

## 7. Existing model adapter status

Model 1 adapter **IMPLEMENTED_AND_TESTED** against the genuine saved baseline and a recorded coordinate. Its original DarknessEstimate domain payload, reference date, method, units, null Bortle/uncertainty and EXPERIMENTAL status remain. It is opt-in; default is compatible supplied map or UNKNOWN. No enhanced model is manufactured. Model 2 adapter **IMPLEMENTED_AND_TESTED** against the actual sibling conditions.py; six risks, source/units, rule version, thresholds, quality and RULE_BASED identifier remain. Gusts, seeing, transparency and aerosols are separate fields; no historical CSV becomes a forecast. No model training was attempted. Read-only `-B` subprocesses avoid namespace/dependency clashes.

## 8. Providers, policy and credentials

Local tests/demo need no credentials or internet. OpenNGC records have source URL, retrieval date, download SHA-256 and upstream CC-BY-SA attribution. Builtin ephemerides and supplied caches are reused. ORS optionally reads ORS_API_KEY; see .env.example (not automatically loaded). DEM source/datum and horizons must be supplied. Weather/verified sites/events/minor-body automatic providers remain unavailable as listed in limitations.md. No web scraping or secrets are hardcoded.

Gust screening is configured through `request.conditions_policy.wind_gust_high_mps`, default 30/3.6 m/s = 30 km/h. A measured value at or above this positive finite threshold blocks. An independent instrument maximum also blocks values above its maximum, so loosening the general threshold cannot override the equipment limit. The policy/version is saved in each schedule and tested at exact equality; existing Model 2 sustained-wind rules are unmodified. This additional threshold is an engineering safety policy, not outcome-calibrated science.

## 9. Final execution results

**102 tests passed; 0 failures; 0 errors; 0 skipped**, 116.00 seconds. This run followed the latest physical-number, typed-condition, gust, meridian and notebook changes. Full JUnit/console evidence: pytest_results.xml and verification_pytest.txt. All four independent CLI commands and both demo outcomes ran again with exit code 0. Exact recorded commands/logs: execution_evidence.json.

## 10. Scientific reference and notebook

Sixteen independent Skyfield/JPL DE421 position checks: maximum 10.659994 arcsec; two geometric rise/set differences [0.028614, 0.007992] seconds; Moon illumination fraction difference at most 0.000064076. Frames/refraction/time assumptions and limitations are detailed in engine_validation.md. Limited reference agreement is not a general accuracy claim.

Notebook status **IMPLEMENTED_AND_TESTED**: 7 cells executed through Jupyter in-process kernel, counts [1, 2, 3, 4, 5, 6, 7], nonempty actual output blocks [1, 1, 2, 2, 1, 2, 1], no cell error outputs. Its file was reopened and verified. Failure reporting is tested with an intentional failed cell: that isolated test records BLOCKED and the exact traceback. The initially requested elevated external-kernel launch was not executed because automatic approval review's refresh token was revoked. The successful in-process path needed no elevation, no security-setting changes and no connection-file ACL changes; it uses workspace runtime storage/in-memory history. Final runner logs are saved.

## 11. Actual demonstration outputs — SYNTHETIC DEMO DATA

Winner `nearer_open`; source, travel, permissions, skyline, weather and darkness inputs are explicitly synthetic. M57/M31 coordinates are real OpenNGC data and their positions calculated. A darker synthetic site loses because the must-see M57 is hidden by its western ridge. The nearer site fits:

- `M57`: 2025-09-20T20:42:53.333333+00:00 → 2025-09-20T21:02:53.333333+00:00, 20 on-target min, 1.5000 transition min.
- `M31`: 2025-09-20T21:03:45.696004+00:00 → 2025-09-20T21:18:45.696004+00:00, 15 on-target min, 0.8727 transition min.

Expected return home: `2025-09-20T21:57:09.029337+00:00`. Inspect demo_plan_output.json for all actual scores, route/arrival/setup information, typed weather assessments and reasons. These are policy scores on invented scenario evidence, not genuine observing recommendations. The custom zero-drive-budget case has `selected: null` in demo_no_feasible_output.json. Independent command outputs: geography_output.json, astronomy_output.json, planning_output.json, selection_output.json.

## 12. Outstanding limitations and development tasks

Live forecast/routing service validation, verified observing/access records, real terrain/skyline coverage, authoritative minor-body/event providers, stellar proper motions/light curves, mount pier-state details and field calibration of equipment/suitability policies remain. Finer skyline crossing solutions may be needed for narrow obstructions. No refraction/limb-corrected rise-set or event-contact prediction is claimed. Ancillary Skyfield expiry/NumPy warnings remain documented. CP-SAT/global optimality, backend/frontend/Live Flight Deck and ML training are **NOT_IMPLEMENTED** and out of scope. See limitations.md for explicit per-capability statuses.

## 13–15. Files and preservation

Modified pre-existing project files: **none**. 119 recorded readable Model 1/Model 2/backup/dataset/artifact/original-TIFF files verified unchanged. Zero new files inside those model projects. Four pre-existing inaccessible test-temp directories could not be inspected and were left untouched. Shared model environment dependencies were not replaced or downgraded. The new isolated environment is ignored. Git index has 0 files staged, zero suspicious staged files; no Git stage/commit/push/reset/clean/history action occurred.

Created files (generated runtime/virtualenv/bytecode/egg-info excluded):

- `.env.example`
- `.gitignore`
- `README.md`
- `notebooks/01_engine_validation.ipynb`
- `pyproject.toml`
- `reports/architecture.md`
- `reports/astronomy_output.json`
- `reports/astronomy_reference_validation.json`
- `reports/created_file_inventory.json`
- `reports/data_contracts.md`
- `reports/demo_no_feasible_output.json`
- `reports/demo_plan_output.json`
- `reports/engine_validation.md`
- `reports/execution_evidence.json`
- `reports/final_verification_summary.json`
- `reports/geography_output.json`
- `reports/git_final_status.txt`
- `reports/git_initial_state.txt`
- `reports/git_staging_audit.json`
- `reports/implementation_report.md`
- `reports/limitations.md`
- `reports/notebook_execution.json`
- `reports/planning_output.json`
- `reports/preservation_before.json`
- `reports/preservation_verification.json`
- `reports/pytest_results.xml`
- `reports/reference_document_0.txt`
- `reports/reference_document_1.txt`
- `reports/schemas/AstronomyPoint.schema.json`
- `reports/schemas/AstronomyResult.schema.json`
- `reports/schemas/BestObservationPlan.schema.json`
- `reports/schemas/ConditionAssessment.schema.json`
- `reports/schemas/ConditionDataQuality.schema.json`
- `reports/schemas/ConditionRisk.schema.json`
- `reports/schemas/ConditionRisks.schema.json`
- `reports/schemas/ConditionsPolicy.schema.json`
- `reports/schemas/Contract.schema.json`
- `reports/schemas/DarknessEstimate.schema.json`
- `reports/schemas/EphemerisSample.schema.json`
- `reports/schemas/EquipmentProfile.schema.json`
- `reports/schemas/EvidenceProvenance.schema.json`
- `reports/schemas/GeographicCandidates.schema.json`
- `reports/schemas/GeographicSite.schema.json`
- `reports/schemas/HorizonPoint.schema.json`
- `reports/schemas/HorizonProfile.schema.json`
- `reports/schemas/IndependentAtmosphericFactors.schema.json`
- `reports/schemas/ObservationSlot.schema.json`
- `reports/schemas/ObserverProfile.schema.json`
- `reports/schemas/Origin.schema.json`
- `reports/schemas/PlanRequest.schema.json`
- `reports/schemas/PlanRevision.schema.json`
- `reports/schemas/RankedSitePlan.schema.json`
- `reports/schemas/RankingPolicy.schema.json`
- `reports/schemas/RouteEstimate.schema.json`
- `reports/schemas/SiteCandidate.schema.json`
- `reports/schemas/SiteScheduleDraft.schema.json`
- `reports/schemas/TargetDefinition.schema.json`
- `reports/schemas/TargetRequest.schema.json`
- `reports/schemas/TimeWindow.schema.json`
- `reports/schemas/TravelConstraints.schema.json`
- `reports/schemas/WeatherSnapshot.schema.json`
- `reports/selection_output.json`
- `reports/verification_astronomy.txt`
- `reports/verification_demo.txt`
- `reports/verification_geography.txt`
- `reports/verification_notebook.txt`
- `reports/verification_planning.txt`
- `reports/verification_pytest.txt`
- `reports/verification_selection.txt`
- `reports/workspace_inventory.txt`
- `requirements-lock.txt`
- `scenarios/catalogue_reference.json`
- `scenarios/demo_plan.json`
- `src/astrogaze_engines/__init__.py`
- `src/astrogaze_engines/__main__.py`
- `src/astrogaze_engines/adapters/__init__.py`
- `src/astrogaze_engines/adapters/legacy.py`
- `src/astrogaze_engines/adapters/model1_darkness.py`
- `src/astrogaze_engines/adapters/model2_conditions.py`
- `src/astrogaze_engines/adapters/providers/__init__.py`
- `src/astrogaze_engines/adapters/providers/interfaces.py`
- `src/astrogaze_engines/adapters/providers/local.py`
- `src/astrogaze_engines/astronomy/__init__.py`
- `src/astrogaze_engines/astronomy/catalogue.py`
- `src/astrogaze_engines/astronomy/engine.py`
- `src/astrogaze_engines/cli.py`
- `src/astrogaze_engines/config/__init__.py`
- `src/astrogaze_engines/contracts/__init__.py`
- `src/astrogaze_engines/contracts/models.py`
- `src/astrogaze_engines/demo.py`
- `src/astrogaze_engines/geography/__init__.py`
- `src/astrogaze_engines/geography/elevation.py`
- `src/astrogaze_engines/geography/engine.py`
- `src/astrogaze_engines/geography/routing.py`
- `src/astrogaze_engines/notebook.py`
- `src/astrogaze_engines/observation_planning/__init__.py`
- `src/astrogaze_engines/observation_planning/constraints.py`
- `src/astrogaze_engines/observation_planning/engine.py`
- `src/astrogaze_engines/observation_planning/replanning.py`
- `src/astrogaze_engines/preservation.py`
- `src/astrogaze_engines/scenario.py`
- `src/astrogaze_engines/site_selection/__init__.py`
- `src/astrogaze_engines/site_selection/engine.py`
- `src/astrogaze_engines/validation.py`
- `src/astrogaze_engines/verify_delivery.py`
- `tests/conftest.py`
- `tests/integration/test_system.py`
- `tests/regression/test_reference.py`
- `tests/unit/test_astronomy.py`
- `tests/unit/test_contracts_geography.py`
- `tests/unit/test_final_boundaries.py`
- `tests/unit/test_notebook_runner.py`
- `tests/unit/test_planning.py`
- `tests/unit/test_providers.py`

## 16. Exact Windows PowerShell commands

```powershell
Set-Location C:\Users\CBBC\Desktop\eclipsa\astrogaze-engines
py -3.13 -m venv .venv
$python = '.\.venv\Scripts\python.exe'
& $python -m pip install -r requirements-lock.txt
& $python -m pip install -e '.[validation]'
& $python -B -m pytest tests/unit -q -p no:cacheprovider
& $python -B -m pytest tests/integration -q -p no:cacheprovider
& $python -B -m pytest tests/regression -q -p no:cacheprovider
& $python -B -m pytest -q -p no:cacheprovider --junitxml=reports/pytest_results.xml
& $python -B -m astrogaze_engines demo
& $python -B -m astrogaze_engines geography
& $python -B -m astrogaze_engines astronomy --site nearer_open
& $python -B -m astrogaze_engines planning --site nearer_open
& $python -B -m astrogaze_engines selection
& $python -B -m astrogaze_engines notebook
& $python -B -m astrogaze_engines.verify_delivery
```

The verification runner reruns the full test suite, all independent CLI commands, demo and notebook, validates actual JSON, verifies protected hashes and records Git staging state. No API key is needed. For optional ORS configure an environment variable and inject OpenRouteService in Python as documented in README.md; never put the key in a request/report. The engines and CLI remain reusable independently.

## 17. Delivery decision

Local engine calculations and policy behavior are IMPLEMENTED_AND_TESTED with the execution evidence above. Scientific/provider-dependent coverage remains PARTIALLY_IMPLEMENTED, BLOCKED_BY_DATA, BLOCKED_BY_PROVIDER or IMPLEMENTED_BUT_NOT_VALIDATED as explicitly itemized. This package is suitable for further integration and field validation, with no production readiness or universal observing success claim.
