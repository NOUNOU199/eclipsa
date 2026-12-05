# Report 7 — Testing report

## Commands executed

| Command | Result |
| --- | --- |
| `flutter pub get` | Passed |
| `dart format lib test` | Applied |
| `flutter analyze` | **No issues found** |
| `flutter test` | **47 passed, 2 skipped** (opt-in staging tests) |
| `flutter build ios --simulator --debug` with staging defines | **Passed** — `build/ios/iphonesimulator/Runner.app` |
| `flutter build apk --debug` with staging defines and JDK 17 | **Passed** — `build/app/outputs/flutter-apk/app-debug.apk` |
| `flutter test test/staging_live_test.dart` with token | **Passed** (read contract and write journey) |

The Android build initially failed because the host `JAVA_HOME` pointed to a
missing JDK 25.0.2 path. It passed with
`JAVA_HOME=/opt/homebrew/opt/openjdk@17/libexec/openjdk.jdk/Contents/Home`.

## Automated coverage added

- `test/event_queue_test.dart`
  - RFC 4122 v4 UUID shape.
  - Timeout keeps an event and replays the same `clientEventId`.
  - 503 keeps events and preserves order.
  - 409 removes the rejected event and allows the next event.
  - Per-observer isolation and per-account clear.
  - Queue survives a fresh `TripEventQueue` instance.
  - Offset-aware event timestamps and sector round-trip.
- `test/api_models_test.dart`
  - Full equipment configuration field preservation.
  - IANA wall-clock conversion in winter/summer and multiple zones.
  - Zoned rendering and invalid-zone fallback.
  - `Summary.original/accepted` envelope decoding.
- `test/live_plan_conflict_test.dart`
  - PATCH 409 reloads the latest plan and shows the conflict message.
- `test/staging_integration_test.dart`
  - 401 renew/retry, failed renewal, timeout transience, dashboard/account
    switch, unread badge.
- `test/auth_flows_test.dart`
  - Email/password/confirmation validators.
  - Registration field validation and confirmation-pending transition.
  - Forgot-password request and cooldown state.
  - Reset-password mismatch and successful update.
  - Recovery event routing to the reset screen.
  - MFA code challenge.
  - Sign-in registration/recovery entry points.
  - Account-security identity display and global sign-out.
- `test/staging_live_test.dart`
  - Authenticated read decoders for dashboard, plans, equipment, inbox, trips,
    sessions, darkness reports, profile, feed, observer search, targets, sites,
    presets, quiz, and darkness.
  - Authenticated write journey: create plan, versioned PATCH, recommendation,
    start trip, post `depart` twice with the same UUID, live state, summary.

## Real staging verification

- Supabase password grant using the supplied publishable key succeeded.
- Public reads: `/health`, `/targets`, `/darkness`, `/darkness/quiz`,
  `/equipment/presets` returned 200.
- Authenticated reads returned 200 for `/me/dashboard`, `/me/plans`,
  `/me/equipment`, `/me/notifications`, `/me/trips`, `/me/sessions`,
  `/me/darkness-reports`, `/me/profile`, `/feed`, and `/sites`.
- Unauthenticated `/sites` returned 401 as expected.
- Supabase `/auth/v1/recover` accepted a password-recovery request for the
  disposable account with HTTP 200; the mailbox link round-trip was not
  completed because the disposable mailbox API timed out.
- The real write journey produced a feasible option and a trip, and replaying
  the identical event returned the same accepted state.

## Not verified

| Scenario | Reason |
| --- | --- |
| Full two-account follow/publish/revoke/privacy journey | Requires two confirmed accounts and a finished shared session; only one disposable account was used. |
| Real Supabase session restoration across an app restart | Requires an interactive simulator/device session; fake-auth tests cover the provider logic only. |
| Real confirmation email opened from the device | Requires Supabase redirect URL registration + mailbox; UI/routing and SDK calls covered with fakes. |
| Real password-recovery email opened from the device | Same external dependency as confirmation. |
| MFA enrollment/challenge against staging | Requires Supabase TOTP configuration and a disposable account; code path covered with fakes. Backend AAL2 enforcement is also absent. |
| Account deletion | No approved backend/Supabase admin workflow exists. |
| Live revision propose/accept/decline | No active trip was advanced far enough to require a revision. |
| Live share preview/publish/revoke | No finished trip/session was created for the disposable account. |
| Live darkness report and equipment profile create/replace | Endpoints implemented and contract-shaped, but not exercised as real writes in this pass. |
| Physical iPhone install | No Apple code-signing identity on the host. |
| Push notifications | Backend has no device-push contract. |
| AI Copilot | No backend endpoint. |

## Known issues

- Notification inbox and target/observer search load only one page.
- No device GPS; coordinates are manual with Algiers defaults.
- Android build requires a supported JDK (17) on this host.
