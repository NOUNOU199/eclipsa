import { auth, currentSession, setSession, type Session, type User } from "../services/api";

const returnKey = "astrogaze.auth.returnTo";

export function rememberAuthReturn(path: string) {
  try {
    const target = new URL(path, location.origin);
    if (target.origin === location.origin && !target.pathname.startsWith("/auth/")) {
      sessionStorage.setItem(returnKey, target.pathname + target.search + target.hash);
    }
  } catch {
    // Sign-in still works when browser storage is unavailable.
  }
}

export function takeAuthReturn() {
  try {
    const path = sessionStorage.getItem(returnKey);
    sessionStorage.removeItem(returnKey);
    if (path) {
      const target = new URL(path, location.origin);
      if (target.origin === location.origin) return target.pathname + target.search + target.hash;
    }
  } catch {
    // Open the dashboard by default.
  }
  return "/dashboard";
}

type Credentials = { email: string; password: string };
export const authService = {
  async signIn(input: Credentials) {
    setSession(await auth<Session>("/token?grant_type=password", input));
  },
  async signUp({name, ...credentials}: Credentials & {name: string}) {
    const redirect = encodeURIComponent(location.origin + "/auth/callback");
    const result = await auth<Partial<Session>>("/signup?redirect_to=" + redirect, { ...credentials, data: { display_name: name } });
    if (result.access_token && result.refresh_token && result.user) {
      setSession(result as Session);
      return true;
    }
    return false;
  },
  async signInWithGoogle() {
    const base = import.meta.env.VITE_SUPABASE_URL;
    if (!base) throw new Error("Supabase configuration is missing.");
    location.assign(base.replace(/\/$/, "") + "/auth/v1/authorize?" +
      new URLSearchParams({ provider: "google", redirect_to: location.origin + "/auth/callback" }));
  },
  async recover(email: string) {
    await auth("/recover?redirect_to=" + encodeURIComponent(location.origin + "/auth/callback"), { email });
  },
  async callback() {
    const hash = new URLSearchParams(location.hash.slice(1));
    const token = hash.get("access_token");
    const refresh = hash.get("refresh_token");
    if (hash.get("error")) throw new Error(hash.get("error_description") || "The sign-in link could not be used.");
    if (!token || !refresh) throw new Error("This sign-in link has no session. Sign in with your password.");
    const user = await auth<User>("/user", undefined, { method: "GET", token });
    const session: Session = { user, access_token: token, refresh_token: refresh, expires_at: Number(hash.get("expires_at")) || undefined };
    history.replaceState(null, "", location.pathname);
    if (hash.get("type") === "recovery") return session;
    setSession(session);
    return null;
  },
  async updatePassword(password: string, token: string) {
    await auth("/user", { password }, { method: "PUT", token });
  },
  async signOut() {
    const session = currentSession();
    setSession(null);
    if (session) await auth("/logout?scope=local", undefined, { token: session.access_token });
  },
};
