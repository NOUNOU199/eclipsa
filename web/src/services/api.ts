const config = import.meta.env;
const authBase = config.VITE_SUPABASE_URL?.replace(/\/$/, "") + "/auth/v1";
const apiBase = config.VITE_ASTROGAZE_API_BASE_URL?.replace(/\/$/, "");

export class ApiError extends Error {
  readonly status: number;
  constructor(status: number, message: string) {
    super(message);
    this.status = status;
  }
}

export type User = {
  id: string;
  email: string;
  created_at: string;
  user_metadata?: { display_name?: string };
};
export type Session = {
  user: User;
  access_token: string;
  refresh_token: string;
  expires_at?: number;
};
const sessionKey = "astrogaze.supabase.v1";
export function currentSession(): Session | null {
  try {
    const value = JSON.parse(localStorage.getItem(sessionKey) ?? "null");
    return value?.user?.id && value.access_token && value.refresh_token
      ? value
      : null;
  } catch {
    return null;
  }
}
export function setSession(session: Session | null) {
  if (session) localStorage.setItem(sessionKey, JSON.stringify(session));
  else localStorage.removeItem(sessionKey);
}

async function decode<T>(response: Response): Promise<T> {
  if (response.status === 204) return undefined as T;
  const raw = await response.text();
  let data;
  try {
    data = raw ? JSON.parse(raw) : null;
  } catch {
    data = null;
  }
  if (!response.ok) {
    const detail =
      data?.detail ?? data?.msg ?? data?.message ?? data?.error_description;
    throw new ApiError(
      response.status,
      typeof detail === "string"
        ? detail
        : (detail?.message ??
          (Array.isArray(detail)
            ? detail.map((i) => i.msg).join(", ")
            : undefined) ??
          `Request failed (HTTP ${response.status})`),
    );
  }
  return data as T;
}

export async function auth<T>(
  path: string,
  body?: unknown,
  options: { token?: string; method?: string } = {},
) {
  if (!config.VITE_SUPABASE_URL || !config.VITE_SUPABASE_PUBLISHABLE_KEY)
    throw new Error("Supabase configuration is missing.");
  return decode<T>(
    await fetch(authBase + path, {
      method: options.method ?? "POST",
      headers: {
        apikey: config.VITE_SUPABASE_PUBLISHABLE_KEY,
        "Content-Type": "application/json",
        ...(options.token ? { Authorization: "Bearer " + options.token } : {}),
      },
      body: body === undefined ? undefined : JSON.stringify(body),
    }),
  );
}

let renewal: Promise<Session> | undefined;
async function refresh(session: Session) {
  if (!renewal)
    renewal = auth<Session>("/token?grant_type=refresh_token", {
      refresh_token: session.refresh_token,
    })
      .then((next) => {
        if (currentSession()?.refresh_token !== session.refresh_token)
          throw new ApiError(401, "Sign in again to continue.");
        setSession(next);
        return next;
      })
      .catch((error) => {
        if (
          error instanceof ApiError &&
          [400, 401, 403].includes(error.status) &&
          currentSession()?.refresh_token === session.refresh_token
        ) {
          setSession(null);
          window.dispatchEvent(new Event("astrogaze:auth-expired"));
        }
        throw error;
      })
      .finally(() => {
        renewal = undefined;
      });
  return renewal;
}

export async function api<T>(
  path: string,
  options: {
    method?: string;
    body?: unknown;
    public?: boolean;
    signal?: AbortSignal;
  } = {},
) {
  if (!apiBase) throw new Error("AstroGaze API configuration is missing.");
  let session = options.public ? null : currentSession();
  if (!options.public && !session)
    throw new ApiError(401, "Sign in to continue.");
  if (session?.expires_at && session.expires_at <= Date.now() / 1000 + 30)
    session = await refresh(session);
  const send = (token?: string) =>
    fetch(apiBase + path, {
      method: options.method ?? "GET",
      headers: {
        ...(token ? { Authorization: "Bearer " + token } : {}),
        ...(options.body === undefined
          ? {}
          : { "Content-Type": "application/json" }),
      },
      body:
        options.body === undefined ? undefined : JSON.stringify(options.body),
      signal: options.signal,
    });
  let response = await send(session?.access_token);
  if (response.status === 401 && session) {
    const latest = currentSession();
    if (!latest || latest.user.id !== session.user.id)
      throw new ApiError(401, "Sign in again to continue.");
    const next =
      latest.access_token === session.access_token
        ? await refresh(session)
        : latest;
    response = await send(next.access_token);
  }
  return decode<T>(response);
}

export function query(params: Record<string, string | number | boolean>) {
  return new URLSearchParams(
    Object.entries(params).map(([key, value]) => [key, String(value)]),
  ).toString();
}
