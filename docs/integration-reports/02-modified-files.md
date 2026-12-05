# Report 2 — Modified Flutter files

Only Flutter/mobile files, tests, docs and mobile dependencies changed. No
backend path was edited.

## New live-integration files

| Path | Purpose |
| --- | --- |
| `lib/features/staging/live_api.dart` | Typed methods for every consumed FastAPI route; dashboard/live/summary decoders. |
| `lib/features/staging/api_models.dart` | Record DTOs and JSON decoders mirroring the served OpenAPI schemas. |
| `lib/features/staging/event_queue.dart` | RFC 4122 UUID generation, per-observer durable queue, ordered `EventSync`. |
| `lib/features/staging/live_shell.dart` | Five-tab lazy shell and unread-notification badge. |
| `lib/features/staging/live_explore.dart` | Target search/detail, site search/detail, evidence, darkness/quiz. |
| `lib/features/staging/live_darkness.dart` | Darkness baseline, quiz result, field report submission, report history. |
| `lib/features/staging/live_equipment.dart` | Presets, personal equipment list/create/replace, field-preserving gear editor. |
| `lib/features/staging/live_plans.dart` | Plan list/create/detail, versioned PATCH, targets, gear, comparison, trip start. |
| `lib/features/staging/live_trips.dart` | Flight Deck, event actions, exposure guards, revisions, summary, auto replay. |
| `lib/features/staging/live_profile.dart` | Profile, sessions, session summary, equipment entry, sign-out + queue clear. |
| `lib/features/staging/live_sharing.dart` | Share preview validation, publish refresh, publication status/revoke. |
| `lib/features/staging/live_community.dart` | Feed cursor pagination, observer discovery, follow, activity detail. |
| `lib/features/staging/live_notifications.dart` | Inbox, unread state, mark one/all read, navigation to trip/session. |
| `lib/features/staging/live_widgets.dart` | Shared live-screen page/async/badge/metric helpers. |
| `lib/features/staging/time_zones.dart` | IANA wall-clock ↔ UTC conversion and zoned timestamp display. |
| `lib/features/staging/live_auth_flows.dart` | Registration, confirmation pending/resend, forgot password, reset password, change password/email, MFA challenge. |
| `lib/features/staging/live_account_security.dart` | Email/verification/session details, password/email changes, MFA enrollment/removal, local/global sign-out, deletion status. |

## Modified existing files

| Path | Change |
| --- | --- |
| `lib/main.dart` | Selects `StagingApp` only when staging configuration exists; otherwise demo app. |
| `lib/features/staging/staging_app.dart` | Supabase initialization, deep-link callback detection, recovery/MFA routing, event-error snackbar. |
| `lib/features/staging/staging_configuration.dart` | Validates HTTPS API/Supabase config, auth redirect URL, and rejects partial config. |
| `lib/features/staging/staging_sign_in.dart` | Health probe before sign-in; registration and forgot-password entry points; demo button only in demo build. |
| `lib/features/staging/staging_auth.dart` | Registration/resend/recovery/reset/email change/MFA/sign-out scopes and auth event stream. |
| `lib/features/staging/staging_dashboard.dart` | Real `/me/dashboard`, saved-plan expansion, unread badge data, queued-event cleanup on sign-out. |
| `lib/features/staging/live_profile.dart` | Account-security entry point and session history. |
| `lib/core/api_client.dart` | Bearer injection, 401 renew/retry, centralized status/timeout mapping, transient flag. |
| `lib/shared/repositories.dart` | `FeatureException.statusCode/offline/transient` metadata. |
| `lib/features/home/home_page.dart` | Live-mode integration adjustments. |
| `lib/features/profile/settings_page.dart` | Live-mode integration adjustments. |
| `pubspec.yaml`, `pubspec.lock` | Added `timezone`; added test-only `shared_preferences_platform_interface`. |
| `android/app/src/main/AndroidManifest.xml` | Auth callback intent filter for `app.astrogaze.astrogaze://auth-callback`. |
| `ios/Runner/Info.plist` | `CFBundleURLTypes` for the AstroGaze auth callback scheme. |

## Tests and docs

| Path | Purpose |
| --- | --- |
| `test/staging_integration_test.dart` | Auth renewal/retry, timeout transience, dashboard/account switch/badge. |
| `test/event_queue_test.dart` | Stable UUID replay, timeout/503 retention, 409 removal, per-observer isolation, durability. |
| `test/api_models_test.dart` | Equipment field preservation, IANA conversion, summary envelope decoding. |
| `test/live_plan_conflict_test.dart` | PATCH 409 reloads the latest plan and shows the conflict message. |
| `test/auth_flows_test.dart` | Registration/recovery/reset validation, recovery routing, MFA challenge, sign-in entry points, account-security global sign-out. |
| `test/staging_live_test.dart` | Opt-in real-staging read contract and write journey. |
| `test/widget_test.dart` | Existing demo/UI tests adjusted for shared changes. |
| `docs/live-integration-map.md` | Screen/endpoint map updated to current status. |
| `docs/integration-reports/*.md` | Nine required delivery reports. |
