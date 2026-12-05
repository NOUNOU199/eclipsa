# Report 6 — Backend team requirements

No backend change was made or requested to make the current client work. The
following are genuine gaps or hand-offs.

## Required for currently blocked features

| Requirement | Why Flutter cannot complete it | Suggested backend/ops action |
| --- | --- | --- |
| AI Copilot endpoint | There is no route or response contract in the 41-path OpenAPI. Implementing one in Flutter would fabricate AI output. | Agree on an endpoint, auth rules, request/response schema, and whether it is read-only advice or an action proposal flow. |
| Team-controlled confirmed staging account | Staging has `mailer_autoconfirm = false`; disposable signup needs mailbox confirmation. The pass used a disposable confirmed account, but repeatable CI needs a stable account. | Provide a confirmed test observer and rotate its credentials through a secure secret store. |
| Mobile auth redirect registration | Email confirmation/recovery links must redirect to the app. The client uses `app.astrogaze.astrogaze://auth-callback` by default. | Add this exact URL to Supabase Auth Redirect URLs, or change `SUPABASE_AUTH_REDIRECT_URL` and the native config together. |
| MFA enforcement | TOTP enrollment/challenge is implemented in Flutter, but FastAPI validates only the JWT and does not require AAL2/AMR. | If MFA is a security boundary, validate `aal`/`amr` claims on protected routes. No backend change was made. |
| Account deletion | Supabase deletion needs privileged admin/service-role access; the mobile app must not hold that key and no approved deletion endpoint exists. | Provide a server-side deletion workflow or documented support process. |

## Optional product decisions

| Requirement | Detail |
| --- | --- |
| Profile avatar storage | `PATCH /me/profile` accepts `avatarUrl`, but there is no upload endpoint. If remote image upload is required, provide storage/upload guidance; otherwise the client can accept a URL. |
| Device push notifications | The backend exposes an in-app inbox only. Push would need device-token registration and delivery support. |
| Route/approach data | `POST /sites/{siteId}/route` exists and is sufficient; the missing piece is Flutter UI, not backend support. |

## Contract observations (no change requested)

- `/sites` and `/observers` return bare arrays; `/feed` and
  `/observers/{handle}/activities` return `{items,nextCursor}`. The client
  handles both shapes.
- `/me/equipment` returns a bare list; the client handles it.
- `Summary` includes `gear`, which the client does not currently render, but
  the required `trip/original/accepted/targets/catalogue/events/revisions`
  fields are decoded.
- `GET /me/equipment/{profileId}` is redundant with the list for this client
  and remains unused.
