# Flutter ↔ Backend Integration Map

**Branch:** `feature/mobile-backend-integration`
**Backend contract:** `CLIENT_INTEGRATION.md` + staging OpenAPI (`/api/v1/openapi.json`, 41 paths, 73 schemas)
**Date:** 2026-12-05

The production path is `StagingApp` → `LiveShell`. It is selected only when
`ASTROGAZE_API_BASE_URL` and the Supabase defines are supplied. The bundled
demo workspace is selected only when no staging configuration is present; it is
never used as a fallback after an API error.

## Architecture

```
UI (ConsumerWidget / ConsumerStatefulWidget)
  → Riverpod Future/Stream providers
    → LiveApi + event queue (lib/features/staging/*)
      → ApiClient (Dio, bearer, 401 renew+retry, status mapping)
        → FastAPI /api/v1
```

- Auth: `SupabaseStagingAuth` implements `AccessTokenSource` (session, renew,
  discard). Registration, confirmation resend, password recovery/reset, account
  security, MFA TOTP, and global sign-out are exposed through the same provider.
  The bearer token is injected by `ApiClient`; it is never logged.
- Config: `StagingConfiguration.fromEnvironment()` reads `--dart-define`.
- Time: schedules and wall-clock inputs are converted with the plan/trip IANA
  `timeZone` (`lib/features/staging/time_zones.dart`), not the device zone.
- Offline trips: `TripEventQueue` stores events per observer in
  `SharedPreferencesAsync`. `EventSync` sends them in order and reuses the
  original RFC 4122 UUID. `LiveTripPage` flushes on open and foreground resume.

## Screen → Endpoint mapping

| Live screen | Endpoints | Models (DTO) | Status |
| --- | --- | --- | --- |
| Sign in / register | `GET /health`, Supabase sign-in/sign-up/resend/recovery | — | Implemented; confirmation + recovery deep links |
| Account security | Supabase session, update user, MFA, sign-out scopes | — | Implemented |
| Home dashboard | `GET /me/dashboard` | `Dashboard`, `PlanSummary`, `Trip`, `ActivityPage` | Implemented |
| Notifications | `GET /me/notifications`, `PUT /me/notifications/{id}/read`, `POST /me/notifications/read-all` | `Inbox`, `Notice` | Implemented; first page only |
| Explore · targets | `GET /targets?q=&limit=&offset=`, `GET /targets/{id}` | `Target` | Implemented; search, no infinite scroll |
| Explore · sites | `GET /sites?lat=&lon=&radiusKm=`, `GET /sites/{id}` | `NearbySite`, `Site` | Implemented; manual origin |
| Explore · conditions | `POST /sites/{id}/evidence` | `Evidence`, `Sky`, `Conditions`, `Baseline`, `Limits` | Implemented |
| Explore · darkness | `GET /darkness?lat=&lon=` | `Baseline` | Implemented |
| Explore · darkness quiz | `GET /darkness/quiz`, `POST /darkness/reports`, `GET /me/darkness-reports` | `Quiz`, `Question`, `Report` | Implemented |
| Plans · list/create | `GET /me/plans`, `POST /plans` | `PlanSummary`, `SavedPlan` | Implemented |
| Plans · detail/edit | `GET /plans/{id}`, `PATCH /plans/{id}` | `SavedPlan`, `PlanPatch`, `SavedTarget` | Implemented; 409 reload tested |
| Plans · targets/gear | `PATCH /plans/{id}` target change and gear union | `TargetChanges`, `FromProfile`/`FromPreset`/`OneOff` | Implemented |
| Plans · recommendations | `POST /plans/{id}/recommendations`, `GET /plans/{id}/recommendations/{runId}` | `Comparison`, `Option`, `Slot`, `Assessment` | Implemented |
| Plans · start trip | `POST /plans/{id}/trips` | `Trip` | Implemented |
| Trips · live | `GET /trips/{id}/live` | `Live`, `Pointing`, `Revision` | Implemented |
| Trips · events | `POST /trips/{id}/events` | `Event` | Implemented + durable queue + auto replay |
| Trips · revisions | `POST /trips/{id}/revisions`, `POST /trips/{id}/revisions/{version}/decision` | `Revise`, `Decision`, `Revision` | Implemented |
| Trips · summary | `GET /trips/{id}/summary` | `Summary` | Implemented |
| Sessions | `GET /me/trips`, `GET /me/sessions`, `GET /me/sessions/{id}` | `Trip`, `Summary` | Implemented |
| Sharing | `GET/POST /me/sessions/{id}/share-preview`, `GET/PUT/DELETE /me/sessions/{id}/publication` | `Preview`, `Card`, `Publish` | Implemented |
| Community · feed | `GET /feed`, `GET /activities/{id}` | `ActivityPage`, `Activity`, `Card` | Implemented; cursor load-more |
| Community · discovery | `GET /observers?q=`, `GET /observers/{handle}`, `PUT/DELETE /me/following/{handle}` | `Observer`, `ObserverDetail` | Implemented |
| Profile | `GET/PATCH /me/profile` | `MyProfile` | Implemented |
| Equipment presets | `GET /equipment/presets` | `Preset`, `Gear` | Implemented |
| Personal gear | `GET/POST /me/equipment`, `PUT /me/equipment/{id}` | `Profile`, `NewProfile` | Implemented; detail GET not used |
| AI Copilot | ❌ no backend endpoint | — | Blocked (documented) |

## Endpoints present in OpenAPI but not consumed by Flutter

| Endpoint | Reason |
| --- | --- |
| `GET /me/equipment/{profileId}` | The list response already contains the full configuration and version. |
| `POST /sites/{siteId}/route` | Recommendations already include outbound/inbound route summaries. A dedicated approach-preview screen is not yet built. |

## Known constraints

- `POST /plans/{id}/recommendations` requires a complete plan (origin, site,
  windows, gear, ≥1 target with requiredMinutes/technique/priority/mustSee).
  Incomplete plans return 422 with `detail`.
- `expectedVersion` must always come from the last authoritative plan
  (`inputVersion`); 409 reloads the latest plan and forces a rebuild.
- Trip events need a client UUID and offset-aware `occurredAt`; replay must
  reuse them. Timeouts, offline errors, 429 and 5xx keep the event queued;
  409/422 remove the rejected event and surface the conflict.
- Session sharing requires a finished trip with a synced `finish` event.
- The Supabase publishable key is supplied at build time, not committed.

## Validation status

- `flutter analyze`: clean.
- `flutter test`: 47 passing; 2 optional staging-contract tests skipped unless
  a token and observer ID are supplied.
- `flutter build ios --simulator --debug`: passed with staging defines.
- `flutter build apk --debug`: passed with staging defines and JDK 17.
- Opt-in staging contract test: authenticated reads passed; the write journey
  created a plan, applied a versioned PATCH, obtained a recommendation, started
  a trip, replayed the same event UUID twice, and read live + summary.
- Auth report: `docs/integration-reports/10-authentication.md`.
