# Report 10 — Authentication and account lifecycle

**Date:** 2026-12-05  
**Branch:** `feature/mobile-backend-integration`  
**Backend:** unchanged, read-only.

## 1. Existing authentication functionality (audited)

The branch already had working email/password sign-in through Supabase, bearer
token injection in `ApiClient`, automatic 401 refresh-and-retry, local sign-out,
account switching, and per-observer offline event queues. The audit found these
gaps:

- No registration UI.
- No password-recovery UI or recovery-event routing.
- No email-confirmation pending/resend flow.
- Deep-link detection was disabled (`detectSessionInUri: false`).
- Auth stream errors could tear down the session observer.
- No account-security surface for email, verification status, sessions, MFA, or
  sign-out everywhere.
- Dashboard sign-out did not clear pending events (fixed in the previous pass).
- MFA APIs existed in the installed SDK but were not used or documented.

## 2. Newly implemented functionality

- Registration screen with name/email/password/confirmation, visibility toggle,
  field validation, duplicate-submit guard, and pending-confirmation screen.
- Resend-confirmation action with a 60-second cooldown.
- Forgot-password request with generic success text and resend cooldown.
- Password reset screen driven by the Supabase `PASSWORD_RECOVERY` event.
- Mobile deep-link handling for confirmation and recovery links.
- Account security page: email, verification status, observer ID, session
  expiry, change password, change email, MFA status/enrollment/removal,
  local sign-out, global sign-out, and documented account-deletion status.
- MFA TOTP enrollment (secret/URI based), verification, challenge at startup,
  and unenrollment through the installed Supabase SDK.
- Auth lifecycle event stream and invalid/expired link feedback.
- Sign-in entry points for registration and password recovery.

## 3. Files created and modified

Created:

- `lib/features/staging/live_auth_flows.dart`
- `lib/features/staging/live_account_security.dart`
- `test/auth_flows_test.dart`
- `docs/integration-reports/10-authentication.md`

Modified:

- `lib/features/staging/staging_auth.dart`
- `lib/features/staging/staging_app.dart`
- `lib/features/staging/staging_configuration.dart`
- `lib/features/staging/staging_sign_in.dart`
- `lib/features/staging/live_profile.dart`
- `android/app/src/main/AndroidManifest.xml`
- `ios/Runner/Info.plist`
- `test/staging_integration_test.dart`
- `docs/live-integration-map.md`
- `docs/integration-reports/01-overview.md`
- `docs/integration-reports/02-modified-files.md`
- `docs/integration-reports/05-missing-flutter.md`
- `docs/integration-reports/07-testing.md`
- `docs/integration-reports/09-checklist.md`

## 4. Authentication architecture

```
StagingApp
  → Supabase.initialize(detectSessionInUri: true, app callback predicate)
    → SupabaseStagingAuth (GoTrueClient)
      → stagingAuthProvider
        → StagingEntry
          → LandingPage / Registration / Recovery / MFA challenge
          → LiveShell(observerId)
      → accessTokenProvider
        → ApiClient bearer injection + 401 renew/retry
```

`SupabaseStagingAuth.events` maps Supabase auth events to app-level events.
`observerChanges` now ignores stream errors so an invalid link cannot replace the
whole app with an error panel. Link errors are consumed by the event stream and
shown as a non-sensitive snackbar.

## 5. Registration flow

1. User chooses **Create an account** from sign-in.
2. Client validates name, email format, 8+ character password, and matching
   confirmation.
3. `auth.signUp` is called with `full_name` metadata and the configured
   `emailRedirectTo`.
4. If a session is returned (autoconfirm), the app transitions to the live app.
5. Otherwise the user sees the confirmation-pending screen and may resend the
   email after a cooldown.
6. No fake session is created when confirmation is required.

Existing-account handling is deliberately generic where Supabase hides account
enumeration. Weak-password, rate-limit, invalid-email, and disabled-signup errors
are mapped to user-readable messages.

## 6. Email confirmation and deep links

**App callback (default):**

```
app.astrogaze.astrogaze://auth-callback
```

This is derived from the application ID `app.astrogaze.astrogaze`, not a web
domain. Override with:

```
--dart-define=SUPABASE_AUTH_REDIRECT_URL=...
```

Platform configuration added:

- Android: `VIEW` intent filter for scheme `app.astrogaze.astrogaze`, host
  `auth-callback`, `DEFAULT` + `BROWSABLE`.
- iOS: `CFBundleURLTypes` with scheme `app.astrogaze.astrogaze`.
- Supabase Flutter: `detectSessionInUri: true` with a predicate restricted to
  the configured scheme/host.

The SDK handles links both when the app is closed (initial link) and running
(`uriLinkStream`). Successful confirmation emits a signed-in session; the
root navigates to `LiveShell`. Invalid/expired links emit an auth stream error
and show a generic “request a new email” message. Tokens are never placed in
navigation parameters or logs.

## 7. Password recovery flow

1. Sign-in → **Forgot password**.
2. User submits an email; `resetPasswordForEmail` sends a recovery message.
3. The app shows a generic success message (no account enumeration) and allows
   resend after cooldown.
4. A valid recovery deep link produces `StagingAuthEventType.passwordRecovery`
   and the root displays `ResetPasswordPage`, even if a session was established.
5. The user sets and confirms a new password via `updateUser`.
6. On success the app offers **Continue to AstroGaze**; cancel signs the recovery
   session out and returns to the unauthenticated entry point.

## 8. Session lifecycle

- Supabase persists and restores the session; the app listens for auth changes.
- `ApiClient` still retries a 401 once after `refreshSession` and discards the
  rejected session if renewal fails.
- Expired/revoked sessions emit signed-out state; the root returns to the
  landing/sign-in path.
- Account-specific providers are auto-disposed when `LiveShell` is replaced;
  the shell is keyed by observer ID.
- Every sign-out path clears that observer’s pending trip-event queue. Other
  observers’ queues are untouched.
- The app uses `SignOutScope.local` for normal sign-out and
  `SignOutScope.global` for **Sign out everywhere**.

## 9. MFA implementation status

Implemented with the installed Supabase SDK:

- Read MFA factors.
- TOTP enrollment using the returned secret/URI.
- Code verification to promote the session to AAL2.
- Challenge screen at startup/sign-in when the account has a verified factor but
  the session is only AAL1.
- Factor removal.

**Security limitation:** the FastAPI backend validates the Supabase JWT but does
not currently enforce an AAL2 claim. A password-authenticated AAL1 token can
therefore still call backend routes. MFA protects the Supabase session and the
mobile UI, but it is **not a complete backend enforcement boundary** until the
backend team validates `aal`/AMR claims on protected routes. No backend change
was made.

MFA enrollment can fail if TOTP is disabled in the Supabase project; the UI
surfaces that error instead of faking success.

## 10. Account deletion status

Not implemented as a destructive client action. Supabase account deletion
requires privileged administrative access (service-role/admin API) or a backend
endpoint. The app must never contain a service-role key, and the current backend
has no approved deletion route. The Account Security screen clearly states this
and directs the user to the AstroGaze team.

## 11. Local versus global sign-out

| Operation | SDK scope | Effect |
| --- | --- | --- |
| Sign out on this device | `SignOutScope.local` | Clears the local session and pending queue. Other devices remain signed in. |
| Sign out everywhere | `SignOutScope.global` | Revokes refresh sessions for the account on all devices; existing access tokens may remain valid until expiry. Local state and queue are cleared. |

A dedicated `SignOutScope.others` action was not exposed because “sign out other
devices while keeping this one” was not requested.

## 12. Test coverage and results

- `flutter analyze`: clean.
- `flutter test`: 47 tests passing, 2 optional staging tests skipped by default.
- New auth tests cover validators, registration validation/pending state,
  recovery request, reset validation/success, recovery-event routing, sign-in
  entry points, MFA code verification, account security identity, and global
  sign-out.
- Existing auth tests continue to cover 401 renewal, failed renewal, timeout
  transience, dashboard/account switch, queue isolation, and draft conflicts.
- iOS simulator and Android debug builds are re-verified after these changes.

Not executed end-to-end in this pass: real confirmation email opened from the
device, real recovery email opened from the device, account switching between
two live confirmed accounts, and MFA enrollment against the staging project.
These require external email/Supabase configuration and are documented below.

## 13. Required Supabase dashboard configuration

Project owner actions:

1. **Authentication → URL Configuration → Redirect URLs:** add
   `app.astrogaze.astrogaze://auth-callback` for staging and production. If
   `SUPABASE_AUTH_REDIRECT_URL` is overridden, add that exact URL instead.
2. Keep the web Site URL for browser flows; the mobile redirect is listed as an
   additional allowed redirect.
3. **Email confirmation:** staging currently has `mailer_autoconfirm = false`.
   Keep confirmation enabled for account verification. Ensure the confirmation
   and recovery templates use the default `{{ .ConfirmationURL }}` behavior so
   `redirect_to` is honored.
4. **Providers:** Email provider enabled.
5. **MFA:** enable TOTP if authenticator enrollment is desired. MFA cannot be
   verified from this repository alone.
6. Register the equivalent iOS universal link/Android app link only if a future
   decision replaces the custom scheme.

## 14. Remaining external dependencies

- Supabase dashboard redirect URL registration (above).
- Confirmed staging test accounts for repeatable integration tests.
- Backend AAL2 enforcement if MFA is to be a security boundary.
- Privileged account-deletion workflow or endpoint.
- Physical-device signing identity for iOS installs.

## 15. Known limitations and security considerations

- Custom-scheme links are app-specific but not verified like universal links;
  the Supabase redirect allow-list is the control.
- A recovery link grants a recovery session; the client never displays or logs
  its tokens.
- Registration/reset error text avoids revealing whether an email is registered.
- MFA does not guarantee backend authorization until the backend enforces AAL2.
- Account deletion is intentionally unavailable from the client.
- Passwords are never stored by the app; Supabase handles hashing and sessions.
- Auth errors are mapped to safe messages; raw tokens and links are not logged.
