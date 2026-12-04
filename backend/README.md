# AstroGaze backend · Milestone 1

Website and Flutter clients can save, reopen and edit an observation draft through one FastAPI application. PostgreSQL holds the shared catalogue and each observer's plans. The initial [Alembic revision](migrations/versions/0001_foundation.py) creates the private `astrogaze` schema and the spatial index used for radius searches. Keep that schema accessible only to the backend database role when using a hosted database.

## Start locally

Working directory for every command below is `backend/`. Install uv and Docker with Compose. The locked project supports Python 3.11–3.14. The local database listens on 127.0.0.1 port 55439 and keeps its data in the Compose volume. The default import reads the supplied organizer files from the repository root. On another checkout, supply their directory to `--data-dir` and set `ASTROGAZE_DATA_DIR` to that absolute path for tests.

```sh
cp -n .env.example .env
uv sync --locked
docker compose up -d --wait db
uv run alembic upgrade head
uv run python -m app.import_catalog --data-dir ..
uv run uvicorn app.main:app --host 127.0.0.1 --port 8000
```

In `.env`, set `SUPABASE_ISSUER` to the exact project issuer (normally https://YOUR-PROJECT.supabase.co/auth/v1), `SUPABASE_ALGORITHM` to the configured algorithm, and `SUPABASE_AUDIENCE` to the expected audience (normally authenticated). ES256 and RS256 use the issuer's /.well-known/jwks.json endpoint. A legacy HS256 project requires its JWT signing secret in the server's `SUPABASE_JWT_SECRET`. Each client sends its signed-in user's access token as a bearer token. The API verifies signature, issuer, audience, expiration, authenticated role and UUID subject. Use a JSON array of exact website origins for `CORS_ORIGINS`. Restart the server after changing configuration. [Supabase token and signing-key documentation](https://supabase.com/docs/guides/auth/jwts)

With the server running, open [interactive API documentation](http://127.0.0.1:8000/docs) or fetch the [OpenAPI JSON](http://127.0.0.1:8000/api/v1/openapi.json). The operation examples cover an empty draft, an Algiers night crossing midnight, a partial edit, a validation failure and a version conflict.

## Shared API

Paths below are relative to `/api/v1`. API IDs are UUID strings. Catalogue records retain the organizer filename in `source` and its identifier in `sourceId`.

| Method and path | Access | Result |
| --- | --- | --- |
| GET /health | Public | Checks database and PostGIS connectivity |
| GET /targets?q=… | Public | Literal case-insensitive substring search of names and source IDs |
| GET /targets/{targetId} | Public | One catalogue object |
| GET /sites?lat=…&lon=…&radiusKm=… | Observer | Catalogue sites and own pins within the radius, nearest first |
| GET /sites/{siteId} | Observer | Coordinates, access points, baseline darkness provenance and directional horizon sectors |
| GET /equipment/presets | Public | Shared gear configurations, including naked eye |
| POST /plans | Observer | Creates a draft, including from an empty JSON object. Returns HTTP 201 |
| GET /plans/{planId} | Owner | Full saved draft, requested observations and gear history |
| PATCH /plans/{planId} | Owner | Applies a versioned edit and returns the full draft |
| GET /me/plans | Observer | Own draft summaries, newest first. Retrieve a summary's ID to load the draft |

Searches and plan listing return JSON arrays. Use zero-based `offset` and `limit` (default 50, maximum 100). Target search sorts by name then ID. Distance and creation-time ties also resolve by ID. Presets return the full small list. Coordinates use WGS84 decimal degrees. Target RA/Dec and horizon angles are degrees. Catalogue angular size is arcminutes, elevation is metres, route distance is kilometres. Slew time is seconds, wind limit is km/h, observing durations are whole minutes. An unavailable quantity is JSON null. Priority ranges from 1 (lowest) to 5 (highest).

### Drafts and edits

- Give instants explicit UTC offsets and a date on each side of midnight. Responses normalize instants to UTC and retain the IANA `timeZone`. `latestFinishAt` ends observation. `latestReturnAt` includes packing, walking back and travelling home. Supplied windows and durations are validated at save time. Completeness for a comparison belongs to the later comparison operation.
- `origin` records departure coordinates. Choose a catalogue or owned site with `siteSelection: {"mode":"fixed","siteId":"…"}`, request nearby search with `{"mode":"nearby","radiusKm":50}`, or save a private observing position with `{"mode":"privatePin","lat":36.42,"lon":2.87}`. A pin may include a name and separate parking/access points. Creating a pin returns a fixed selection with its new site ID. Changing a selection retains previous pins in the owner's catalogue.
- A plan starts at `inputVersion: 1`. Send the version just read as `expectedVersion` on PATCH. Omitted fields retain their values. Explicit null clears nullable inputs, site selection, or current gear. Supplying a nested origin, site selection, or gear replaces that value. Sending only the expected version checks it without incrementing. Any accepted edit payload advances the version once.
- On create, `targets` is an array. On PATCH, use `targets.add` with catalogue `targetId`, `targets.edit` with the saved **PlanTarget ID**, and `targets.remove` with saved IDs. An edit merges the supplied observation fields and preserves its ID. Changing the catalogue identity requires removing and adding an observation. Use an empty array for an operation with no entries. Null is invalid for the targets collection. Each requested observation can carry technique, required duration, priority, must-see status and event bounds.
- Set `gear` to either `{"presetId":"…"}` or `{"configuration":{"instrumentType":"nakedEye"}}` (other instrument types and settings are in OpenAPI). Selecting gear captures the settings at that time. `currentGearId` points into `gearSnapshots`; previous snapshots survive replacements and clearing.
- Errors use `{"detail":"…"}`. HTTP 401 means the observer token is missing or invalid. HTTP 404 covers unknown or inaccessible references. HTTP 422 identifies invalid inputs, including windows invalid after merging. HTTP 409 means another client saved first. Retrieve the latest plan, reconcile the edit, and submit its current version. HTTP 503 can indicate unavailable signing keys. A failed edit rolls back all its writes.

### Try create → retrieve → edit

With the API running and `ACCESS_TOKEN` exported from a signed-in test account, run this from `backend/`. It needs curl and jq and creates one draft in that account. Set `API_BASE` to use a different server, including its /api/v1 prefix.

```sh
./examples/plan.sh
```

The [complete shell example](examples/plan.sh) discovers Andromeda and the naked-eye preset through the API, creates a 20-minute observation, retrieves the saved plan, and changes that same requested observation to 30 minutes using the returned ID and version.

## Organizer data and decisions

The importer processes all four catalogue sources in one transaction. It serializes concurrent imports, keys records by source and original ID, and updates records in place. The summary counts input rows as inserted, updated, skipped or conflicting for each source. Identical duplicates are skipped. A conflicting group is reported by ID and withheld as a whole. Any previously imported value for that ID survives until a corrected source arrives. A missing row in a later file does not delete referenced records.

| Input | Findings from the supplied files |
| --- | --- |
| Bright stars | 15,000 IDs. 772 missing spectral types. Star IDs supply the display names. |
| Deep sky | 5,035 rows. 4,998 accepted objects, 35 identical duplicate rows, two conflicting rows for NGC-7000 (different coordinates and object types). 3,324 missing names, 149 missing magnitudes, 371 missing angular sizes. A missing common name stays null and its ID supplies the display name. Neither target catalogue specifies an epoch or coordinate frame. |
| Dark-sky sites | 5,000 sites. 2,717 have one reported obstruction and 2,283 have no supplied sectors. Coverage elsewhere is unknown. The importer preserves clockwise start/end order, including a north crossing. None of the supplied arcs crosses north. 1,032 road-access and 1,252 safety values are null, and 3,220 notes are blank. No parking coordinates are supplied. Bortle values retain the organizer source, with no observation time or uncertainty supplied. |
| Weather/lunar | 6,000 organizer samples in 25 regions, each with 240 timestamps. Exact region name **and** latitude/longitude match 25 of 5,000 sites. The other 4,975 need an explicit coverage or provider decision. 166 temperatures and 122 dew points are missing. Wind speed is present. Gusts, seeing, transparency, precipitation, dust, issue time and fetch time are absent. |
| Equipment/quiz | Four presets. The organizer supplies slew duration in seconds. Absent tracking, setup and flip settings stay unknown. Three quiz questions have 4, 4 and 3 answer options. Each option has display text and an integer Bortle score. There is no supplied aggregation rule, version, timestamp or uncertainty. |

Weather timestamps comprise 4,360 ISO strings ending in Z, 864 `YYYY/MM/DD HH:MM:SS`, 545 `YYYY-MM-DD HH:MM`, and 231 ten-digit Unix seconds. Preserve raw values. The two zone-free formats need a documented timezone interpretation before use as instants. Milestone 2 should distinguish these dated organizer samples, issued live forecasts, and private observer field reports. Model baseline darkness separately from lunar conditions and quiz responses.

The API covers both clients wherever the service diagram says MobileAPI. Gear uses the source's slew duration despite an earlier design table describing a rate. Catalogue horizons and multiple access points are site-owned arrays in JSONB. PostGIS indexes the observing position. The observer UUID comes from Supabase, so local development needs no copy of auth.users.

## Verification

Run from `backend/`, with the Compose database running and organizer inputs available.

```sh
uv run ruff format --check .
uv run ruff check .
uv run mypy
uv run pytest -q
```

Tests create and drop a uniquely named empty local database, migrate it, and import the full catalogues. To use another local server, set `TEST_ADMIN_URL` to a SQLAlchemy psycopg URL with permission to create test databases and enable PostGIS. The suite covers persistent state across two API clients, another observer's plan and pin access, partial edits, gear history, import stability, merged-window validation, rollback and concurrent writes. A small synthetic horizon verifies a 350° → 12° arc. Authentication uses signed fixture tokens and a local JWKS server for asymmetric keys. Hosted Supabase sign-in and end-to-end website/Flutter flows require those integrations.

Milestone 2 adds personal equipment profiles, standalone pin darkness lookup, the visual quiz, weather and routing adapters, astronomical positions, twilight, lunar geometry and equipment limits.
