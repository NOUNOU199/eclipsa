# Report 1 — Integration overview

**Date:** 2026-12-05  
**Branch:** `feature/mobile-backend-integration`  
**Backend:** read-only staging FastAPI at
`https://astrogaze.169-58-65-198.sslip.io/api/v1` and Supabase project
`dwzilrdnttspgknrsgyk`.

## Overall status

The Flutter client now has a production/staging path that uses Supabase auth,
the real FastAPI contract, backend-authoritative planning, trip execution,
community, sharing, notifications, and a durable offline event queue. The
bundled demo workspace remains only for builds with no staging configuration;
it is not an error fallback.

## Completed modules

| Module | Status | Evidence |
| --- | --- | --- |
| Configuration and shell | Complete | `StagingConfiguration`, `StagingApp`, `LiveShell`, lazy tabs |
| Supabase auth | Complete core lifecycle; live email/MFA flows unverified | Sign-in, registration, confirmation, recovery/reset, deep links, account security, MFA, global sign-out |
| API client and errors | Complete | `ApiClient`, 401/403/404/409/422/429/5xx/timeout mapping |
| Dashboard | Complete | `/me/dashboard`, saved-plan expansion, notifications badge |
| Explore targets/sites/evidence | Complete | Search, site radius search, evidence, darkness, quiz |
| Equipment presets/profiles | Complete | Presets, list/create/replace, version conflict handling, gear picker |
| Plans and recommendations | Complete | Create/list/detail, versioned PATCH, target edits, server comparison |
| Trip execution/Flight Deck | Complete | Live state, events, exposure guards, revisions, summary |
| Offline event queue | Complete (new regression tests) | Per-account persistence, stable UUID, replay on open/resume |
| Sessions and sharing | Complete (publish/revoke untested live) | Session list/detail, preview, publish, revoke |
| Community/profile | Complete (two-account privacy untested) | Feed cursor, observer search/follow, profile PATCH |
| Notifications | Complete, first page only | Inbox, unread badge, mark read/all read |
| Time zones | Fixed during this pass | IANA wall-clock conversion and schedule display |
| AI Copilot | Blocked | No backend endpoint exists |

## Partially completed

- Live email confirmation and password-recovery links were not opened from a
  physical device; the UI/routing and Supabase calls are tested with fakes.
- MFA enrollment/challenge is implemented but not exercised against the staging
  project; backend AAL2 enforcement is still missing.
- Two-account privacy/publish/revoke journey remains unverified.
- Android debug build depends on JDK 17 on this host; iOS simulator build passed.
- Physical iPhone install still needs an Apple signing identity.

## Verification summary

- `flutter analyze`: no issues.
- `flutter test`: 47 passing, 2 optional staging tests skipped by default.
- Real staging reads passed with a disposable confirmed account.
- Real staging write journey passed: plan create → versioned PATCH →
  recommendation → trip create → identical event replay → live → summary.
- `flutter build ios --simulator --debug` passed with staging defines.
- `flutter build apk --debug` passed with staging defines and JDK 17.
