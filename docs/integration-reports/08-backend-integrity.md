# Report 8 — Backend integrity verification

## Confirmed unchanged

- **Backend source files:** none created, edited, or deleted. The integration
  branch contains only Flutter paths, tests, docs, and `pubspec` changes.
- **Backend routes/controllers/services:** none modified. The served OpenAPI
  (41 paths, 73 schemas) was used read-only.
- **Backend schemas/models:** none modified.
- **Database/PostGIS:** no schema, model, or data change.
- **Alembic migrations:** none added or edited.
- **Backend dependencies:** none installed or updated. Python/backend package
  files are untouched.
- **Docker/VPS/staging configuration:** none modified.
- **Authentication:** unchanged; the client uses the existing Supabase bearer
  flow.
- **Business logic:** unchanged; planning/scheduling remains server-owned.
- **Backend endpoints:** no contract change requested or made.

## Evidence

- `git status --short --branch` lists only `lib/`, `test/`, `docs/`,
  `pubspec.yaml`, and `pubspec.lock` changes.
- The working branch does not include a `backend/` tree; backend files were
  inspected with `git show origin/backend-features:...` only.
- The staging OpenAPI and `CLIENT_INTEGRATION.md` were read from the remote
  branch/served API, never written back.
- No `backend/` path appears in the branch diff against the integration
  baseline.

## Flutter-only dependencies added

- `timezone` — IANA wall-clock conversion.
- `shared_preferences_platform_interface` (dev only) — in-memory test backend
  for the durable event queue.

Neither is a backend dependency.
