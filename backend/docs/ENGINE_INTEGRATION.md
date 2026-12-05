# Best observation plan engine integration

Phase 1 spike connecting the FastAPI backend to the existing
`astrogaze_engines.SiteSelectionEngine`. The engine remains the decision maker;
the backend only translates saved-plan evidence, launches one engine process,
and types the response.

The integration is disabled by default. The existing
`POST /api/v1/plans/{planId}/recommendations` comparison endpoint is unchanged.

## Architecture

```
saved plan + comparison request
        |
        v
backend/app/planning/service.py     load owner-scoped snapshot, validate inputs
        |
        v
backend/app/planning/mappers.py     backend evidence -> engine contracts
        |
        v
backend/app/planning/engine_client.py
        |  JSON on stdin, one JSON object on stdout
        v
astrogaze_engines.runner            validates Scenario, calls SiteSelectionEngine
        |
        v
backend/app/planning/contracts.py   typed EngineBestPlan -> API response
```

There is no second engine and no new database table. Engine output is not
persisted. The database snapshot is read in a `REPEATABLE READ, READ ONLY`
transaction; `inputVersion` is checked again after the engine returns.

## Endpoint

`POST /api/v1/plans/{planId}/best-plan`

Request body: the existing comparison request (`expectedVersion`, `weather`,
`setupMinutes`, `packMinutes`, `access`, `candidateLimit`). The response is a
typed best-plan view with `selected`, `alternatives`, `modelStatus`, provenance,
quality flags, warnings and limitations.

Error details use `{"detail": {"code": "...", "message": "..."}}`:

| Status | Code examples | Meaning |
| --- | --- | --- |
| 503 | `ENGINE_INTEGRATION_DISABLED` | Feature flag is off |
| 404 | - | Plan not found or not owned by the caller |
| 409 | - | Plan changed while the engine was running |
| 422 | `UNSUPPORTED_TECHNIQUE`, `UNSUPPORTED_MIXED_TECHNIQUES`, `UNSUPPORTED_TARGET_CATEGORY`, `UNSUPPORTED_EQUIPMENT`, `MISSING_TARGET_COORDINATES`, `INVALID_EVENT_WINDOW`, `MISSING_OBSERVATION_WINDOW` | Inputs cannot be translated faithfully |
| 413 | `ENGINE_REQUEST_TOO_LARGE` | Translated packet exceeds 2 MB |
| 504 | `ENGINE_TIMEOUT` | Engine exceeded the timeout |
| 502 | `ENGINE_EXECUTION_FAILED`, `ENGINE_INVALID_RESPONSE`, `ENGINE_INVALID_REQUEST` | Engine process or response failed |
| 503 | `ENGINE_PACKAGE_UNAVAILABLE`, `ENGINE_INTERPRETER_UNAVAILABLE` | Engine checkout or interpreter is missing |

## Configuration

Backend settings (see `backend/.env.example`):

| Variable | Default | Meaning |
| --- | --- | --- |
| `ASTROGAZE_ENGINE_INTEGRATION_ENABLED` | `false` | Expose the endpoint |
| `ASTROGAZE_ENGINE_ROOT` | `<repo>/astrogaze-engines` | Engine checkout |
| `ASTROGAZE_ENGINE_PYTHON` | auto-detected | Engine interpreter |
| `ASTROGAZE_ENGINE_TIMEOUT_SECONDS` | `60` | Per-request process timeout, 1-300 |
| `ASTROGAZE_MODEL1_ALLOW_EXPERIMENTAL` | `false` | Opt in to the EXPERIMENTAL Model 1 adapter |

Interpreter auto-detection checks `astrogaze-engines/.venv` (Windows and POSIX
layouts), then the repository `.venv`, then the backend interpreter. Set
`ASTROGAZE_ENGINE_PYTHON` explicitly in deployment. The engine environment is
separate from the backend environment; it needs the engine package and its
scientific dependencies.

The subprocess receives only an allow-listed environment (`PATH`, Windows
system paths, locale/timezone, home, and the engine model paths
`ASTROGAZE_MODEL1_ROOT`, `ASTROGAZE_MODEL2_ROOT`, `ASTROGAZE_DEM_PATH`,
`ORS_API_KEY`). It never receives `DATABASE_URL`, Supabase secrets, or other
backend credentials. stdout/stderr are not forwarded verbatim.

## Runner protocol

stdin, exactly one JSON object:

```json
{
  "scenario": {
    "label": "backend-plan:<planId>:v<version>",
    "request": { "...": "engine PlanRequest" },
    "weather": [],
    "darkness": []
  },
  "options": {"allow_experimental_model1": false}
}
```

stdout, exactly one JSON object: a `BestObservationPlan`, or
`{"error": {"code": "...", "message": "..."}}`. Diagnostics go to stderr. The
runner exits non-zero on an error. Limits: 2 MB in, 8 MB out.

The runner validates the real `Scenario` contract and calls the real
`SiteSelectionEngine.recommend`. Weather and darkness go through
`SuppliedWeather`/`SuppliedDarkness`; Model 1 is an opt-in `Model1Darkness`
adapter; Model 2 remains `RULE_BASED`.

## Mapping decisions and limitations

- Engine target IDs are saved plan-target UUIDs, so the same catalogue target
  can appear more than once. Slots map back to `planTargetId` and `targetId`.
- `photo` maps to `astrophotography`. Visual + naked eye/binoculars/telescope
  maps to `naked_eye`/`binocular`/`visual_telescope`. Visual + camera, unknown,
  or mixed techniques is a 422 rather than a guess.
- Object types are normalised by keyword. Unknown types are rejected.
- Backend `slewSeconds` is a duration; engine `slew_speed_deg_s` is a rate. They
  are deliberately not converted. The limitation is returned to the client.
- Wind and gust are converted separately from km/h to m/s. Transparency and
  dust are not mapped because their units/semantics are not declared.
- Bortle-only darkness is not converted to mag/arcsec². Unavailable or
  Bortle-only evidence is `UNKNOWN`/`UNAVAILABLE`, never invented brightness.
- Coarse horizon sectors are sampled at 0/25/50/75/100%, clamped to the engine's
  `-5..90` range, marked `REPORTED`/`PARTIAL`, and flagged as an approximation.
- Routes use directed outbound and return legs. Walking distance is derived from
  supplied walk minutes at 1.2 m/s. Missing access or walking evidence makes the
  route unavailable instead of assuming zero travel.
- Backend supplies no per-target minimum altitude; the engine minimum is 0°.
  Moon separation is 0° for stars and 20° for other categories, derived from the
  existing backend geometry policy.

## Model status

`modelStatus` is capability status, not calibrated confidence:

- `model1`: `EXPERIMENTAL` when Model 1 actually produced the darkness evidence;
  `DISABLED` when the opt-in is off; `UNAVAILABLE` when the opt-in is on but no
  experimental output was produced.
- `model2Conditions`: `RULE_BASED` when hourly assessments exist; otherwise
  `UNAVAILABLE`.
- `model2Lightgbm`: always `MODEL_UNAVAILABLE`; no trained artifact is used.

The engine `overallScore` is an engineering summary, not a probability. The
response includes that limitation and the model-status warnings.

## Tests

From `backend/`, set up its documented environment and local PostgreSQL, then:

```
uv run python -m pytest -q tests/test_contract_mapping.py
uv run python -m pytest -q tests/test_engine_client.py
uv run python -m pytest -q tests/test_engine_integration.py
uv run python -m pytest -q
```

The end-to-end integration test is skipped unless the resolved engine
interpreter can import `pydantic` and `astropy`. To exercise it, create the
engine environment described in `astrogaze-engines/README.md` and point
`ASTROGAZE_ENGINE_PYTHON` at that interpreter.

Engine checks remain the engine README's commands. This integration adds no
engine algorithm, model artifact, migration or dataset change.
