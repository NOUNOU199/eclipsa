# Report 4 — Remaining mock data and hardcoded dynamic values

## Production/staging path

The live path (`StagingApp` → `LiveShell`) does not read `DemoServices`,
`demoCatalog`, `demo_forecast.dart`, the local workspace, or the fake observer.
Every dynamic screen in that path calls FastAPI. There is no silent demo
fallback: a failed API call shows an error panel or message.

The production entry point chooses the demo app only when **both** Supabase
defines are absent (`StagingConfiguration.fromEnvironment() == null`). If only
part of the configuration is supplied, validation fails instead of falling back
to demo mode.

## Remaining demo assets (development-only)

| Path | What remains | Classification |
| --- | --- | --- |
| `lib/shared/demo_services.dart` | Deterministic demo services | Development-only; selected with no staging config |
| `lib/shared/demo_catalog.dart` | Fixed target catalogue | Development-only |
| `lib/shared/demo_forecast.dart` | Synthetic forecast/weather | Development-only |
| `lib/shared/workspace_repository.dart` | Local demo workspace persistence | Development-only |
| `lib/features/home/*`, `missions/*`, `flight_deck/*`, `explore/*`, `community/*`, `profile/*` | Original demo screens still import demo providers | Development-only; not reachable from `LiveShell` |
| `lib/features/staging/staging_sign_in.dart` | “Continue in demo mode” | Only rendered when `accountEnabled == false` |

## Hardcoded defaults in the live path

| Location | Value | Assessment |
| --- | --- | --- |
| `live_explore.dart` | Default search origin `36.7538, 3.0588` | UI convenience; user can edit. No device-location integration yet. |
| `live_plans.dart` | Default plan origin `36.75380, 3.05880` | UI convenience; sent to backend only when the user saves. |
| `live_plans.dart` | Default IANA zone `Africa/Algiers` | Sensible fallback for this staging catalogue; editable and validated by the backend. |
| `live_plans.dart` | Default target `requiredMinutes = 20`, `priority = 3` | Form defaults, not simulated schedule results. |
| `live_plans.dart` | Comparison body `setupMinutes: 20`, `packMinutes: 15`, `candidateLimit: 3` | Request inputs sent to the backend scheduler; not a local schedule. |
| `staging_dashboard.dart` | Metric labels such as “Not set” | Static UI labels. |

## Not a mock-data issue

- `api_models.dart` contains only DTO/decoder logic; no fixtures or fallback
  values are used to replace failed responses.
- `EventSync` never fabricates success; it removes only acknowledged events or
  deterministic 4xx rejects.
- No AI Copilot response is generated in the live path.

## Conclusion

There is no production-facing mock data. Remaining demo code is intentionally
isolated behind the no-configuration demo build. The only unresolved
production-quality gap listed here is the lack of device-location acquisition,
which currently forces manual coordinate entry in Explore and Plans.
