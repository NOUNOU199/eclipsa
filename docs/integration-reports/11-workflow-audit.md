# Report 11 — Workflow audit against AstroGaze_Workflow.pdf

Audited against the 8-page observer workflow (A–G). Current branch has the live
staging app running on the iOS simulator. `flutter analyze` is clean and
`flutter test` passes 47 tests (2 optional staging tests skipped by default).

## Fixed during this audit

| Workflow | Issue found | Fix |
| --- | --- | --- |
| A3 / A4 | Dashboard showed active/latest trips and saved plans but could not reopen them. | Active trip, latest trip, latest session, and saved plans now navigate to their live detail screens. |
| B2 | No UI field for transport/access needs even though the backend accepts `accessNeeds`. | Added an access-needs field to plan inputs and PATCH. |
| B3 | Target technique could not be edited after adding a target. | Added visual/photo technique to the target editor and PATCH. |
| C5 | Comparison did not show the return route or walking time. | Added inbound route duration/distance and walk minutes. |
| D1 | Saved trips only offered **Depart**; the workflow requires skipping the drive when already on site. | Added **Already there**, which sends the backend-supported `arrive` event from `saved`. |
| E1/E2 | Live gear advice (`equipmentActions`) and dew/gust details were decoded but never displayed. | Added gear advice and dew/gust lines to the Flight Deck. |
| E4 | A queued offline event showed a timeout error and then invalidated the live snapshot, making the field screen unusable offline. | Queued timeout/offline/5xx actions now show “saved on this device”, keep the last live snapshot visible, and report pending events. |
| G3 | Trip summary did not show the original schedule, completed targets, or skipped targets. | Added original schedule and target-outcome sections to the summary. |
| A3/B1/C1 | Location fields were manual latitude/longitude only; there was no map. | Added a live OpenStreetMap picker with tap-to-place, “use my location”, and map buttons in Explore site search, darkness lookup, plan origin, and the site-search dialog. |
| A5 | No shortcut from darkness lookup to a new plan. | Added **Plan from this location**, which creates a draft with the selected origin. |
| C5/A5 | No spot-first suitability check for a chosen point. | Added **Evaluate this spot**: map point/site → target/time/gear → backend plan + recommendation → suitable options, reasons, and nearby fallback. |
| B3 | No target event-window constraint editor. | Added event window start/end pickers with clear actions and backend PATCH. |

## Workflow status

| Step | Status | Notes |
| --- | --- | --- |
| A1–A5 Enter, register/sign in, dashboard, restore, darkness | Mostly complete | Auth lifecycle, dashboard resume, map picking, and **Plan from this location** now work. |
| B1 Night, time zone, departure/finish/return | Complete | Date/time fields and IANA-zone conversion are implemented. |
| B2 Origin, travel, access needs | Complete, except live transport | Added access needs. No transport-mode selector. |
| B3 Targets, priority, technique, duration | Partial | Technique and event windows are editable. “Suggest targets from a goal” remains missing. |
| B4 Equipment | Partial | Presets and personal profiles work. One-off gear editing inside the plan is missing. |
| B5 Validate/save draft | Complete | Backend validation and versioned draft saves work. |
| C1–C4 Site comparison and schedule generation | Partial | Backend-driven options, route, inbound/walk now shown. Assessments, target order, missed-target reasons, access points, and explicit “unknown access” labels are not surfaced. |
| C5 Compare and decide | Partial | Spot-first evaluation is now available with fixed-point and nearby fallback. Full assessment breakdown remains to be surfaced. |
| D1 Confirm site/start trip/cache route | Partial | Trip creation works. Route and pointing table are not cached locally for offline use. |
| D2 GPS journey | Missing | No location permission, live GPS policy, or automatic arrival. Manual actions work. |
| D3 Confirm arrival | Complete | Manual arrive/reach-parking events work; added “Already there”. |
| D4 Ready and setup checks | Partial | Ready event works. No in-trip gear update or re-feasibility check. |
| D5 Recalculate remaining plan | Partial | Revisions can be proposed/accepted/declined; not automatically triggered after Ready. |
| E1 Now/Next/pointing/time left/gear advice | Partial | All displayed except offline cached schedule. Gear advice now shown. |
| E2 Conditions/dew/gusts | Partial | Summary, age, dew point, and gusts shown. Source/time/units are only shown in site evidence, not all field contexts. |
| E3 Record outcomes | Complete | Complete, skip, pause, exposure, note, obstruction. |
| E4 Durable event sync | Partial | Queue is durable and ordered. UI is not optimistic: an offline start/finish is not reflected until sync, so repeated taps can queue duplicate logical actions. |
| E5 Continue/finish | Complete | Finish/cancel/resume flows exist with exposure guards. |
| F1–F5 Replan | Partial | Revision propose/accept/decline exists. Automatic triggers for late arrival/weather/obstruction and a side-by-side old/new revision diff are missing. |
| G1 Choose outcome | Complete | Finish/cancel with confirmation. |
| G2 Close trip/summary | Complete | Summary loads; offline close event uses the same queue. |
| G3 History | Partial | Original schedule and outcomes now shown. “Plan again with old gear/targets” and delete-history are missing. |
| G4 Return/sign out | Complete | Dashboard/Profile return and clear sign-out. |

## Highest-priority remaining gaps

1. **No GPS/live journey tracking** for D2. Manual arrival is the fallback, but
   the workflow specifically requires location permission and consistent fixes.
2. **No offline cache of accepted schedule/route/pointing** for D1/E1. Only trip
   events are queued; opening the Flight Deck without network fails.
3. **No optimistic local trip state** for queued events. Offline actions wait for
   sync before the UI reflects them.
4. **No automatic replan trigger** after Ready/obstruction/weather changes.
   Users must request a revision manually.
5. **No full comparison evidence UI**: assessments, missed targets, target order,
   access points, and unknown-access labels are decoded only partially or not at
   all.
6. **Missing target goal suggestions and event-window constraints** in B3.
7. **No one-off gear editing inside the plan**; users must create an equipment
   profile first.
8. **No “plan again”/delete-history actions** in G3. The backend has no delete
   endpoint, so delete-history cannot be completed safely.
9. **No “plan from this darkness location” shortcut** in A5.
10. **MFA backend enforcement** is still missing: the app can enroll/challenge
    TOTP, but FastAPI does not require AAL2.

## Verification

- `flutter analyze`: clean.
- `flutter test`: 47 passed, 2 skipped.
- iOS simulator: integrated staging app launches.
- Latest workflow fixes are in the working tree and not committed.
