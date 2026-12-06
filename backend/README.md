# AstroGaze backend

Website and Flutter clients can save, reopen and edit an observation draft through one FastAPI application. PostgreSQL holds the shared catalogue and each observer's plans. The initial [Alembic revision](migrations/versions/0001_foundation.py) creates the private `astrogaze` schema and the spatial index used for radius searches. Keep that schema accessible only to the backend database role when using a hosted database.

## Shared staging

The staging deployment runs FastAPI and a private PostgreSQL/PostGIS database on the TwentyAcademy VPS. Caddy serves HTTPS. Both clients can use the staging API from a developer laptop, emulator, or physical device. The existing hosted AstroGaze Supabase project handles sign-in. See the [staging runbook](deploy/STAGING.md) for the deployment and the [client integration guide](../CLIENT_INTEGRATION.md) for the three public client settings.

## Start locally

Working directory for every command below is `backend/`. Install uv and Docker with Compose. The locked project supports Python 3.11–3.14. The local database listens on 127.0.0.1 port 55439 and keeps its data in the Compose volume. The default import reads the supplied organizer files from `../data/organizer/`. On another checkout, supply their directory to `--data-dir` and set `ASTROGAZE_DATA_DIR` to that absolute path for tests.

```sh
cp -n .env.example .env
uv sync --locked
docker compose up -d --wait db
uv run alembic upgrade head
uv run python -m app.import_catalog --data-dir ../data/organizer
uv run python -m app.environment.import_data --data-dir ../data/organizer
uv run uvicorn app.main:app --host 127.0.0.1 --port 8000 --no-access-log
```

In `.env`, set `SUPABASE_ISSUER` to the exact project issuer (normally https://YOUR-PROJECT.supabase.co/auth/v1), `SUPABASE_ALGORITHM` to the configured algorithm, and `SUPABASE_AUDIENCE` to the expected audience (normally authenticated). ES256 and RS256 use the issuer's /.well-known/jwks.json endpoint. A legacy HS256 project requires its JWT signing secret in the server's `SUPABASE_JWT_SECRET`. Each client sends its signed-in user's access token as a bearer token. The API verifies signature, issuer, audience, expiration, authenticated role and UUID subject. Use a JSON array of exact website origins for `CORS_ORIGINS`. Restart the server after changing configuration. [Supabase token and signing-key documentation](https://supabase.com/docs/guides/auth/jwts)

With the server running, open [interactive API documentation](http://127.0.0.1:8000/docs) or fetch the [OpenAPI JSON](http://127.0.0.1:8000/api/v1/openapi.json). The operation examples cover an empty draft, an Algiers night crossing midnight, a partial edit, a validation failure and a version conflict.

## Shared Supabase Auth

The team's hosted project is [AstroGaze in Paris](https://supabase.com/dashboard/project/dwzilrdnttspgknrsgyk). Both clients initialize their Supabase SDK with project URL `https://dwzilrdnttspgknrsgyk.supabase.co` and its **publishable** key from Project Settings → API Keys. In the configured development checkout these are `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` in the ignored `.env`. Only the client URL and publishable key belong in client settings. The API validates the session access token against the project's ES256 JWKS. Password sign-in issues a separate session per device for the same user UUID.

This hosts identity for both clients. Plan and catalogue data live in the PostgreSQL instance selected by FastAPI's `DATABASE_URL`. Point both clients at the same running FastAPI server to share those records. For email sign-up or recovery in a deployed client, register its actual site URL and allowed redirects in the project's Auth URL Configuration.

### Local Auth for development

Run these commands from `backend/` with Docker and Node installed. Use a trusted development network, as Docker Desktop can publish local Supabase ports on all interfaces. Supabase runs its Auth service, gateway and identity database alongside the separate application database.

```sh
npx --yes supabase@3.5.0 start -x realtime,storage-api,imgproxy,mailpit,postgrest,postgres-meta,studio,edge-runtime,logflare,vector,supavisor
SUPABASE_ISSUER=http://127.0.0.1:55441/auth/v1 SUPABASE_ALGORITHM=ES256 uv run uvicorn app.main:app --no-access-log
```

For local clients use `http://127.0.0.1:55441` and the local publishable key from `npx --yes supabase@3.5.0 status`. Local sign-up auto-confirms development emails. To return to hosted Auth, restart FastAPI with the ordinary launch command above. Stop the local Auth services with `npx --yes supabase@3.5.0 stop` from the same directory.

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

Weather timestamps comprise 4,360 ISO strings ending in Z, 864 `YYYY/MM/DD HH:MM:SS`, 545 `YYYY-MM-DD HH:MM`, and 231 ten-digit Unix seconds. The environmental importer retains the raw times. Its UTC interpretation and overlap policy are documented below.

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

## Milestone 2 · Environmental evidence and equipment

Existing local installations can upgrade from Milestone 1 with the following commands from `backend/`. The environment importer refreshes the weather samples in a single transaction and activates a content-versioned quiz. Previous quiz versions remain available for reviewing reports or submitting answers from a cached questionnaire.

```sh
uv sync --locked
docker compose up -d --wait db
uv run alembic upgrade head
uv run python -m app.environment.import_data --data-dir ../data/organizer
uv run pytest -q
```

All paths below use the same /api/v1 prefix. The standalone darkness lookup and quiz definition are public. Profile, report and site-evidence operations require an observer token. Private site IDs follow the same ownership rules as plan drafts.

| Method and path | Client contract |
| --- | --- |
| POST /me/equipment | Supply a name and a presetId or a complete configuration. With both present, configuration is the selected setup and presetId records its origin. |
| GET /me/equipment, GET /me/equipment/{profileId} | List personal profiles with limit/offset, or load a profile by ID. |
| PUT /me/equipment/{profileId} | Replace the name and configuration, supplying expectedVersion. A stale edit returns 409. Use gear.profileId on plan creation or PATCH to freeze the current configuration. Editing the profile preserves previously captured snapshots. |
| GET /darkness?lat=…&lon=… | Looks up baseline darkness independently of any plan or quiz. An exact, unique organizer site supplies its attributed estimated Bortle class. Otherwise a configured map can supply a dated measurement for the pixel. Missing coverage is explicit. |
| GET /darkness/quiz | Returns the version, three organizer questions and their ordered choices. |
| POST /darkness/reports, GET /me/darkness-reports | Submit lat, lon, observedAt, version and answers keyed by question ID with zero-based option indexes. Retrieve your own reports with limit/offset. The low and high values describe the span of the selected organizer scores. This heuristic has no calibrated uncertainty. A report leaves the shared baseline intact. |
| POST /sites/{siteId}/evidence | Supply at (offset required), optional catalogue targetId or solar-system body, optional gear configuration, and weather (live by default, or organizer). Returns baseline, sky geometry, weather evidence, equipment limits and provisional status. |
| POST /sites/{siteId}/route | Supply origin and either a site accessPointIndex or an explicit accessPoint with lat/lon. Returns driving distance in metres and time in seconds. Unknown parking, provider outage or missing road coverage yield unavailable. Matching origin and access coordinates give zero travel. Walking, packing and return travel belong to the later scheduler. |

### Reproduce the Chréa example

From `backend/`, with the API running, curl and jq installed, and an observer's `ACCESS_TOKEN` in the environment, this request retrieves the organizer evidence for December 1, 2026 at 21:15 in Algiers.

```sh
api=http://127.0.0.1:8000/api/v1
site=$(curl -fsS -H "Authorization: Bearer $ACCESS_TOKEN" "$api/sites?lat=36.4251&lon=2.8782&radiusKm=0.1" | jq -er '.[0].id')
target=$(curl -fsS "$api/targets?q=Andromeda%20Galaxy" | jq -er '.[0].id')
curl -fsS -H "Authorization: Bearer $ACCESS_TOKEN" -H 'Content-Type: application/json' \
  "$api/sites/$site/evidence" -d "$(jq -n --arg id "$target" '{at:"2026-12-01T21:15:00+01:00",targetId:$id,weather:"organizer",gear:{instrumentType:"telescope",windThresholdKmh:28}}')" \
  | jq '{baseline,sky,conditions,equipment,provisional}'
```

The 20:00 UTC bucket gives 34.9 km/h sustained wind and a 2 °C temperature–dew point spread. This exceeds the selected equipment limit and triggers the condensation watch. The watch threshold is a rule of thumb. A missing gust measurement stays unknown. Slew duration, setup allowance, tracking and applicable meridian-flip settings come from the observer's gear. Skyline checks use compass azimuth, preserve north-crossing sectors and distinguish a reported obstruction from unknown coverage. These are instantaneous checks. Milestone 3 must check complete intervals and reserve time for transitions.

### Evidence sources and assumptions

- **Organizer weather.** A catalogue site matches by exact name and coordinates. A private pin can match by exact coordinates. Search uses the containing UTC hour. The 1,409 zone-free values align with the ISO UTC sequence and are interpreted as UTC. All 231 Unix timestamps encode an hour earlier than their row positions suggest. Raw strings and absolute instants are preserved. Overlapping matches return ambiguous and missing hours return unavailable. Organizer evidence always carries provisional status.
- **Live weather.** The default live weather request sends site coordinates to Open-Meteo and requests hourly UTC data. Forecast responses preserve the matched valid time and fetch time. Unavailable issue time, seeing, transparency and dust stay null. An outage or out-of-window date still returns astronomy and provisional status. No automatic substitution mixes organizer values into live forecasts. [Open-Meteo](https://open-meteo.com/en/docs)
- **Astronomy.** PyEphem computes topocentric geometric altitude and azimuth, solar twilight band, next astronomical dawn/dusk, lunar illumination, and target–Moon separation offline. The solar centre crossing −18° defines astronomical dawn/dusk. Polar crossings unavailable on that cycle return null. A catalogue target uses an explicit J2000 assumption because the organizer files omit epoch/frame. Unknown elevation uses zero metres and the response labels the assumption. Supported bodies include the Moon and Mercury through Neptune, excluding Earth. [PyEphem reference](https://rhodesmill.org/pyephem/quick.html)
- **Baseline atlas.** For arbitrary covered pins, configure DARKNESS_MAP in .env with a local single-band georeferenced raster, dataset attribution and reference date. Band 1 must represent calibrated zenith brightness in mag/arcsec² after scale/offset. The lookup transforms WGS84 coordinates into the raster CRS and respects bounds and nodata. A native brightness result has a null Bortle class. No calibrated map was supplied with the organizer inputs. Raster coverage was tested with a fixture.
- **Driving.** Set ROUTING_BASE_URL to an OSRM service with an appropriate driving dataset to enable network routing. The adapter sends origin and access coordinates, accepts road snaps within 100 m at each end, and uses a five-second network timeout. It does not infer parking from observing coordinates. The development example uses the public OSRM demo. Configure a dedicated routing host for production. [OSRM route service](https://project-osrm.org/docs/v5.24.0/api/)

## Milestone 3 · Compare sites and schedule observations

From `backend/`, apply `uv run alembic upgrade head` and restart FastAPI. To try the historical Chréa night, import both sets of organizer data using the commands above, export an observer's `ACCESS_TOKEN`, and run `./examples/compare.sh`. Set `API_BASE=http://127.0.0.1:55443/api/v1` if using the workspace server. The example creates a plan and retrieves its saved schedule. The high-wind hour ends at 22:00 in Algiers, when the 15-minute Andromeda observation can start.

| Method and path under /api/v1 | Contract |
| --- | --- |
| POST /plans/{planId}/recommendations | Owner only. Send the current expectedVersion. Optional weather is live (default) or organizer. Returns 201 with an immutable comparison, including a noFit result when applicable. |
| GET /plans/{planId}/recommendations/{runId} | Owner only. Returns the original result, including after subsequent plan, gear, site or catalogue edits. |

Drafts remain freely editable. Comparing requires an origin, observing zone, departure, deadline, site selection, gear snapshot, and at least one target with duration, priority, technique and must-see flag. Provide setupMinutes in the request or frozen gear; non-naked-eye gear needs a slew duration. A home-by deadline also requires packMinutes (zero is explicit). A stale plan version returns 409, including an edit during provider calls. Incomplete inputs return 422. A comparison covers at most one 24-hour night and 20 fixed catalogue observations.

A fixed selection compares one site. Nearby searches require radiusKm and maxTravelMinutes. The shortlist is the nearest three visible sites within the radius by default; candidateLimit selects one through six. For a site requiring travel, supply a confirmed parking point and one-way walk duration under its site UUID, for example `"access":{"<site UUID>":{"point":{"lat":36.42,"lon":2.87},"walkMinutes":8}}`. Omit this for an origin exactly at the observing point. Otherwise, without an override, the first known access point is used and a separate walk of unknown length prevents a travel-ready schedule. Outbound drive plus walking must fit the travel budget. Return driving is calculated independently. Home-by reserves packing, the return walk and the return drive.

Each option contains setup, slew, mount and observation slots in UTC, along with usable intervals and an assessment for every requested observation. Recorded weather, routing, darkness and skyline evidence travel with the saved option. Algorithm and ephemeris versions, catalogue and per-site evidence hashes, plan version, and gear snapshot ID identify the inputs. A noFit result distinguishes an empty shortlist from access problems, wind or cloud limits, a blocked skyline, an event window too short, and competition for time. Warnings record incomplete weather, access and skyline evidence.

**Planning policy.** The first scheduler greedily places must-see targets, then higher priorities, then earlier-closing event windows. It searches gaps between existing slots and preserves the whole requested duration. One-minute geometric intervals use a conservative angular margin around the midpoint to account for motion through a narrow horizon sector. Starts and ends are constrained by the target event window, twilight and the site's usable time. Hourly wind/gusts above the equipment limit, positive precipitation, or cloud cover of at least 85% exclude that hour. Missing forecasts permit a provisional astronomy-only result. Twilight uses −18° solar altitude for deep-sky and imaging targets and −12° for visual stars. Bright Moon proximity is a heuristic for deep-sky objects (Moon above the horizon, approximately half illuminated or brighter, separation below 20°). Fixed targets assume J2000 coordinates.

A flip-enabled mount excludes meridian crossing and recovery, and reserves a conservative flip allowance at each new pointing. Unknown flip duration prevents placement where flips are required. Naked-eye setups and explicitly untracked gear do not produce imaging slots in this version. The policy can omit short opportunities or targets a different ordering might fit. Ranking uses must-see count, total priority, observed minutes, uncertainty warnings, known baseline Bortle estimate, then travel duration. Unverified skyline and access conditions are visible to the observer. Comparisons are previews; selecting and executing one is Milestone 4.

## Milestone 4 · Trip execution, Flight Deck and private history

Both clients can select a comparison option, track the outing and record actual observations with the same observer access token. Apply `uv run alembic upgrade head` from `backend/` and restart FastAPI. The interactive contract is at `/docs`.

| Route under /api/v1 | Client action |
| --- | --- |
| POST /plans/{planId}/trips | Send comparisonId, optionId and expectedVersion from the plan. A feasible option from that plan's current input version creates a saved trip with scheduleVersion 1. Each plan can have one open trip. |
| POST /trips/{tripId}/events | Send clientEventId, kind and occurredAt with a UTC offset. The response carries the resulting phase, session, target outcomes and event count. |
| GET /trips/{tripId}/live | Read the accepted schedule, Now and Next slots, pointing in degrees, usable minutes, current weather, equipment actions, warnings and pending revision. Optional at sets the evaluation instant for a replay using the trip's current progress. |
| POST /trips/{tripId}/revisions | Send expectedScheduleVersion, fromAt and reason. Returns a numbered proposal for the remaining observations at this site. |
| POST /trips/{tripId}/revisions/{version}/decision | Send expectedScheduleVersion and decision (`accept` or `decline`). Acceptance activates that proposal. A newer proposal, later event or competing acceptance makes an older pending proposal stale. |
| GET /trips/{tripId}/summary | Read the original and accepted schedules, frozen catalogue and gear, chronological events with notes, completed and skipped targets, and revision decisions. |
| GET /me/trips, GET /me/sessions, GET /me/sessions/{sessionId} | Browse private trips, trips with an observing session, or the detailed record for one session. The lists accept limit and offset. |

**Recording the outing.** Use `depart` to start travel, `reachParking` for the final walk and `arrive` at the observing spot. An observer already there can send `arrive` directly. Only `ready` starts the observing session. Use `pause` and `resume` for breaks. While active, add elapsed time since `activeSince` to `recordedActiveSeconds` for the running timer. Finishing or cancelling before readiness creates a trip-history entry with a null session. A finished session can contain zero completed targets.

**Field actions.** Use the plan's stable planTargetId with `complete`, `skip`, `startExposure` or `interruptExposure`. An exposure stays active until explicitly interrupted or completed. Record `reportObstruction` with a sector containing azimuthFromDeg, azimuthToDeg and minimumClearAltitudeDeg. It applies to this trip for the rest of the session. The Flight Deck uses the reported skyline immediately. Request a revision to see the new feasible schedule. Send a `note` event for a private annotation, or attach note to another event. Use `finish` or `cancel` to close the outing.

**Offline sync.** Create one UUID per action on the device. Replay queued events in chronological order with their original IDs and timestamps. An exact retry returns the current trip state, including after finish. A reused ID with changed fields or an event older than the latest recorded action returns 409. Cache the accepted schedule and pending event queue on the device. The private summary is available from either client once events sync.

**Field evidence.** Live-weather trips refresh the site's forecast. Organizer-data trips use the frozen hourly records. Weather age is measured from the issue time, fetch time or organizer valid hour as indicated by weatherAgeBasis. Missing weather remains unknown. Usable minutes count full continuous minutes for the displayed target within its timing and equipment limits. The Flight Deck warns when an accepted observation has become unusable. Completed and skipped observations stay in the trip record when the remaining schedule changes.

For example, after selecting a trip, set `TRIP_ID`, `API_BASE` (including `/api/v1`) and `ACCESS_TOKEN`. Run these commands once to record manual arrival. Keep the exact body for retries.

```sh
arrival=$(jq -n --arg id "$(uuidgen)" --arg at "$(date -u +%FT%TZ)" \
  '{clientEventId:$id,kind:"arrive",occurredAt:$at}')
curl -fsS -H "Authorization: Bearer $ACCESS_TOKEN" -H 'Content-Type: application/json' \
  "$API_BASE/trips/$TRIP_ID/events" -d "$arrival" | jq '{id,phase,session}'
curl -fsS -H "Authorization: Bearer $ACCESS_TOKEN" \
  "$API_BASE/trips/$TRIP_ID/summary" | jq '{phase:.trip.phase,events}'
```

## Milestone 5 · Dashboard, observer profiles and community

Both clients use the same Supabase access token and the routes below under `/api/v1`. Apply `uv run alembic upgrade head` from `backend/` and restart FastAPI. To run the community integration tests, use `uv run pytest -q tests/test_community.py`.

| Route | What the client receives or changes |
| --- | --- |
| GET /me/dashboard | The most recently created open trip and its plan, up to ten saved plans, the latest closed trip, the latest closed trip that includes an observing session, and the first ten followed activities. |
| GET or PATCH /me/profile | Read or update handle, displayName, avatarUrl, bio and discoverable. Profiles start private. Enabling discovery requires a unique handle and a display name. |
| GET /observers?q= and GET /observers/{handle} | Search discoverable observers by handle or name. The profile detail includes whether the viewer follows that observer. Search supports limit and offset. |
| PUT or DELETE /me/following/{handle} | Follow or unfollow. Repeating either action returns 204. |
| GET or POST /me/sessions/{sessionId}/share-preview | Get the current private preview, or submit title, caption, includeGear and broadRegion to review a customized card. The response includes its audience, card and previewId. |
| GET, PUT or DELETE /me/sessions/{sessionId}/publication | Get the currently published activity (null for a private session), confirm the current preview, or revoke the activity and its preview. |
| GET /feed and GET /observers/{handle}/activities | Read followed activities or one observer’s activities, newest publication first. Send the returned nextCursor as the next request’s cursor, with the same scope. A null cursor ends the page sequence. |
| GET /activities/{activityId} | Open a shared card as a signed-in observer. An unavailable activity returns 404. |

Dashboard trip and session records use the existing trip response. Read the nested `latestSession.session` for the observing timer and session ID. Ending an outing before readiness updates the latest trip independently. With no open trip, activePlan and activeTrip are null. The full plan list remains available at `GET /me/plans`.

**Sharing flow.** Wait for the finish event to sync. A preview includes the observing date in the site's time zone, recorded active seconds, distinct completed catalogue targets, and a title. The observer can review a caption, the type of instrument and an optional region from the supported list in OpenAPI. The server never fills a card from private notes, site names, exact coordinates or routes. Clients should render user-authored profile fields, titles and captions as plain text.

Show the preview and its signed-in community audience before confirming. The client sends only `previewId` and `confirmed: true` on publish. A different preview from either client supersedes the old preview. Updating the preview leaves the published card as reviewed until the observer confirms the new version. Repeating a successful confirmation preserves the activity ID and publication time. Turning discovery off revokes the observer's publications and previews together. Re-enabling discovery requires a fresh review and confirmation to share a revoked card. Unfollowing changes only the viewer's feed.

For a finished session, export `API_BASE` (including `/api/v1`), `SESSION_ID` and `ACCESS_TOKEN` for its owner. This example prepares a private preview. After the observer has reviewed it, the publish action in either client is a PUT to the publication route with the returned previewId.

```sh
curl -fsS "$API_BASE/me/sessions/$SESSION_ID/share-preview" \
  -H "Authorization: Bearer $ACCESS_TOKEN" -H 'Content-Type: application/json' \
  -d '{"title":"Winter sky","caption":"Andromeda after dusk","includeGear":true,"broadRegion":"Blida"}' \
  | jq '{previewId,audience,card}'
```


## Notification inbox

The authenticated inbox lives under `/api/v1/me/notifications`. Apply Alembic revision `0006_notifications` before deploying the API. Trip writes record reminders, pending schedule revisions and session completions in the same transaction as the trip change. The database makes reminders visible when they are due; the inbox needs no separate worker. Existing trips and sessions remain visible in history. New notifications come from subsequent trip actions. See the [client integration guide](../CLIENT_INTEGRATION.md#integrate-the-notification-inbox) for the three inbox endpoints and the client refresh behavior.

## Best observation plan engine

`POST /api/v1/plans/{planId}/best-plan` runs the decision engine through a bounded JSON subprocess and returns a typed result without changing the existing recommendations route. It is disabled by default. Set `ASTROGAZE_ENGINE_INTEGRATION_ENABLED=true` and optionally `ASTROGAZE_ENGINE_ROOT` or `ASTROGAZE_ENGINE_PYTHON`. See the [engine integration guide](docs/ENGINE_INTEGRATION.md) for the protocol, mappings, model status and test coverage. From `backend/`, run `uv run pytest -q tests/test_contract_mapping.py tests/test_engine_client.py tests/test_engine_integration.py`.
