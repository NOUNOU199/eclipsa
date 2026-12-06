import { api, currentSession } from "../services/api";
import type { ObservationRequest } from "../observation/types";
import type { ActivityPage, Trip } from "../integration/ui";
import type { DashboardData, EndedTrip, PlanSummary } from "./types";
type RecordTrip = { trip: Trip; site: string; targets: number };
type RecordPlan = {
  comparisonId: string | null;
  id: string;
  createdAt: string;
  editorState: string | null;
  inputVersion?: number;
  canDeleteDraft?: boolean;
  night: string | null;
  instrument: string | null;
  site: string | null;
  targets: number;
};
const date = (v: string | null, zone?: string) =>
  v
    ? new Date(v).toLocaleDateString("en-GB", {
        year: "numeric",
        month: "short",
        day: "numeric",
        timeZone: zone,
      })
    : "Unscheduled";
function ended({ trip, site, targets }: RecordTrip): EndedTrip {
  return {
    id: trip.id,
    siteName: site,
    dateLabel: date(trip.finishedAt, trip.timeZone),
    outcome:
      trip.phase === "finished"
        ? "finished"
        : trip.session
          ? "stoppedEarly"
          : "cancelledBeforeObserving",
    targetsDone: trip.completed.length,
    targetsTotal: targets,
  };
}
export async function getDashboard(_empty = false): Promise<DashboardData> {
  const [d, record, profile] = await Promise.all([
    api<{
      activeTrip: Trip | null;
      latestTrip: Trip | null;
      latestSession: Trip | null;
      followedActivity: ActivityPage;
    }>("/me/dashboard"),
    api<{ plans: RecordPlan[]; trips: RecordTrip[]; followingCount: number }>(
      "/me/observing-record",
    ),
    api<{
      displayName: string | null;
      handle: string | null;
      avatarUrl?: string;
    }>("/me/profile"),
  ]);
  const user = currentSession()!.user,
    displayName =
      profile.displayName ||
      user.user_metadata?.display_name ||
      user.email.split("@")[0];
  const savedPlans = record.plans.map((p): PlanSummary => {
    const r: ObservationRequest | null = p.editorState
      ? JSON.parse(p.editorState)
      : null;
    const where = p.site || r?.fixedSite?.label || r?.start?.label;
    return {
      id: p.id,
      name: where ? where + " observing plan" : "Observing plan",
      location: where,
      dateLabel: date(p.night, r?.start?.timeZone),
      instrument:
        p.instrument === "telescope" ||
        p.instrument === "camera" ||
        p.instrument === "binoculars"
          ? p.instrument
          : "naked eye",
      status: p.comparisonId || r?.status === "frozen" ? "ready" : "draft",
      hasComparison: !!p.comparisonId || r?.status === "frozen",
      comparisonId: p.comparisonId ?? undefined,
      updatedAt: r?.updatedAt ?? p.createdAt,
      targetCount: p.targets,
      inputVersion: p.inputVersion,
      canDeleteDraft: p.canDeleteDraft,
    };
  });
  const history = record.trips.filter((x) => x.trip.finishedAt),
    latest = history.find((x) => x.trip.id === d.latestSession?.id),
    active = record.trips.find((x) => x.trip.id === d.activeTrip?.id);
  return {
    observer: {
      displayName,
      firstName: displayName.split(" ")[0],
      handle: profile.handle ? "@" + profile.handle : "",
      avatarUrl: profile.avatarUrl,
    },
    savedPlans,
    totalPlans: savedPlans.length,
    followingCount: record.followingCount,
    tripHistory: history.map(ended),
    latestTrip: history.length ? ended(history[0]) : null,
    latestSession: latest?.trip.session
      ? {
          id: latest.trip.session.id,
          dateLabel: date(latest.trip.finishedAt, latest.trip.timeZone),
          activeMinutes: Math.round(
            latest.trip.session.recordedActiveSeconds / 60,
          ),
          targetsDone: latest.trip.completed.length,
          targetsTotal: latest.targets,
          skippedTargets: latest.trip.skipped.length,
          recentMinutes: history
            .filter((x) => x.trip.session)
            .slice(0, 10)
            .reverse()
            .map((x) => ({
              label: date(x.trip.finishedAt, x.trip.timeZone),
              minutes: Math.round(x.trip.session!.recordedActiveSeconds / 60),
            })),
        }
      : null,
    resumeTrip: active
      ? {
          id: active.trip.id,
          planId: active.trip.planId,
          planName: active.site + " observing trip",
          siteName: active.site,
          startsAtLabel: date(active.trip.createdAt, active.trip.timeZone),
          state:
            active.trip.phase === "observing"
              ? "observing"
              : active.trip.phase === "paused"
                ? "paused"
                : active.trip.phase === "arrived"
                  ? "setUp"
                  : active.trip.phase === "saved"
                    ? "siteConfirmed"
                    : "travelling",
        }
      : null,
    feed: d.followedActivity.items.map((x) => ({
      id: x.id,
      displayName: x.author.displayName,
      handle: "@" + x.author.handle,
      caption: x.card.caption || x.card.title,
      thumbUrl: "",
      timeLabel: x.card.observingDate,
    })),
    ticker: [
      { label: "Saved plans", value: String(savedPlans.length) },
      { label: "Trips logged", value: String(history.length) },
    ],
    draftProgress: null,
  };
}
