import { useCallback, useEffect, useState, type ReactNode } from "react";
import DashboardLayout from "../dashboard/DashboardLayout";

import { api, currentSession } from "../services/api";

export const message = (error: unknown) =>
  error instanceof Error ? error.message : "The request failed.";
export const instant = (value?: string | null, timeZone?: string | null) =>
  value
    ? new Date(value).toLocaleString(undefined, {
        ...(timeZone ? { timeZone, timeZoneName: "short" } : {}),
      })
    : "—";
export const pathId = encodeURIComponent;
export const formData = (event: React.FormEvent<HTMLFormElement>) =>
  Object.fromEntries(new FormData(event.currentTarget)) as Record<
    string,
    string
  >;

export function useLoad<T>(load: () => Promise<T>, deps: readonly unknown[]) {
  const [value, setValue] = useState<T>();
  const [error, setError] = useState("");
  const reload = useCallback(load, deps);
  useEffect(() => {
    let active = true;
    reload().then(
      (data) => {
        if (active) {
          setValue(data);
          setError("");
        }
      },
      (err) => {
        if (active) setError(message(err));
      },
    );
    return () => {
      active = false;
    };
  }, [reload]);
  return { value, setValue, error };
}

export function Shell({
  title,
  children,
  actions,
}: {
  title: string;
  children: ReactNode;
  actions?: ReactNode;
}) {
  const profile = useLoad(
    () =>
      api<{ displayName: string | null; handle: string | null }>("/me/profile"),
    [],
  );
  const displayName =
    profile.value?.displayName ||
    currentSession()?.user.email.split("@")[0] ||
    "Observer";
  return (
    <DashboardLayout
      animate={false}
      observer={{
        displayName,
        handle: profile.value?.handle ? "@" + profile.value.handle : "",
      }}
    >
      <main className="integrated">
        <div className="int-page-heading"><h1>{title}</h1>{actions}</div>
        {children}
      </main>
    </DashboardLayout>
  );
}

export function Result({
  error,
  waiting,
}: {
  error: string;
  waiting?: boolean;
}) {
  return error ? (
    <p role="alert" className="int-error">
      {error}
    </p>
  ) : waiting ? (
    <p role="status">Loading…</p>
  ) : null;
}

export type Named = { id: string; name: string; sourceId?: string };
export type PlanSummary = {
  id: string;
  inputVersion: number;
  createdAt: string;
};
export type Trip = {
  id: string;
  phase: string;
  planId: string;
  comparisonId: string;
  timeZone: string;
  scheduleVersion: number;
  createdAt: string;
  finishedAt: string | null;
  lastEventAt: string | null;
  completed: string[];
  skipped: string[];
  session: {
    id: string;
    startedAt: string;
    endedAt: string | null;
    activeSince: string | null;
    recordedActiveSeconds: number;
  } | null;
  exposure?: Slot | null;
};
export type Slot = {
  kind: string;
  startsAt: string;
  endsAt: string;
  planTargetId: string | null;
};
export type Site = Named & {
  lat: number;
  lon: number;
  accessPoints: Array<{ lat: number; lon: number; name?: string }>;
};
export type Option = {
  id: string;
  rank: number;
  site: Site;
  observedMinutes: number;
  mustSeeScheduled: number;
  priorityCovered: number;
  warnings: string[];
  reasons: string[];
  slots: Slot[];
  baseline: { estimatedBortle: number | null };
  outbound: { durationSeconds: number | null } | null;
};
export type Card = {
  title: string;
  observingDate: string;
  caption: string | null;
  broadRegion: string | null;
  gear: string | null;
  observedTargets: Array<{ name: string; targetId: string }>;
};
export type Activity = {
  id: string;
  author: { handle: string; displayName: string };
  card: Card;
};
export type ActivityPage = { items: Activity[]; nextCursor: string | null };

export function ActivityCard({ card, showTitle = true }: { card: Card; showTitle?: boolean }) {
  return (
    <article>
      {showTitle && <h3>{card.title}</h3>}
      <p>
        {card.observingDate}
        {card.broadRegion ? " · " + card.broadRegion : ""}
      </p>
      {card.caption && <p>{card.caption}</p>}
      {card.gear && <p>{card.gear}</p>}
      <p>
        {card.observedTargets.map((target) => target.name).join(", ") ||
          "No completed targets"}
      </p>
    </article>
  );
}
