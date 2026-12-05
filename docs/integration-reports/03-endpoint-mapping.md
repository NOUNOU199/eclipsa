# Report 3 — API integration mapping

Repository/service path for all rows: `LiveApi` in
`lib/features/staging/live_api.dart`; shared transport is `ApiClient` in
`lib/core/api_client.dart`. “Fixture” means covered by unit/widget tests with
served-shape JSON. “Staging” means executed against the real API.

| Method | Endpoint | LiveApi method | Consuming screen | Test status |
| --- | --- | --- | --- | --- |
| GET | `/health` | `ApiClient.request` | Sign-in precondition | Staging public |
| GET | `/sites` | `sites` | Explore · Sites, plans | Staging authenticated |
| GET | `/sites/{siteId}` | `site` | Site detail | Staging authenticated |
| POST | `/sites/{siteId}/evidence` | `evidence` | Site conditions | Staging authenticated (site detail opens it) |
| POST | `/sites/{siteId}/route` | — | Not consumed | Not implemented in UI |
| GET | `/equipment/presets` | `equipmentPresets` | Explore plan gear, equipment | Staging public |
| GET | `/me/equipment` | `equipmentProfiles` | Profile → equipment, plan gear | Staging authenticated |
| POST | `/me/equipment` | `createEquipmentProfile` | Equipment create | Implemented; not live-write tested |
| GET | `/me/equipment/{profileId}` | — | Not consumed (list has full records) | Not used |
| PUT | `/me/equipment/{profileId}` | `replaceEquipmentProfile` | Equipment replace | Implemented; 409 path handled |
| GET | `/targets` | `targets` | Explore · Targets | Staging public |
| GET | `/targets/{targetId}` | `target` | Target detail | Staging authenticated |
| POST | `/plans` | `createPlan` | New plan | Staging write passed |
| GET | `/plans/{planId}` | `plan` | Plan detail, dashboard expansion | Staging authenticated / conflict test |
| PATCH | `/plans/{planId}` | `patchPlan` | Plan edit, targets, gear | Staging write + 409 widget test |
| GET | `/me/plans` | `plans` | Plans list, dashboard | Staging authenticated |
| POST | `/plans/{planId}/recommendations` | `recommend` | Compare plan | Staging write passed |
| GET | `/plans/{planId}/recommendations/{runId}` | `comparison` | Frozen comparison | Implemented; not live-read tested |
| POST | `/plans/{planId}/trips` | `startTrip` | Start trip from option | Staging write passed |
| POST | `/trips/{tripId}/events` | `postEvent` | Flight Deck action/offline queue | Staging write + replay passed |
| GET | `/trips/{tripId}/live` | `live` | Flight Deck | Staging write passed |
| POST | `/trips/{tripId}/revisions` | `proposeRevision` | Flight Deck revision | Implemented; not live-write tested |
| POST | `/trips/{tripId}/revisions/{version}/decision` | `decideRevision` | Accept/decline revision | Implemented; not live-write tested |
| GET | `/trips/{tripId}/summary` | `tripSummary` | Trip summary | Staging write passed |
| GET | `/me/trips` | `trips` | Plans → Trips | Staging authenticated |
| GET | `/me/sessions` | `sessions` | Profile → Sessions | Staging authenticated |
| GET | `/me/sessions/{sessionId}` | `sessionSummary` | Session detail | Staging authenticated |
| GET | `/me/profile` | `myProfile` | Profile | Staging authenticated |
| PATCH | `/me/profile` | `patchProfile` | Profile edit | Implemented; not live-write tested |
| GET | `/observers` | `observers` | Community discovery | Staging authenticated |
| GET | `/observers/{handle}` | `observer` | Observer detail | Implemented; no live handle tested |
| PUT | `/me/following/{handle}` | `follow` | Follow observer | Implemented; two-account test pending |
| DELETE | `/me/following/{handle}` | `follow(false)` | Unfollow observer | Implemented; two-account test pending |
| GET | `/observers/{handle}/activities` | `observerActivities` | Observer activity | Implemented; no live handle tested |
| GET | `/feed` | `feed` | Community feed | Staging authenticated |
| GET | `/activities/{activityId}` | `activity` | Activity detail | Implemented; not live-read tested |
| GET | `/me/sessions/{sessionId}/share-preview` | `sharePreview` | Share screen | Implemented; needs finished session |
| POST | `/me/sessions/{sessionId}/share-preview` | `createSharePreview` | Share edit/publish | Implemented; needs finished session |
| GET | `/me/sessions/{sessionId}/publication` | `publication` | Share status | Implemented; needs finished session |
| PUT | `/me/sessions/{sessionId}/publication` | `publish` | Publish | Implemented; needs finished session |
| DELETE | `/me/sessions/{sessionId}/publication` | `revokePublication` | Revoke | Implemented; needs finished session |
| GET | `/darkness` | `darkness` | Explore · Darkness | Staging public |
| GET | `/darkness/quiz` | `darknessQuiz` | Quiz | Staging public |
| POST | `/darkness/reports` | `submitDarknessReport` | Quiz/report submission | Implemented; not live-write tested |
| GET | `/me/darkness-reports` | `myDarknessReports` | Report history | Staging authenticated |
| GET | `/me/dashboard` | `dashboard` | Home dashboard | Staging authenticated + widget test |
| GET | `/me/notifications` | `inbox` | Inbox/badge | Staging authenticated + widget test |
| PUT | `/me/notifications/{notificationId}/read` | `markRead` | Notification tap | Implemented; no live notice |
| POST | `/me/notifications/read-all` | `markAllRead` | Mark all read | Implemented; no live notice |

## Notes

- The OpenAPI contains 41 paths. 39 are consumed; the two exceptions are
  `GET /me/equipment/{profileId}` (redundant with the list) and
  `POST /sites/{siteId}/route` (no approach-preview UI yet).
- The opt-in staging test `test/staging_live_test.dart` validates authenticated
  read decoders and the create/patch/recommend/trip/event/live/summary flow.
- No endpoint contract was changed in Flutter.
