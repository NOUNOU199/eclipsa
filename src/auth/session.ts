export type ObserverSession = {
  name: string;
  email: string;
  joinedAt: string;
};

const SESSION_KEY = "astrogaze.session.v1";

function nameFromEmail(email: string): string {
  const local = email.split("@")[0] ?? "";
  const cleaned = local.replace(/[._-]+/g, " ").trim();
  if (!cleaned) return "Observer";
  return cleaned
    .split(" ")
    .filter(Boolean)
    .map((part) => part[0].toUpperCase() + part.slice(1))
    .join(" ");
}

export function getSession(): ObserverSession | null {
  try {
    const raw = window.localStorage.getItem(SESSION_KEY);
    if (!raw) return null;
    const parsed = JSON.parse(raw) as unknown;
    if (
      parsed &&
      typeof parsed === "object" &&
      "name" in parsed &&
      "email" in parsed
    ) {
      const value = parsed as Partial<ObserverSession>;
      if (typeof value.name === "string" && typeof value.email === "string") {
        return {
          name: value.name,
          email: value.email,
          joinedAt:
            typeof value.joinedAt === "string"
              ? value.joinedAt
              : new Date().toISOString(),
        };
      }
    }
  } catch {
    /* storage unavailable or corrupt */
  }
  return null;
}

export function saveSession(name: string, email: string): ObserverSession {
  const session: ObserverSession = {
    name: name.trim() || nameFromEmail(email),
    email: email.trim(),
    joinedAt: new Date().toISOString(),
  };
  try {
    window.localStorage.setItem(SESSION_KEY, JSON.stringify(session));
  } catch {
    /* ignore storage quota / privacy mode */
  }
  return session;
}

export function clearSession(): void {
  try {
    window.localStorage.removeItem(SESSION_KEY);
  } catch {
    /* ignore */
  }
}

export function handleFromEmail(email: string): string {
  const local = email.split("@")[0] ?? "observer";
  return `@${local.toLowerCase().replace(/[^a-z0-9._-]/g, "") || "observer"}`;
}

export function nameFromEmailAddress(email: string): string {
  return nameFromEmail(email);
}
