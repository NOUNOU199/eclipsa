/** Pure time/date helpers. All wall-clock values are local strings. */

export function parseTimeToMinutes(value: string | null): number | null {
  if (!value) return null;
  const match = /^(\d{2}):(\d{2})$/.exec(value);
  if (!match) return null;
  const hours = Number(match[1]);
  const minutes = Number(match[2]);
  if (hours > 23 || minutes > 59) return null;
  return hours * 60 + minutes;
}

export function minutesToTime(value: number): string {
  const normalized = ((value % 1440) + 1440) % 1440;
  const hours = Math.floor(normalized / 60);
  const minutes = normalized % 60;
  return `${String(hours).padStart(2, "0")}:${String(minutes).padStart(2, "0")}`;
}

/**
 * Window between departure and return. A return earlier than departure is
 * interpreted as the next calendar day (midnight crossing), never an error.
 */
export function windowMinutes(
  departure: string | null,
  returnHome: string | null
): number | null {
  const start = parseTimeToMinutes(departure);
  const end = parseTimeToMinutes(returnHome);
  if (start === null || end === null) return null;
  let span = end - start;
  if (span <= 0) span += 1440;
  return span;
}

export function crossesMidnight(
  departure: string | null,
  returnHome: string | null
): boolean {
  const start = parseTimeToMinutes(departure);
  const end = parseTimeToMinutes(returnHome);
  if (start === null || end === null) return false;
  return end <= start;
}

export function formatMinutes(value: number | null): string {
  if (value === null || Number.isNaN(value)) return "—";
  const hours = Math.floor(value / 60);
  const mins = Math.round(value % 60);
  if (hours <= 0) return `${mins} min`;
  if (mins === 0) return `${hours} h`;
  return `${hours} h ${mins} min`;
}

export function formatDurationShort(value: number): string {
  return `${value} min`;
}

/** Toggles one ISO date without implying a range. Returns a sorted copy. */
export function toggleSelectedDate(dates: string[], iso: string): string[] {
  return dates.includes(iso)
    ? dates.filter((date) => date !== iso)
    : [...dates, iso].sort();
}

export function todayISO(): string {
  const now = new Date();
  const year = now.getFullYear();
  const month = String(now.getMonth() + 1).padStart(2, "0");
  const day = String(now.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

export function isoToDate(iso: string): Date {
  const [year, month, day] = iso.split("-").map(Number);
  return new Date(year, month - 1, day);
}

export function dateToISO(date: Date): string {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, "0");
  const day = String(date.getDate()).padStart(2, "0");
  return `${year}-${month}-${day}`;
}

export function isPastDate(iso: string, now = new Date()): boolean {
  const date = isoToDate(iso);
  const today = new Date(now.getFullYear(), now.getMonth(), now.getDate());
  return date.getTime() < today.getTime();
}

export function formatDateChip(iso: string, locale?: string): string {
  const date = isoToDate(iso);
  return new Intl.DateTimeFormat(locale, {
    weekday: "short",
    day: "2-digit",
    month: "short",
  }).format(date);
}

export function formatDateLong(iso: string, locale?: string): string {
  return new Intl.DateTimeFormat(locale, {
    weekday: "short",
    day: "2-digit",
    month: "short",
    year: "numeric",
  }).format(isoToDate(iso));
}

export function formatDateTime(
  iso: string,
  timeZone?: string,
  locale?: string
): string {
  const date = new Date(iso);
  return new Intl.DateTimeFormat(locale, {
    weekday: "short",
    day: "2-digit",
    month: "short",
    hour: "2-digit",
    minute: "2-digit",
    timeZone,
  }).format(date);
}

export function formatZoneOffset(
  timeZone: string,
  at = new Date(),
  locale?: string
): string {
  if (timeZone === "UTC") return "UTC+00:00";
  try {
    const parts = new Intl.DateTimeFormat(locale, {
      timeZone,
      timeZoneName: "longOffset",
    }).formatToParts(at);
    const name = parts.find((part) => part.type === "timeZoneName")?.value;
    return name?.replace("GMT", "UTC") ?? timeZone;
  } catch {
    return timeZone;
  }
}

export function relativeSavedLabel(iso: string, now = Date.now()): string {
  const then = new Date(iso).getTime();
  if (Number.isNaN(then)) return "just now";
  const seconds = Math.max(0, Math.round((now - then) / 1000));
  if (seconds < 45) return "just now";
  const minutes = Math.round(seconds / 60);
  if (minutes < 60) return `${minutes} min ago`;
  const hours = Math.round(minutes / 60);
  if (hours < 24) return `${hours} h ago`;
  const days = Math.round(hours / 24);
  return `${days} d ago`;
}
