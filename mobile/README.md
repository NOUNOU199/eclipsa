# AstroGaze Mobile

Flutter app for Android and iOS. It signs in with the same hosted Supabase project as AstroGaze Web. Both clients send their access token to the same FastAPI API and share application data stored in PostgreSQL/PostGIS on the VPS.

## Run against the VPS

Install Flutter and configure an Android SDK/emulator or Xcode/iOS Simulator. In this directory:

```sh
flutter pub get
cp config/staging.example.json config/staging.local.json
flutter devices
flutter run --dart-define-from-file=config/staging.local.json
```

Fill in `SUPABASE_PUBLISHABLE_KEY` from the AstroGaze Supabase project's API Keys settings before running. Sign in with the same email and password you use on web. The web client handles account creation and password recovery. The time-zone setting supplies the IANA zone for plans first created on mobile. Use the device in that zone when choosing the schedule.

To run the original local demo with its sample records, use `flutter run --dart-define=ASTROGAZE_DEMO=true`. This workspace is separate from the signed-in VPS workspace.

## Shared actions

- Open or edit a saved plan, pick catalogue targets, compare sites with the standard scheduler, and confirm a saved trip.
- Depart, confirm arrival, mark Ready, log targets, pause, resume, review schedule proposals, and finish a session. The pending action retains its original ID and timestamp for a retry.
- Read and mark private notifications. Read the shared feed, discover observers, follow them, and publish a server-generated card after review.
- Read and save personal equipment profiles and edit observer details. The shared API does not expose equipment deletion or a file upload endpoint. Checklists, mission display names, local photos and device preferences stay on the device. Mobile Copilot remains part of the local demo.

For the route contract, see [the shared integration guide](../CLIENT_INTEGRATION.md).

## Code layout

| Path | Contents |
| --- | --- |
| `lib/app/` | App shell and navigation |
| `lib/features/` | Flutter screens and feature controllers |
| `lib/core/` | HTTP client and common widgets |
| `lib/integration/` | Hosted Supabase session and FastAPI adapters |
| `lib/shared/` | Domain models, providers and local demo repositories |
| `test/` | Widget and repository tests |

## Verification

Run `flutter analyze` and `flutter test`. For a two-device check, use a test account on both clients. Save a plan on web and reopen it on mobile. Edit it on mobile and reload it on web. Compare sites, then confirm a trip on either device and check that the other device opens the same accepted schedule.
