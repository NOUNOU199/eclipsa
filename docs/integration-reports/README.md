# AstroGaze integration reports

Generated 2026-12-05 for branch `feature/mobile-backend-integration`.

1. [Integration overview](01-overview.md)
2. [Modified Flutter files](02-modified-files.md)
3. [API integration mapping](03-endpoint-mapping.md)
4. [Remaining mock data](04-mock-data.md)
5. [Missing Flutter functionality](05-missing-flutter.md)
6. [Backend team requirements](06-backend-requirements.md)
7. [Testing report](07-testing.md)
8. [Backend integrity verification](08-backend-integrity.md)
9. [Final implementation checklist](09-checklist.md)
10. [Authentication and account lifecycle](10-authentication.md)
11. [Workflow audit against AstroGaze_Workflow.pdf](11-workflow-audit.md)

The authoritative screen/endpoint map is
[`../live-integration-map.md`](../live-integration-map.md).

**Validation snapshot:** `flutter analyze` clean; 47 tests passed with 2
opt-in staging tests skipped by default; iOS simulator and Android debug builds
passed with staging defines; authenticated staging read + write journey passed.
