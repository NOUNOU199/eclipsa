# Report 5 — Missing Flutter functionality

The core production journey is implemented. The following items are
intentionally separated from the completed work.

## A. Missing Flutter functionality

| Feature | Screen / file | Missing implementation | Priority |
| --- | --- | --- | --- |
| Route / approach preview | `lib/features/staging/live_explore.dart`, `_SiteDetailPage`; add `LiveApi.routePreview` + `RouteDto` in `live_api.dart` / `api_models.dart` | No UI consumes `POST /sites/{siteId}/route`. Add origin + access-point picker and render duration/distance. | Medium |
| Device location | `live_explore.dart` (`_LiveExplorePageState._applyPoint`), `live_plans.dart` (`_PlanViewState.initState`) | Coordinates are manually entered with Algiers defaults. Add `geolocator` permission handling and a “use my location” action. | High |
| Notification pagination | `live_notifications.dart`, `inboxProvider`, `LiveNotificationsPage` | Only the first 50 notifications are loaded. Add offset/limit paging or a load-more action. | Medium |
| Target search pagination | `live_explore.dart`, `targetSearchProvider` | Fetches up to 50 targets; no offset/infinite scroll. | Medium |
| Observer search pagination | `live_community.dart`, observer search provider | `GET /observers` supports limit/offset but the UI loads one page. | Low |
| Profile avatar editing | `lib/features/staging/live_profile.dart`, `_ProfileViewState._save` | `avatarUrl` is displayed nowhere and cannot be edited. The backend accepts a URL; image upload needs an external storage decision. | Low |
| Backend MFA enforcement | `live_account_security.dart` + backend contract | TOTP enrollment/challenge exists, but FastAPI does not enforce AAL2. Requires backend-team validation (no backend change made here). | High |
| Account deletion | `live_account_security.dart`, `_deleteUnavailable` | No approved server-side deletion endpoint; the UI explains this and does not fabricate a request. | Backend dependency |
| Equipment detail refresh | `lib/features/staging/live_equipment.dart` | List/create/replace are implemented; the unused `GET /me/equipment/{id}` detail route is not needed because list rows include the full record. | Low |
| AI Copilot | `lib/features/ai_copilot/copilot.dart` (demo app) | No live Copilot screen is reachable from `LiveShell`; no backend endpoint exists. | Blocked |

## B. Backend functionality that is missing

- An AI Copilot endpoint. The live client must not fabricate responses.
- A staging, team-controlled confirmed test account (the disposable account
  used for this pass required mailbox confirmation).
- AAL2/AMR enforcement on protected FastAPI routes if MFA is to be a complete
  security boundary.
- An approved privileged account-deletion workflow/endpoint.
- Optional: profile image upload/storage, if product wants avatars beyond a URL.
- Optional: a server-provided wall-clock/offset field could simplify client
  time-zone handling, though the current IANA conversion is correct.

## C. Integration problems found and fixed in this pass

1. **Timeout replay bug** — `ApiClient` mapped timeouts to a plain
   `FeatureException`, so `EventSync` treated them as permanent 4xx failures and
   deleted the event. Added `FeatureException.transient`, set it for timeouts
   and 429, and made `EventSync` retain those events.
2. **Cold-start replay gap** — queued events were only sent after the user
   pressed another action. `LiveTripPage` now flushes on first open and on
   foreground resume.
3. **Observing time-zone bug** — wall-clock dates were interpreted in the
   device zone and sent as UTC. Added `time_zones.dart` and converted inputs
   and displayed schedule/event times using the plan/trip IANA zone.
4. **Session summary** — added `LiveSessionPage`, `Summary.original/accepted`
   decoding, and the `/me/sessions/{id}` flow.
5. **Equipment field loss** — replacement now preserves `slewSeconds`,
   `windThresholdKmh`, and `accessories`; covered by a regression test.
6. **Draft conflict** — PATCH 409 reloads the latest plan version and shows a
   conflict message; covered by a widget test.
7. **Share publish race** — publish now recreates the preview and uses the
   returned `previewId` after validating title/caption/region.

## D. Unavailable in Flutter because the backend has no support

- Live AI Copilot answers/actions.
- Push notifications (the backend provides an in-app inbox, not device push).
- Device-side weather or schedule calculation (intentionally server-owned).
