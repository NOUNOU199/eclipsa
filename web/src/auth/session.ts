import { currentSession, setSession } from "../services/api";
export type ObserverSession = {
  name: string;
  email: string;
  joinedAt: string;
};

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
  const user = currentSession()?.user;
  return user ? {name:user.user_metadata?.display_name || nameFromEmail(user.email), email:user.email, joinedAt:user.created_at} : null;
}
export function clearSession() { setSession(null); }

export function handleFromEmail(email: string): string {
  const local = email.split("@")[0] ?? "observer";
  return `@${local.toLowerCase().replace(/[^a-z0-9._-]/g, "") || "observer"}`;
}

export function nameFromEmailAddress(email: string): string {
  return nameFromEmail(email);
}
