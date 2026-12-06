# AstroGaze staging on the TwentyAcademy VPS

FastAPI and PostgreSQL/PostGIS run in the `astrogaze-staging` Compose project. PostgreSQL has a persistent volume and an internal Docker network with no published port. Caddy connects to `astrogaze-staging-api:8000` on its existing Docker network and terminates HTTPS. Hosted Supabase Auth issues the access tokens used by both clients.

| Item | Current setting |
| --- | --- |
| Release directory on the VPS | `/home/twenty/astrogaze-staging` |
| Staging host | `astrogaze.169-58-65-198.sslip.io` (temporary DNS hostname) |
| API base | `https://astrogaze.169-58-65-198.sslip.io/api/v1` |
| API explorer | [Swagger UI](https://astrogaze.169-58-65-198.sslip.io/docs) |
| Caddy fragment | `/config/astrogaze-staging.caddy` in `twenty-academy-caddy-1` |
| Caddy Docker network | `twenty-academy_default` |
| Auth | [Shared AstroGaze Supabase project](https://supabase.com/dashboard/project/dwzilrdnttspgknrsgyk) |

## Deploy or update

Put a reviewed Git revision, the staging Compose files, and the `data/organizer/` folder in the release directory. Run the commands from its `backend/` directory. On first deploy, create `.env.staging` with mode `600`. Set `ASTROGAZE_DB_PASSWORD` to a generated hex value (`openssl rand -hex 32`), `ASTROGAZE_PROXY_NETWORK` to `twenty-academy_default`, and `CORS_ORIGINS` to the following value. Retain the database password across redeploys. Changing the variable alone does not update an existing PostgreSQL role.

```dotenv
CORS_ORIGINS='["http://localhost:3000","http://localhost:5173","http://localhost:5174","http://127.0.0.1:3000","http://127.0.0.1:5173","http://127.0.0.1:5174"]'
```

Before migrating an existing staging database, take a dump and copy it to approved backup storage with restricted access. Backups contain observer data.

```sh
dc() { docker compose --env-file .env.staging -f deploy/compose.staging.yaml "$@"; }
umask 077
dc exec -T db pg_dump -U astrogaze -d astrogaze -Fc > "astrogaze-$(date -u +%Y%m%dT%H%M%SZ).dump"
```

Build, migrate, and start the API in this order. Run both imports on first deployment or when deploying updated organizer data.

```sh
dc() { docker compose --env-file .env.staging -f deploy/compose.staging.yaml "$@"; }
dc config --quiet
dc build api
dc up -d --wait db
dc run --rm -T --interactive=false api .venv/bin/alembic upgrade head
dc run --rm -T --interactive=false api .venv/bin/python -m app.import_catalog --data-dir ../data/organizer
dc run --rm -T --interactive=false api .venv/bin/python -m app.environment.import_data --data-dir ../data/organizer
dc up -d --wait api
```

## HTTPS and client access

The existing Caddyfile at `/opt/twentyacademy/deploy/Caddyfile` imports `/config/astrogaze-staging.caddy`. The fragment contains a separate site with `reverse_proxy astrogaze-staging-api:8000`. To change hostnames, point the new DNS record to the VPS, update the fragment on Caddy's `/config` volume, validate the full configuration, then reload Caddy. Check the existing TwentyAcademy site after reloading. Update both clients' handoff file after HTTPS verification.

Add website origins to `.env.staging` as exact scheme, hostname, and port values, then run `dc up -d --wait api` to apply the environment change. In the shared Supabase Auth project, allow the callback URLs for any web sign-up or recovery flows and the matching mobile deep links. To test sign-in, use a hosted Supabase test account with a confirmed email that the team controls.

```sh
API=https://astrogaze.169-58-65-198.sslip.io/api/v1
curl -fsS "$API/health"
curl -fsS "$API/openapi.json" -o /dev/null
curl -fsS "$API/targets?q=Andromeda&limit=1"
curl -si -X OPTIONS "$API/me/plans" \
  -H 'Origin: http://localhost:5173' \
  -H 'Access-Control-Request-Method: GET' \
  -H 'Access-Control-Request-Headers: authorization'
curl -fsS "$API/me/plans" -H "Authorization: Bearer $ACCESS_TOKEN"
```

Expect HTTP 200 for health, the schema, the search, the allowed browser preflight, and the authenticated plan read. The plan read without a token should return HTTP 401. For a cross-client check, create a draft on web and open it on Flutter using the same observer account. [Client integration guide](../../CLIENT_INTEGRATION.md)

## Web client

The React build is served on the same VPS at `https://astrogaze-web.169-58-65-198.sslip.io`. A second site block in `/config/astrogaze-staging.caddy` proxies it to the `astrogaze-staging-web` container (`nginx:1.27-alpine`) on the `twenty-academy_default` network. It serves `/home/twenty/astrogaze-staging-web/html` with [web/deploy/nginx.conf](../../web/deploy/nginx.conf). That config serves `.mjs` as JavaScript, which the map's module worker needs. The site's origin is in `CORS_ORIGINS`.

Build from `web/` with the public staging values in `.env.local`, then replace the files and restart the container. The config is mounted as a single file, so a reload alone keeps the old copy.

```sh
npm run build
rsync -a --delete dist/ twenty@169.58.65.198:/home/twenty/astrogaze-staging-web/html/
rsync -a deploy/nginx.conf twenty@169.58.65.198:/home/twenty/astrogaze-staging-web/nginx.conf
ssh twenty@169.58.65.198 docker restart astrogaze-staging-web
```

To receive confirmation and recovery links on the hosted site, add `https://astrogaze-web.169-58-65-198.sslip.io/auth/callback` to the Supabase Auth redirect URLs.
