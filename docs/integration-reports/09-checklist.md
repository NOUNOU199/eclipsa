# Report 9 — Final implementation checklist

## Critical

| Owner | Item | Status |
| --- | --- | --- |
| Flutter | No silent demo fallback in production | Done |
| Flutter | Real Supabase bearer auth and 401 renewal | Done |
| Flutter | Backend-owned plan/schedule (no second engine) | Done |
| Flutter | Durable event queue with stable UUID and ordered replay | Done |
| Backend | Keep the staging contract stable; no change made | Verified |

No critical implementation blocker remains for the single-account read/write
journey.

## High

| Owner | Item | Status |
| --- | --- | --- |
| Flutter | Verify real Supabase session restoration across app restart on a device | Pending |
| Flutter | Registration, confirmation pending/resend, forgot password, reset password | Done |
| Flutter | Deep-link callback config for Android/iOS + Supabase callback predicate | Done; dashboard registration pending |
| Flutter | Account security: email status, password/email change, local/global sign-out | Done |
| Flutter | MFA TOTP enrollment/challenge/removal | Done; backend AAL2 enforcement missing |
| Flutter | Add device-location acquisition instead of manual Algiers defaults | Pending |
| Flutter | Execute the two-account follow/feed/privacy journey | Pending |
| Flutter | Execute live share preview → publish → revoke on a finished session | Pending |
| Flutter | Execute live revision propose → accept/decline | Pending |
| Ops | Register `app.astrogaze.astrogaze://auth-callback` in Supabase Redirect URLs | Pending |
| Ops | Provide an Apple signing identity for physical iPhone install | Pending |
| Ops | Use JDK 17 for Android builds on this host | Done in verification |

## Medium

| Owner | Item | Status |
| --- | --- | --- |
| Flutter | Route/approach preview using `POST /sites/{id}/route` | Pending |
| Flutter | Notification inbox pagination | Pending |
| Flutter | Target and observer search pagination | Pending |
| Flutter | Add regression coverage for equipment create/replace against staging | Pending |
| Backend | Provide a stable confirmed staging test account | Pending |
| Backend | Register a mobile auth redirect/deep link for signup/recovery | Pending (ops/Supabase dashboard) |
| Backend | Enforce AAL2/AMR for MFA-protected operations, if MFA is a security boundary | Pending |
| Backend | Provide an approved account-deletion workflow | Pending |

## Low

| Owner | Item | Status |
| --- | --- | --- |
| Flutter | Registration and password-recovery UI | Pending |
| Flutter | Profile avatar URL editing or image upload | Pending |
| Flutter | Optional equipment-detail GET refresh | Not needed |
| Flutter | Render `Summary.gear` on the summary screen | Optional |
| Backend | Avatar storage/upload, if required | Decision needed |
| Backend | Device push notifications, if required | Not supported |

## Completed in this pass

- Full live API/DTO layer for the consumed contract.
- Supabase auth bootstrap, bearer injection, retry/error mapping.
- Registration, confirmation/resend, forgot/reset password, deep-link routing.
- Account security, MFA TOTP, local/global sign-out, account-deletion status.
- Dashboard, explore, darkness/quiz, plans, recommendations, equipment,
  trips, revisions, sessions, sharing, community, profile, notifications.
- Durable offline event queue with timeout/409/same-UUID regression tests.
- Auto-replay on Flight Deck open and foreground resume.
- IANA observing-time-zone conversion for plan inputs and displays.
- Draft 409 reload UI and test.
- Equipment configuration field preservation and test.
- Authenticated staging read + write journey.
- iOS simulator and Android debug builds.
- Nine integration reports and updated integration map.
