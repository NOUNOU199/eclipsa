# AstroGaze

AstroGaze is a Flutter app for planning and logging astronomical observations. On first launch, AstroGaze opens on a 12-second, silent mountain observatory scene. Begin your journey creates an on-device demo profile. Sign in opens the email and password form. Demo builds offer access to the local workspace there. Saved sessions open directly on Home. The catalog and the bundled scene work offline.

The landing artwork combines an original generated night sky and photographic cutouts with an articulated observer pose and a separately pivoted optical tube. Flutter decodes the loop as an animated WebP. A matching still is bundled for reduced motion and playback fallback.

## Run locally

Use Flutter 3.41.2 and Dart 3.11 or a compatible stable SDK. Set up Xcode and an iOS simulator, or the Android SDK and an emulator. From the repository root:

```sh
flutter pub get
flutter devices
flutter run -d <device-id>
```

Run the checks and build a mobile debug app:

```sh
flutter analyze
flutter test
flutter build ios --simulator --debug
flutter build apk --debug
```

Generated Freezed and JSON code is tracked. Regenerate it after editing domain models:

```sh
dart run build_runner build
```

## What changed in V2

- Home follows the selected observation coordinates and shows tonight’s forecast, targets, nearby sites, active and upcoming missions, equipment status, observing history, and community activity.
- Mission availability supports observing now, a fixed window, flexible hours, or an all-night window. Setup time reduces the available interval. A return deadline caps the plan, and road travel must be verified separately.
- Target preferences include duration, priority and a must-see flag. Candidate assessment explains environmental conditions, missing data and schedule feasibility, and retains the preliminary schedule for comparison.
- The equipment catalog pre-fills editable specifications from manufacturer sources. Custom gear and reusable setups remain available. [Celestron](https://www.celestron.com/products/nexstar-5se-computerized-telescope) · [Sony](https://www.sony.com/electronics/support/e-mount-body-ilce-7-series/ilce-7m3/specifications) · [Sky-Watcher](https://www.skywatcherusa.com/products/star-adventurer-pro-pack)
- Site details use a map preview unless exact-location imagery is available. The astronomical weather view includes an hourly chart, issue time and provenance, and explanations of each reading’s effect on observing.

The new `ObservationForecastRepository` serves hourly data, target outlook and nearby sites. The bundled equipment catalog implements `EquipmentCatalogRepository`. Integrate the corresponding service adapters through Riverpod. Geographic access, elevation, horizon clearance, compatibility scores, real visibility and atmospheric forecasts require authoritative sources. The demo uses an explicit evening fixture for known sites. Arbitrary coordinates preserve full precision and show unavailable local measurements.

## Try the observation workflow

1. Open **Explore**, select any point on the map, and choose **Create mission here**. To see the alternative-location demo, use the **Algiers** marker as your origin.
2. Name the mission, set an observing window, choose at least two targets, and optionally select the bundled refractor profile. Set each target’s priority, duration, and notes in its preferences.
3. Choose **Observe here** or **Find a better location**. Compare the candidates and their preliminary schedules. Select a candidate, review its schedule, and confirm the mission.
4. Review the trip and equipment checklist in the briefing, then start the mission. In Flight Deck, try red mode, log a target, and request a schedule change. Accepting a change creates a new version and keeps the original.
5. Finish the mission, add notes or photos, and publish it to the local demo feed. The publication dialog starts with location coordinates, personal notes, and photos excluded. Sharing exact coordinates requires enabling the setting and opting in for the individual post.

**Profile → Settings → Demo scenarios** changes service responses. The available scenarios cover successful exact evaluation and recommendation, no alternatives, partial visibility, unfavorable weather, failed requests, simulated cloud change, and offline use. The offline scenario disables tile fetching and simulated remote calls. Saved missions and the catalog remain available.

## Implementation and service status

| Area | Available in the app | Awaiting service integration |
| --- | --- | --- |
| Explore | Pan and zoom, exact coordinate selection and handoff, GPS permission, demo location search, catalog and darkness estimator | Geocoding, terrain and elevation lookup, sky brightness and light-pollution overlays |
| Mission planning | Six-step planner, multi-target preferences, reusable or mission-specific equipment, candidate comparison, draft and upcoming missions | Visibility, compatibility, atmospheric and darkness intelligence, alternative-location discovery, ranking and optimization |
| Preparation and Flight Deck | Versioned schedules, equipment checklist, trip details, red night mode, pause/resume, target logging, notes and session completion | Trusted route and ETA, live conditions and replanning. Road distances, routes, and travel times stay unavailable in demo mode. |
| Copilot | Contextual conversations and confirmed action proposals | Assistant responses and proposals from the backend |
| Community and profile | Local demo feed, discovery and follow controls, private session history, equipment CRUD, profile and settings, opt-in publication | Accounts and token exchange, profiles and social sync, media upload, remote notifications |
| Local data | Shared Preferences backs the demo workspace. Profile and session photographs are stored privately on the device and re-encoded before sharing. | A feature-specific store and sync strategy for larger or multi-device datasets |

Device GPS and online OpenStreetMap tiles are real inputs. Candidate scores, observing slots, Bortle examples, and condition values are demonstration fixtures. For arbitrary coordinates there is no demo darkness lookup. The exact point is preserved at full precision throughout the workflow. The red mode dims and colors the interface inside Flight Deck.

## Backend integration

The shared backend is FastAPI under `/api/v1`. Flutter uses the existing Dio client and Riverpod providers. The dedicated Sky darkness screen can read the public `GET /darkness` endpoint. It displays organizer Bortle estimates, atlas brightness, or unavailable coverage based on the response. Builds without an API URL use the bundled fixture.

```sh
flutter run --dart-define=ASTROGAZE_API_BASE_URL=https://astrogaze.169-58-65-198.sslip.io/api/v1
```

Use the existing demo sign-in to try the public darkness read with just the API URL. To open the staging sign-in and dashboard, set `SUPABASE_PUBLISHABLE_KEY` in your shell from the backend team's handoff. Run:

```sh
flutter run \
  --dart-define=ASTROGAZE_API_BASE_URL=https://astrogaze.169-58-65-198.sslip.io/api/v1 \
  --dart-define=SUPABASE_URL=https://dwzilrdnttspgknrsgyk.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY="$SUPABASE_PUBLISHABLE_KEY"
```

On the welcome screen, choose **Sign in** and enter your existing staging account’s email and password. The app checks API health before signing in and reads the account's dashboard from FastAPI. Sign out to switch accounts. The staging dashboard displays saved plans, trip and session summaries, and followed activity. Expand a saved plan to read its latest details from the shared API. Editing plans and executing trips are available in the demo workspace. See the [client integration guide](https://github.com/NOUNOU199/eclipsa/blob/backend-features/CLIENT_INTEGRATION.md) for the shared API contracts.

The map abstraction is in `lib/features/explore/map_services.dart`. Supply a `MapProvider` with a base layer and optional overlay layers, or configure the default tile URL, label, and attribution link with `ASTROGAZE_MAP_TILES_URL`, `ASTROGAZE_MAP_ATTRIBUTION`, and `ASTROGAZE_MAP_ATTRIBUTION_URL`. The default uses OpenStreetMap’s standard online tiles and flutter_map’s native HTTP cache. [Tile usage policy](https://operations.osmfoundation.org/policies/tiles/)

## Asset credits

- Cosmic Cliffs in Carina, NASA, ESA, CSA, and STScI. [ESA/Webb image](https://esawebb.org/images/weic2205a/) · [CC BY 4.0 usage terms](https://esawebb.org/copyright/)
- Andromeda Galaxy, NASA, ESA, J. Dalcanton (University of Washington), B. F. Williams (University of Washington), L. C. Johnson (University of Washington), the PHAT team and R. Gendler. [ESA/Hubble image](https://esahubble.org/images/heic1502a/)
- Orion Nebula, NASA, ESA, M. Robberto (Space Telescope Science Institute/ESA) and the Hubble Space Telescope Orion Treasury Project Team. [ESA/Hubble image](https://esahubble.org/images/heic0601a/)
- Jupiter globe from Cassini images, NASA/JPL/University of Arizona. [NASA JPL image](https://www.jpl.nasa.gov/images/pia02873-high-resolution-globe-of-jupiter/)
- Manrope, The Manrope Project Authors. [SIL Open Font License](assets/fonts/OFL.txt)
- Map data © OpenStreetMap contributors. [Copyright and license](https://www.openstreetmap.org/copyright)
