# AstroGaze — Backend vs. Mobile Comparison Report

**Repository:** `NOUNOU199/eclipsa`
**Branches compared:** `origin/backend-features` (f809885) vs. `feature/astrogaze-mobile-v1` (821639f)
**Date:** 2026-12-05
**Status:** Internal technical assessment

---

## 1. Executive Summary

The project currently has two substantial but **fully disconnected** codebases:

- **`backend-features`** — a production-oriented FastAPI backend with Supabase Auth, PostgreSQL/PostGIS, a seeded catalogue of 20,000+ real astronomical targets and 5,000 observing sites, server-side planning/scheduling engines, trip execution, community features, a notification inbox, and a deployed staging environment. It also ships a detailed client integration contract (`CLIENT_INTEGRATION.md`).

- **`feature/astrogaze-mobile-v1`** — a polished Flutter application with 10+ screens covering the full observer journey (landing, home, explore/map, missions, flight deck, weather, equipment, community, profile, AI copilot). However, it **runs entirely on demo data** stored locally. There is no real authentication, no network data, and the existing `ApiClient` is dead scaffolding that nothing references.

**Conclusion:** The backend is real and operational; the mobile app is a high-fidelity prototype. The critical work ahead is **integration**, not new feature invention. The integration must cover: real authentication, replacing demo service bindings with API-backed repositories, aligning data models between Dart and the backend schemas, and building missing screens (notably the notification inbox).

A third branch, **`integration-backend-models`** (badaf65), appears to be the in-progress merge of backend and ML model work (316 files, ~275k insertions), and should be reviewed before starting a parallel integration effort.

---

## 2. Branch Overview

| Branch | Tip commit | Role |
| --- | --- | --- |
| `backend-features` | `f809885` Add private trip notification inbox | Complete backend services + staging + client contract |
| `feature/astrogaze-mobile-v1` | `821639f` nounou za3im | Flutter mobile app on demo data |
| `integration-backend-models` | `badaf65` Complete AstroGaze backend models and engines integration | Backend + ML models integration work |
| `ml-models` | `60466ed` 2nd version | ML/dew-risk model experiments |
| `main` | `fee3388` Initial commit | Baseline |
| `repo` | `e551cb4` daga | Scratch/unknown |

### Commit activity

**Backend branch adds (10 commits over main):**

1. `a331b29` Implement AstroGaze shared planning API and PostGIS foundation
2. `2b34c13` Add observer equipment profiles and site evidence for Milestone 2
3. `7be71e3` Configure AstroGaze Supabase Auth and live development providers
4. `f36393d` Compare observing sites using frozen plans and full-duration schedules
5. `08a4a96` Record private trips, observing sessions and reviewed schedule revisions
6. `ed31e8d` Add observer dashboards, discoverable profiles and reviewed session sharing
7. `292733f` Document the shared Flutter and web integration contract
8. `01642c3` Include organizer datasets and collect design references
9. `fb8a8d3` Document shared staging for web and Flutter and add VPS deployment
10. `f809885` Add private trip notification inbox

**Mobile branch adds (6 commits over main):**

1. `2dc8233` Build AstroGaze mobile observation workflows
2. `03119f4` Document setup and verify core observation flows
3. `99af6e8` Upgrade AstroGaze dashboard, planning and scientific outlooks
4. `f254ec3` Handle return deadlines safely in the mission planner
5. `3b27ce7` daqa rajel
6. `821639f` nounou za3im

---

## 3. Backend (`backend-features`) — What Exists

### 3.1 Architecture

- **Framework:** FastAPI (Python 3.11–3.14), SQLAlchemy, Alembic migrations
- **Database:** PostgreSQL + PostGIS (6 migrations: foundation, evidence, comparisons, trips, community, notifications)
- **Auth:** Supabase Auth (JWT verification via JWKS, ES256/RS256; legacy HS256 supported)
- **Deployment:** Docker Compose + Caddy HTTPS on a VPS; staging at `https://astrogaze.169-58-65-198.sslip.io`
- **Docs:** OpenAPI at `/api/v1/openapi.json`, Swagger UI at `/docs`
- **Tests:** pytest suite covering foundation, environment, scheduling, trips, community, notifications, signing keys (~1,500 lines)

### 3.2 Functional domains

| Domain | Capabilities |
| --- | --- |
| **Catalogue** | Target search (`/targets?q=`), target detail; seeded with 15,000 bright stars and 5,000 deep-sky objects |
| **Sites** | Radius search (`/sites?lat&lon&radiusKm`), site detail with access points, baseline darkness provenance, horizon sectors; 5,000 seeded dark-sky sites |
| **Equipment** | Public presets, personal gear profiles (create/read/replace with optimistic versioning), gear snapshots frozen into plans |
| **Darkness** | Baseline lookup, versioned quiz, private field reports |
| **Conditions** | Site evidence endpoint (weather/apparent sky), driving route/approach endpoint |
| **Plans** | Draft CRUD with versioned `PATCH` semantics (omitted keeps, null clears, 409 on stale version), target add/edit/remove operations |
| **Scheduling** | `POST /plans/{id}/recommendations` — server-side comparison of up to 20 targets over one night; ranked options, warnings, `noFit` results; frozen comparison runs |
| **Trips** | Event-sourced execution (`depart`, `reachParking`, `arrive`, `ready`, `pause`, `resume`, `complete`, `skip`, exposure events, notes, obstruction reports); idempotent replay by client event UUID |
| **Flight Deck** | `GET /trips/{id}/live` — accepted/now/next targets, pointing, usable minutes, warnings; schedule revisions with accept/decline decisions |
| **Sessions & sharing** | Session history, private summary, share preview, publish/revoke publication |
| **Community** | Profiles (private by default), discovery by handle, following, feed with cursor pagination, activity detail |
| **Notifications** | Private inbox with unread count, mark-read, read-all; departure reminders, revision-ready and session-completed notifications |
| **Dashboard** | `GET /me/dashboard` — latest open trip + plan, saved plans, latest closed trip/session, followed activity |

### 3.3 API surface (summary)

Public: `GET /health`, `/targets`, `/targets/{id}`, `/equipment/presets`, `/darkness`, `/darkness/quiz`.

Observer (bearer token): `/me/dashboard`, `/me/plans`, `/plans/{id}`, `POST /plans`, `PATCH /plans/{id}`, `/plans/{id}/recommendations` (+ `/{runId}`), `/plans/{id}/trips`, `/trips/{id}/events`, `/trips/{id}/live`, `/trips/{id}/revisions` (+ decision), `/trips/{id}/summary`, `/me/trips`, `/me/sessions` (+ `/{sessionId}`), share previews/publications, `/me/profile`, `/observers`, following, `/feed`, `/activities/{id}`, `/me/equipment`, `/sites/{id}/evidence`, `/sites/{id}/route`, `/darkness/reports`, `/me/notifications`.

---

## 4. Mobile App (`feature/astrogaze-mobile-v1`) — What Exists

### 4.1 Architecture

- **Framework:** Flutter 3.x, Dart SDK ^3.11, Riverpod, go_router, Dio
- **Persistence:** `shared_preferences` only (`PreferencesWorkspaceStorage`)
- **Auth:** none — local observer entry (`createLocalObserver`)
- **Data sources:** `DemoServices` (scenario-driven fake data), `demo_catalog.dart`, `demo_forecast.dart`
- **Networking:** `lib/core/api_client.dart` defines a Dio client and `apiClientProvider`, **but nothing consumes it**
- **Supabase:** not a dependency anywhere in `pubspec.yaml`

### 4.2 Screen inventory

| Screen area | Files | Current data source |
| --- | --- | --- |
| Landing / observer entry | `landing/landing_page.dart`, `observer_entry.dart` | Local only |
| Home dashboard | `home/home_page.dart`, `home_insights.dart` | Demo |
| Explore / catalogue / map | `explore/*` (5 files) | Demo catalogue + flutter_map |
| Missions / planning | `missions/*` (5 files) | Demo + local workspace |
| Flight Deck | `flight_deck/*` (2 files) | Demo |
| Weather forecast | `weather/forecast_page.dart` | Demo forecast |
| Equipment | `equipment/*` (2 files) | Demo catalog |
| Community | `community/community_page.dart` | Static demo feed |
| Profile / settings | `profile/*` (2 files) | Local |
| AI Copilot | `ai_copilot/copilot.dart` | Demo |

### 4.3 What is missing relative to the backend contract

- Real sign-in / session management (Supabase)
- Real target/site/equipment data from the API
- Server-side plan creation, versioned editing, and recommendations
- Trip execution events, live Flight Deck, and revision flows
- Real community (profiles, following, feed, publishing)
- Notification inbox and badge
- Darkness quiz/report features
- Offline action queue for trip events (backend contract requires durable, replay-safe queues)

---

## 5. Comparison Matrix

| Capability | Backend | Mobile app | Integration status |
| --- | --- | --- | --- |
| Authentication | Supabase Auth (JWT) | Local fake observer | ❌ Not wired |
| Target catalogue | 20k seeded, search/detail | Demo list | ❌ Not wired |
| Sites & map | PostGIS radius, pins, horizons | Demo map | ❌ Not wired |
| Darkness baseline | Lookup + quiz + reports | ❌ Missing | ❌ Missing |
| Equipment presets | Public presets + personal profiles | Demo catalog + local save | ❌ Not wired |
| Weather/conditions | Provider evidence endpoint | Demo forecast | ❌ Not wired |
| Driving approach | Route endpoint | ❌ Missing | ❌ Missing |
| Plan drafts | Create/read/versioned patch | Demo plans in local store | ❌ Not wired |
| Recommendations | Server-side comparison engine | Demo recommendations | ❌ Not wired |
| Trip execution | Event-sourced API | Demo flight deck | ❌ Not wired |
| Live Flight Deck | `/trips/{id}/live` | Demo display | ❌ Not wired |
| Schedule revisions | Proposal + decision endpoints | ❌ Missing | ❌ Missing |
| Session history | `/me/sessions`, summaries | Demo data | ❌ Not wired |
| Profiles/discovery/following | Full community graph | Demo feed only | ❌ Not wired |
| Session sharing/publishing | Preview → publish → revoke | ❌ Missing | ❌ Missing |
| Notifications inbox | Full inbox + unread count | ❌ Missing | ❌ Missing |
| Dashboard aggregate | `/me/dashboard` | Demo home insights | ❌ Not wired |
| AI Copilot | ❌ No endpoint | ✅ Demo screen | ⚠️ Backend gap |

**Legend:** ✅ exists · ❌ absent · ⚠️ divergent.

---

## 6. Key Findings / Gap Analysis

1. **No integration path exists yet in the mobile app.** `apiClientProvider` is defined but never referenced; all repositories resolve to `DemoServices` or the local workspace repository. No environment configuration is read besides an unused `ASTROGAZE_API_BASE_URL` constant.

2. **No real auth.** Without `supabase_flutter`, there is no way to obtain the bearer token the backend requires for every observer endpoint. This blocks ~90% of the API.

3. **Data model mismatch.** The mobile app uses Freezed models tuned to demo flows (`ObservationMission`, `CandidateLocation`, …), while the backend uses UUID-keyed JSON with different field names, enums, and versioning (`inputVersion`, `expectedVersion`, `scheduleVersion`). A mapping layer is required; direct JSON reuse is unlikely.

4. **Planning logic is duplicated.** The mobile app computes missions client-side; the backend owns authoritative planning and comparison. Keeping both will cause divergent behavior. The mobile side should become a thin display client over server results.

5. **Backend features with no mobile UI:** notifications inbox, darkness quiz/reports, route/approach, schedule revision proposals, session publishing/revocation, profile discovery/following.

6. **Mobile feature with no backend:** AI copilot has no API support; it must either stay client-only/demo or get a dedicated backend endpoint.

7. **Parallel work risk:** `integration-backend-models` already contains large integration/ML work. Confirm its direction before duplicating effort.

---

## 7. Recommended Implementation Plan

### Phase 0 — Foundations (1–2 weeks)

- [ ] Merge/rebase `feature/astrogaze-mobile-v1` onto latest `main`, then create `feature/mobile-backend-integration`
- [ ] Review `integration-backend-models`; decide whether to build on it or cherry-pick
- [ ] Add `supabase_flutter` dependency; implement `AccessTokenSource` backed by the Supabase session
- [ ] Replace `NoAccessToken` provider binding; initialize Supabase with `--dart-define` values:
  - `SUPABASE_URL`
  - `SUPABASE_PUBLISHABLE_KEY`
  - `ASTROGAZE_API_BASE_URL`
- [ ] Implement sign-in/sign-out UI and session persistence
- [ ] Implement "connectivity check" on startup: `GET /health`, then `GET /me/dashboard`
- [ ] Create API-backed implementations of repository interfaces alongside demo ones (keep demo mode for offline showcases)
- [ ] Establish JSON mapping layer (backend schema ↔ Dart models) with contract tests against `/api/v1/openapi.json`

### Phase 1 — Read-only data (2–3 weeks)

- [ ] Catalogue: wire `explore/catalog_page.dart` to `GET /targets` + `GET /targets/{id}`
- [ ] Sites: wire map/`location_details.dart` to `GET /sites` + `GET /sites/{id}`; display darkness provenance and horizon sectors
- [ ] Equipment: replace demo catalog with `GET /equipment/presets`; personal profiles via `GET/POST/PUT /me/equipment`
- [ ] Darkness: add lookup + quiz screens using `GET /darkness` and `/darkness/quiz`; submit reports via `POST /darkness/reports`
- [ ] Profile: `GET/PATCH /me/profile`; discovery via `GET /observers`, following via `PUT/DELETE /me/following/{handle}`
- [ ] Home: replace demo insights with `GET /me/dashboard`

### Phase 2 — Planning and trips (3–4 weeks)

- [ ] Plan drafts: `POST /plans`, `GET /plans/{id}`, `PATCH /plans/{id}` with `expectedVersion` and 409 conflict UX
- [ ] Recommendations: `POST /plans/{id}/recommendations`, render ranked options, warnings, `noFit`
- [ ] Trip selection: `POST /plans/{id}/trips` with comparison/option IDs
- [ ] Trip execution: `POST /trips/{id}/events` with client-generated UUIDs; map every mobile action to supported event kinds
- [ ] Live Flight Deck: poll/refresh `GET /trips/{id}/live` on foreground; render accepted/now/next and warnings
- [ ] Schedule revisions: `POST /trips/{id}/revisions` + decision endpoint, side-by-side proposal UI
- [ ] Session history: `GET /me/trips`, `/trips/{id}/summary`, `/me/sessions`, `/me/sessions/{id}`
- [ ] Offline queue: durable storage, ordered replay, dedupe by event UUID, clear on sign-out

### Phase 3 — Community and notifications (2 weeks)

- [ ] Followed feed: `GET /feed` with cursor pagination; activity detail
- [ ] Share flow: `GET/POST /me/sessions/{id}/share-preview`, `PUT/DELETE /me/sessions/{id}/publication`
- [ ] Notification inbox screen + badge: `GET /me/notifications`, mark read/read-all; deep links to trip/revision/session
- [ ] Foreground resume refresh + unread polling while inbox open

### Phase 4 — Hardening (1–2 weeks)

- [ ] Error handling per contract: 401 refresh-retry, 404 removal, 409 reconcile, 422 surface detail, 503/timeout retry
- [ ] Offline/online state indicators (cached weather age, pending actions)
- [ ] Sign-out clears private caches and queued events
- [ ] Localization of notification/session labels (server sends kinds, client renders wording)
- [ ] Analytics/logging without leaking bearer tokens

### Phase 5 — Acceptance & release (1 week)

Run the four acceptance journeys from `CLIENT_INTEGRATION.md`:

- [ ] Cross-client draft edit: web creates → Flutter edits → stale web save returns 409
- [ ] Full plan comparison → feasible option → manual arrival → Ready; verify latest trip vs. latest session semantics
- [ ] Exposure start → obstruction report → revision review; offline replay of identical event counts once
- [ ] Two-account discovery/follow/publish/revoke with correct 404s on private content

---

## 8. Endpoint ↔ Screen Mapping (target state)

| Mobile screen | Endpoint(s) |
| --- | --- |
| Landing / observer entry | Supabase sign-in; `GET /health` |
| Home | `GET /me/dashboard` |
| Explore catalogue | `GET /targets`, `GET /targets/{id}` |
| Explore map / location details | `GET /sites`, `GET /sites/{id}` |
| Equipment | `GET /equipment/presets`, `/me/equipment` |
| Weather / conditions | `POST /sites/{id}/evidence`, `GET /darkness` |
| Missions / planner | `POST /plans`, `GET/PATCH /plans/{id}`, `POST /plans/{id}/recommendations` |
| Flight Deck | `POST /trips/{id}/events`, `GET /trips/{id}/live`, revisions |
| Session history | `GET /me/trips`, `/me/sessions`, `/trips/{id}/summary` |
| Community | `GET /feed`, `/observers`, `/activities/{id}`, publications |
| Notifications (new) | `GET /me/notifications`, read/read-all |

---

## 9. Risks and Open Decisions

| Risk / decision | Impact | Recommendation |
| --- | --- | --- |
| Duplicate integration if `integration-backend-models` continues independently | Merge conflicts, wasted effort | Decide ownership; rebase one integration branch |
| Client-side planning left in place | Divergent results vs. server | Remove/disable demo planner in integrated builds |
| Token storage security | Credential leakage | Use Supabase SDK session storage; never log bearer tokens |
| Offline replay complexity | Duplicate events, 409s | Implement queue exactly per contract; test double-replay |
| AI copilot without backend | Demo-only feature in production | Mark as experimental or add backend endpoint |
| Large binary/dataset files in git | Repo bloat | Consider Git LFS / data import pipeline |
| Free Apple ID device signing (7-day expiry) | Dev friction only | Paid developer account for longer cycles |

---

## 10. Definition of Done

The integration is complete when, on a physical iPhone/Android device against shared staging:

1. An observer can sign in with Supabase and see real dashboard data.
2. Catalogue, sites, equipment, and darkness data come from the API (no demo providers active).
3. A plan can be created, edited with conflict handling, compared server-side, and turned into a trip.
4. Trip execution events sync with idempotent replay; Flight Deck shows live state and revisions.
5. Community follow/feed/share flows work across two accounts.
6. The notification inbox receives departure/revision/session events and supports read state.
7. All four acceptance scenarios from `CLIENT_INTEGRATION.md` pass.
8. Sign-out clears private caches, tokens, and pending event queues.

---

## Appendix A — Reference documents

- `CLIENT_INTEGRATION.md` (backend branch) — authoritative client contract
- `backend/README.md` — local setup, API summary, data imports
- `backend/deploy/STAGING.md` — staging deployment runbook
- `backend/tests/*` — executable contract examples
- `backend/examples/plan.sh`, `compare.sh` — end-to-end API walkthroughs

## Appendix B — Verification commands

```bash
# Branch tips
git log --oneline -10 origin/backend-features
git log --oneline -10 feature/astrogaze-mobile-v1

# Ownership of integration work
git log --oneline -10 origin/integration-backend-models

# Confirm mobile demo wiring
git grep -n "DemoServices\|NoAccessToken" feature/astrogaze-mobile-v1 -- lib/

# Confirm unused API client
git grep -n "apiClientProvider" feature/astrogaze-mobile-v1 -- lib/

# Confirm no Supabase dependency
git show feature/astrogaze-mobile-v1:pubspec.yaml | grep -i supabase || echo "no supabase_flutter"
```

---

*Report generated from static branch analysis on 2026-12-05.*
