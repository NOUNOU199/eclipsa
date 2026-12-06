# AstroGaze integration guide for Flutter and web

Read this before implementing a screen that signs in, reads backend data, or changes an observer’s plan, trip, or publication. It covers the shared API, including the private notification inbox. Both apps use Supabase Auth for identity and FastAPI for application data. The backend owns access checks, catalogue data, weather and routing providers, ranking, and schedule calculations. The clients own sign-in UI, display, location permissions, offline storage, and confirmation screens. Notifications are delivered through the in-app inbox.

## Connect to shared staging

| Client setting | Value or source |
| --- | --- |
| Supabase project URL | Set `SUPABASE_URL` to `https://dwzilrdnttspgknrsgyk.supabase.co`. Both clients use this hosted Auth project in staging. |
| Supabase publishable key | Set `SUPABASE_PUBLISHABLE_KEY` from the backend team's client handoff file or Supabase Project Settings → API Keys. Keep the database password, JWT signing credentials, and service-role keys on the server. |
| FastAPI base URL | Set `ASTROGAZE_API_BASE_URL` from the handoff file. It includes `/api/v1` with no trailing slash. Both apps must use this same URL to see the same plans. |

The backend team's handoff file contains all three public values. The current API uses a temporary HTTPS hostname on the VPS. [Staging API explorer](https://astrogaze.169-58-65-198.sslip.io/docs)

**Web.** Map the public values to the framework's client environment variables, for example with the `VITE_` prefix in Vite. Staging allows local browser development on `localhost` and `127.0.0.1` on ports `3000`, `5173`, and `5174`. Give the backend team the exact browser origin (scheme, host, and port) for any other development or deployed website. Register the web callback URLs used for email confirmation and recovery with Supabase.

**Flutter.** The app is in [mobile/](mobile/). Copy [its staging config example](mobile/config/staging.example.json) to `mobile/config/staging.local.json`, set the publishable key and run with `--dart-define-from-file=config/staging.local.json` from `mobile/`. The existing-account password flow works on Android and iOS. Register and recover accounts on the web. See [the mobile guide](mobile/README.md) for supported features.

**Local backend option.** A developer running FastAPI on their own computer can use `http://127.0.0.1:8000/api/v1`, or `http://10.0.2.2:8000/api/v1` from an Android Emulator on that computer. Accounts created in local Supabase Auth and records saved in a local PostGIS database are separate from shared staging.

**Check connectivity before sign-in.** From the actual client, call `GET /health` and expect `{"status":"ok"}`. Then sign in through the Supabase SDK and call `GET /me/dashboard` with the current session access token. A new observer can receive empty lists and null trip fields with HTTP 200. The SDK manages a separate session on each device. The same account on both devices has the same observer ID.

The examples assume an initialized Supabase client and an API base URL as defined above. Use JSON content type for JSON request bodies. Keep bearer tokens out of URLs and logs. [Supabase JavaScript sessions](https://supabase.com/docs/reference/javascript/auth-getsession) · [Supabase Flutter session handling](https://supabase.com/docs/reference/dart/upgrade-guide)

**Web · first authenticated read**

```js
const { data: { session }, error } = await supabase.auth.getSession();
if (error || !session) throw new Error("Sign in to open the dashboard");
const res = await fetch(apiBase + "/me/dashboard", {
  headers: { Authorization: "Bearer " + session.access_token }
});
if (!res.ok) throw new Error("Dashboard request failed (" + res.status + ")");
const dashboard = await res.json();
```

**Flutter · same read** (inside an async function, with `supabase_flutter`, `package:http/http.dart` as `http`, and `dart:convert`)

```dart
final session = Supabase.instance.client.auth.currentSession;
if (session == null) throw StateError('Sign in to open the dashboard');
final response = await http.get(
  Uri.parse('$apiBase/me/dashboard'),
  headers: {'Authorization': 'Bearer ${session.accessToken}'},
);
if (response.statusCode != 200) {
  throw StateError('Dashboard request failed (${response.statusCode})');
}
final dashboard = jsonDecode(response.body) as Map<String, dynamic>;
```

Use the served schema for exact field names, enums, nullability, examples and limits. Paths below are relative to `/api/v1`. Six reads are public: health, target search, target detail, equipment presets, baseline darkness, and the darkness quiz. Every other operation requires a signed-in observer. Find Swagger UI at `/docs` on the staging host and the OpenAPI JSON at `/openapi.json` under the API base URL. [Staging deployment](backend/deploy/STAGING.md) · [Local backend setup and data imports](backend/README.md#start-locally)

## Build the planning screens

| Screen | Calls and behavior |
| --- | --- |
| Dashboard and saved plans | `GET /me/dashboard` returns the newest open trip and its plan, up to ten saved plans, latest closed trip, latest closed trip with a session, and followed activity. Read `latestSession.session` for the session ID and timer. Use `GET /me/plans` for the full paginated list and `GET /plans/{planId}` for a draft. |
| Target and site pickers | `GET /targets?q=…`, `GET /targets/{targetId}`, `GET /sites?lat=…&lon=…&radiusKm=…`, `GET /sites/{siteId}`. Keep UUIDs from the API. Names and organizer IDs such as M31 are display/search values. Site results include only shared sites and the viewer’s own pins. |
| Equipment | `GET /equipment/presets`. Create and list personal configurations with `POST /me/equipment` and `GET /me/equipment`. Read or replace one with `GET /me/equipment/{profileId}` and `PUT /me/equipment/{profileId}`. A replacement requires its own `expectedVersion`, name and full configuration. Choosing gear for a plan freezes a snapshot. |
| Darkness lookup and field report | `GET /darkness?lat=…&lon=…` gives baseline coverage and provenance. `GET /darkness/quiz` supplies a version and questions. `POST /darkness/reports` takes that version, coordinates, offset-aware `observedAt`, and an `answers` map from question ID to **zero-based option index**. `GET /me/darkness-reports` returns private reports. Display their range separately from the baseline. |
| Conditions and approach | `POST /sites/{siteId}/evidence` takes `at` and optional target or supported solar-system body, gear, and weather source. `POST /sites/{siteId}/route` takes an origin and a driving destination via `accessPoint` or `accessPointIndex`. Show source, valid time, provisional status, and missing values. Driving uses `distanceMeters` and `durationSeconds`. |
| Draft editor | `POST /plans` accepts even `{}` and returns a draft with `id` and `inputVersion`. Save changes with `PATCH /plans/{planId}`. A successful edit returns the authoritative full draft. Delete an unused draft with `DELETE /plans/{planId}?expectedVersion=…` after named confirmation. This returns 204, 404 for an unavailable plan or 409 for a stale version or protected plan. Refresh draft lists after deletion or conflict. An old create request cannot recreate a deleted client ID. The observing record includes the input version and whether any comparisons or trips protect the plan. |

**Draft payloads.** On creation, send a `targets` array containing catalogue `targetId` values. For subsequent edits use the stable ID in `plan.targets[].id`. For example, substitute the saved UUID and current version in the following PATCH body. Omit fields to retain them. Explicit null clears a nullable field. Keep `targets` as an object of operations on PATCH.

```json
{"expectedVersion":1,"targets":{"edit":[{"id":"<plan-target UUID>","requiredMinutes":20}]}}
```

A selected site can be `fixed`, `nearby`, or a new `privatePin`. A saved private pin comes back as a fixed site ID. Keep departure origin, observing position, and parking/access point distinct. Choose gear by `presetId`, personal `profileId`, or inline `configuration`. Keep timestamps with a date and explicit offset on input, and display returned UTC instants in the plan’s IANA `timeZone`, including after midnight. Treat null measurements and unknown skyline coverage as unknown.

**Comparison and selection**

1. Complete the draft with origin, observing zone, departure, observing or home-by deadline, site selection, gear, and at least one target with `requiredMinutes`, `technique`, `priority`, and `mustSee`. Nearby search also needs a radius and travel budget. Supply setup time where needed and slew seconds for instruments other than naked eye. A home-by plan requires an explicit packing allowance.
2. `POST /plans/{planId}/recommendations` with `expectedVersion` equal to `plan.inputVersion`. Use `weather: "live"` for forecasts or `"organizer"` for the historical demo. For travel, use the `access` map keyed by site UUID with a parking `point` and one-way `walkMinutes`. Comparisons cover up to 20 targets over one observing night of up to 24 hours. Pass optional `nightDate=YYYY-MM-DD` as a query parameter to use a saved candidate window in the plan time zone. Omitting it keeps the primary window.
3. Keep the returned comparison ID. `GET /plans/{planId}/recommendations/{runId}` reloads its frozen inputs, evidence, options and slots. Render each option’s rank, assessed targets, warnings and reasons. A successful `noFit` response is a result to explain. An option with zero `observedMinutes` cannot start a trip.
4. `POST /plans/{planId}/trips` with the current plan version, the comparison’s ID, and the chosen **option’s** ID. The response gives a saved trip with schedule version 1. One plan can have one open trip. Use `GET /plans/{planId}/trips` to retrieve that open trip, or null if none exists, including after a partial start or a concurrent trip selection. The dashboard can also show the newest open trip.

**Best observation plan engine.** An optional separate call, `POST /plans/{planId}/best-plan`, sends the same comparison body and returns the decision engine's typed result. It is disabled by default; a 503 with `detail.code` `ENGINE_INTEGRATION_DISABLED` means the deployment has not opted in. The existing recommendations endpoint is unchanged. Keep returned `modelStatus` and warnings visible: Model 1 darkness is `EXPERIMENTAL` when enabled, Model 2 conditions are `RULE_BASED`, and Model 2 LightGBM is `MODEL_UNAVAILABLE`. The engine `overallScore` is not a probability. Slots carry `planTargetId` for matching saved requests. This call does not persist a comparison or start a trip.

| Value sent by client | Read it from |
| --- | --- |
| `expectedVersion` for draft edits, comparisons and selecting a trip | `plan.inputVersion` |
| `comparisonId` and `optionId` for trip selection | `comparison.id` and `comparison.options[i].id` |
| `planTargetId` for progress events | `plan.targets[i].id` or the accepted slot’s `planTargetId` |
| `expectedScheduleVersion` for revision requests and decisions | `trip.scheduleVersion`. The decision URL separately takes the proposed `revision.version`. |
| `sessionId` for session history or sharing | `trip.session.id`, available once the observer taps Ready |
| ID for a community link | `activity.id` from publication, profile activity or feed |

To exercise the planning journey on imported data, export a test observer’s `ACCESS_TOKEN` and the chosen `API_BASE`. The two scripts create real drafts in that account. [Create, retrieve and edit a draft](backend/examples/plan.sh) · [Compare the Chréa observing night](backend/examples/compare.sh)

## Implement the trip, Flight Deck and history

Send actions to `POST /trips/{tripId}/events`. Each action includes a fresh client-generated UUID, an offset-aware occurrence time, and a supported `kind`. Below is one arrival event. Persist the entire payload before sending it.

```json
{"clientEventId":"152baf65-5a18-470f-998b-51ec0dc05585","kind":"arrive","occurredAt":"2026-12-01T21:02:00+01:00"}
```

| Observer action | How the client should handle it |
| --- | --- |
| Travel and arrival | From saved, send `depart` when leaving. Use `reachParking` to begin walking and `arrive` at the observing spot. An observer already there can go straight to `arrive`. Offer manual arrival when location is denied or unreliable. Request location when tracking begins and stop it at trip end. |
| Ready, pause and resume | Only `ready` after arrival starts the session. Send `pause` and `resume` for breaks. While running, add elapsed time since `session.activeSince` to `recordedActiveSeconds`. |
| Record progress | During observation, use `complete`, `skip`, `startExposure` or `interruptExposure` with a `planTargetId`. Complete or explicitly interrupt a running exposure before pausing, finishing or changing targets. A `note` event takes note text. `reportObstruction` takes a `sector` with `azimuthFromDeg`, `azimuthToDeg` and `minimumClearAltitudeDeg`. |
| Flight Deck and revisions | `GET /trips/{tripId}/live` gives `accepted`, `now`, `next`, pointing, usable minutes, equipment actions, weather age and warnings. Refresh when returning to the foreground. `POST /trips/{tripId}/revisions` takes `expectedScheduleVersion`, `fromAt` and `reason`. Show the proposal beside the accepted schedule. Send `accept` or `decline` in `decision` with `expectedScheduleVersion` to `POST /trips/{tripId}/revisions/{version}/decision` after the observer chooses. New progress may supersede a pending proposal. |
| Finish and history | `finish` or `cancel` closes the trip. A trip that ends before Ready has a null session. Use `GET /me/trips`, `GET /trips/{tripId}/summary`, `GET /me/sessions` and `GET /me/sessions/{sessionId}`. Session list items are trip records containing a session. The private summary includes actual events, original and accepted schedules, and revisions. |

**Offline on web and Flutter.** Cache the accepted schedule, version, and timestamped evidence per signed-in user and trip. Use durable client storage (for example IndexedDB on web or an app-local database on Flutter). Show cached weather and its age. Keep pending actions separate from acknowledged progress. On reconnect or resume, send one queued event at a time in occurrence order, using its original UUID, time and fields. Remove it from the queue only after acknowledgement. An exact retry returns the current trip even after finish. Reusing its ID with changed fields or sending an older action behind another device’s newer action can return 409. Reload the live view or summary and let the observer reconcile the conflict. Clear private caches on sign-out and prevent a previous account’s queue from replaying under another account.

## Integrate profiles and reviewed sharing

| Screen | Calls and behavior |
| --- | --- |
| My profile and discovery | `GET /me/profile`, `PATCH /me/profile`. Profiles start private. Discovery requires a unique handle and display name. `GET /observers?q=…` searches discoverable profiles. `GET /observers/{handle}` includes the viewer’s following state. |
| Following and feed | `PUT /me/following/{handle}` and `DELETE /me/following/{handle}` return 204. Read `GET /feed` or `GET /observers/{handle}/activities`, then `GET /activities/{activityId}` for detail. Feed pages have `items` and `nextCursor`. Pass that cursor unchanged as a URL-encoded query parameter in the same feed until null. Ordinary lists that expose pagination use `limit` and zero-based `offset`. |
| Share preview | After the finish event syncs, `GET /me/sessions/{sessionId}/share-preview` returns a private card, `previewId` and audience. `POST /me/sessions/{sessionId}/share-preview` with optional title, caption, gear choice (`includeGear`) and `broadRegion` to review a customized card. Use the region enum from OpenAPI. |
| Publish and revoke | Display the returned card and audience. On explicit confirmation send `{"previewId":"<reviewed UUID>","confirmed":true}` to `PUT /me/sessions/{sessionId}/publication`. `GET /me/sessions/{sessionId}/publication` returns the published activity or null. `DELETE /me/sessions/{sessionId}/publication` revokes it. |

Render shared views from the API’s public card fields. Keep private notes, exact locations, routes, and skipped targets in the owner’s private summary. Render titles, captions and bios as plain text. Refresh community views on return. Hiding a profile revokes its publications even if the owner later re-enables discovery. If an open card becomes unavailable, remove it from view and return to the feed or profile.

## Integrate the notification inbox

| Operation | Client behavior |
| --- | --- |
| `GET /me/notifications?limit=50&offset=0&unreadOnly=false` | Returns `items` and the total `unreadCount`. Refresh at sign-in, when the inbox opens, and on foreground resume. While the inbox is open, poll at a reasonable interval and restart pagination after an inbox change. |
| `PUT /me/notifications/{notificationId}/read` | Marks one item read and returns it. Safe to repeat. A 404 can mean the item expired or was withdrawn, so refresh the inbox. |
| `POST /me/notifications/read-all` | Marks all currently available items read and returns `markedRead`. Refresh the inbox and badge after either write. |

Each item has `kind`, `tripId`, `availableAt`, and nullable `readAt`, `revisionVersion`, and `sessionId`. Use `departureReminder` to open the trip, `scheduleRevisionReady` to open the Flight Deck and load the current pending revision, and `sessionCompleted` to open the session. Render these labels locally so each app controls wording and locale. Keep cached inbox entries scoped to the signed-in account and clear them on sign-out.

An open trip gets a departure reminder 30 minutes before its scheduled departure, or immediately if it is saved closer to departure. It expires one hour after departure and is withdrawn when the trip starts or closes. Revision notifications disappear when the proposal is accepted, declined, or superseded. Completed sessions notify once, including after an offline event replay. Earlier trips and sessions are not backfilled. Background device delivery through FCM needs a separate integration.

## Handle responses and test on both clients

Read the HTTP status before decoding a success model. Successful creates commonly return 201. A 204 has an empty body. API errors carry a string `detail`.

| Result | Client response |
| --- | --- |
| 401 | Read the current SDK session, refresh if needed, and retry once after renewal. If renewal fails, return to sign-in. |
| 404 | Show that the resource is unavailable to this viewer. Remove revoked community content from local views. |
| 409 | Re-read the affected plan, gear profile, trip, or share preview. Preserve unsaved input and ask for a fresh decision where needed. A changed publish preview requires review again. |
| 422 | Surface the validation detail and let the user correct the relevant field or incomplete comparison inputs. |
| 503, timeout or network loss | Offer retry for reads. After an ambiguous write, check server state before resubmitting. Trip events support exact replay. A timed-out draft creation can already have created the draft. |

Run these acceptance checks in the browser and on a Flutter device or emulator against the same backend:

1. Sign into the same account on both. Create a draft on web, reopen it on Flutter, edit it there, and verify that saving the old web version returns 409.
2. Compare a complete plan, select a feasible option, deny location permission, and reach Ready by manual arrival. Verify that a separate outing ended before Ready updates Latest Trip while Latest Session stays on the earlier observing night.
3. Start an exposure, report an obstruction, and review a revision. Verify the running exposure and accepted schedule persist through review. Reconnect after an offline completion and replay the identical event twice. The private summary should show one completion.
4. Use a second account to discover and follow the first. Confirm it can open a published card and receives 404 for the private session. Revoke the card, then verify its feed, profile listing and direct link all reflect the change.

The backend integration tests exercise these contracts with API clients. Browser permissions, redirects, device networking, background/resume behavior and offline persistence still need testing in the actual apps. [Trip tests](backend/tests/test_trips.py) · [Community tests](backend/tests/test_community.py)

## Open a model recommendation in the web app

The original Vite frontend lives in `web/`. Set the three hosted public connection settings in `web/.env.account.local` using `web/.env.example` as a template. The API base includes `/api/v1`. Register the web origin in FastAPI CORS and allow the corresponding `/auth/callback` URL in Supabase. Run `npm ci` and `npm run dev` from `web/` to start the hosted account preview on port 5174. Use `npm run dev:local` with `web/.env.local` for local backend work.

Enable the backend recommendation engine with `ASTROGAZE_ENGINE_INTEGRATION_ENABLED=true`. Point `ASTROGAZE_ENGINE_ROOT` and `ASTROGAZE_ENGINE_PYTHON` at the installed engine checkout and its Python interpreter. Experimental sky darkness also requires `ASTROGAZE_MODEL1_ALLOW_EXPERIMENTAL=true` and the CatBoost runtime and artifact. The response reports availability for the actual site and inputs. Conditions currently use hourly rules. The trained LightGBM artifact is unavailable.

| Operation | Contract |
| --- | --- |
| Save a plan | The web planner saves with a UUID `clientId`, then patches with `expectedVersion`. It can attach up to seven distinct local `candidateNights`. A nearby search can supply up to eight `areas` with latitude `lat`, longitude `lon`, and `radiusKm`. Travel still starts at `origin`. With preferred areas and a home-by deadline, the one-way travel cap is optional. An origin-centered search still needs that cap. A gear snapshot can retain `instrumentTypes` alongside the primary `instrumentType` and camera `exposureSeconds`. |
| Compare one night | Use `POST /plans/{id}/best-plan?save=true&nightDate=YYYY-MM-DD` with the current version and weather source. The result contains the selected site, alternatives, model status, a persistent `comparisonId` and a site-to-option map in `optionIds`. |
| Reopen a comparison | `GET /plans/{id}/best-plan?nightDate=YYYY-MM-DD` finds a current-version result or returns null. Pass `comparisonId` to retrieve an exact historical run. `GET /plans/{id}/recommendations/{comparisonId}` returns its frozen evidence and schedules. |
| Start or save | Post the chosen option ID, comparison ID and expected version to `/plans/{id}/trips`. Start now also sends the departure event. Arrival and Ready to observe are separate events. |
| Read the dashboard | `GET /me/dashboard` and `GET /me/observing-record` supply the owner's dashboard cards, history and following count. Opening a dashboard or historical trip reads stored records. |

### Local acceptance checks

Run the backend suite with `uv run pytest -q` in `backend/`. The tests create a disposable PostGIS database. Run the engine suite with its validation extras installed. In `web/`, run `npm test` and `npm run build`.

For a populated dashboard, run `backend/examples/seed_model_demo.py` against a local API with an authenticated test observer. Its docstring lists the three environment variables. It creates a saved trip, a completed session and a draft using the Chréa organizer night. With the app running, export `DEMO_EMAIL` and `DEMO_PASSWORD` for a dedicated seeded test observer and run `node scripts/integration-qa.mjs` from `web/`. The browser check creates a trip and draft on that account. It verifies selection, arrival, observing, pause and resume, completion, private sharing preview, inbox and draft reload.
