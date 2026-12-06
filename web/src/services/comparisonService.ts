import { Temporal } from "@js-temporal/polyfill";
import { api, currentSession } from "./api";
import type { Saved } from "./draftService";
import type { Option } from "../integration/ui";

type Ranked = {
  site: { id: string; name: string };
  overallScore: number | null;
  explanations: string[];
  hardFailures?: string[];
  slots: { targetName: string | null; startsAt: string; endsAt: string }[];
};
type Engine = {
  comparisonId: string;
  inputVersion: number;
  selected: Ranked | null;
  alternatives: Ranked[];
  warnings: string[];
  modelStatus: {
    model1: string;
    model2Conditions: string;
    model2Lightgbm: string;
  };
  optionIds: Record<string, string>;
};
type Evidence = Option & {
  moonIlluminationPct?: number | null;
  conditions: {
    validAt: string;
    measurements: { cloudCoverPct: number | null } | null;
  }[];
};
type Snapshot = { plan: Saved; options: Evidence[] };

type ComparisonSite = {
  id: string;
  name: string;
  usable: boolean;
  score: number | string | null;
  rank: number;
  minutes: number;
  slots: { targetName: string | null; startsAt: string; endsAt: string }[];
  explanations: string[];
  bortle: number | string;
  cloud: number | null;
  moon: string;
  travelMinutes: number | null;
  readyAt?: string | null;
  finishBy?: string | null;
};

export type ComparisonResult = {
  night: string;
  zone: string;
  comparisonId: string;
  version: number;
  source: "engine" | "backend";
  status: {
    model1: string;
    model2Conditions: string;
    model2Lightgbm: string;
  };
  warnings: string[];
  sites: ComparisonSite[];
};

type BackendComparison = {
  id: string;
  plan: {
    inputVersion: number;
    timeZone: string | null;
    earliestDepartureAt: string | null;
    targets: { id: string; targetId: string }[];
  };
  catalogue: { id: string; name: string }[];
  options: {
    id: string;
    rank: number;
    site: { id: string; name: string };
    baseline: { estimatedBortle: number | null };
    conditions: {
      validAt: string;
      measurements: { cloudCoverPct: number | null } | null;
    }[];
    outbound: { durationSeconds: number | null } | null;
    readyAt?: string | null;
    finishBy?: string | null;
    moonIlluminationPct: number | null;
    observedMinutes: number;
    slots: {
      kind: string;
      planTargetId: string | null;
      startsAt: string;
      endsAt: string;
    }[];
    reasons: string[];
    warnings: string[];
  }[];
  reasons: string[];
};

async function fetchBackendComparison(
  id: string,
  night: string,
  run: string | null,
): Promise<ComparisonResult> {
  const path = "/plans/" + encodeURIComponent(id);
  let comparison: BackendComparison;
  if (run) {
    comparison = await api<BackendComparison>(
      path + "/recommendations/" + encodeURIComponent(run),
    );
  } else {
    const plan = await api<Saved>(path);
    const today = Temporal.Now.plainDateISO(plan.timeZone ?? "UTC");
    const weather = night && Temporal.PlainDate.compare(night, today) < 0 ? "organizer" : "live";
    const nightQuery = night ? "?" + new URLSearchParams({ nightDate: night }) : "";
    comparison = await api<BackendComparison>(path + "/recommendations" + nightQuery, {
      method: "POST",
      body: {
        expectedVersion: plan.inputVersion,
        weather,
        packMinutes: 10,
        candidateLimit: 3,
      },
    });
  }

  const zone = comparison.plan.timeZone ?? "UTC";
  const catalogue = new Map(comparison.catalogue.map((item) => [item.id, item.name]));
  const targetNames = new Map(
    comparison.plan.targets.map((target) => [
      target.id,
      catalogue.get(target.targetId) ?? "Requested target",
    ]),
  );
  const sites: ComparisonSite[] = comparison.options.map((option) => {
    const firstObservation = option.slots.find((slot) => slot.kind === "observe");
    const hour = firstObservation?.startsAt.slice(0, 13);
    const conditions = hour
      ? option.conditions.find((condition) => condition.validAt.slice(0, 13) === hour)
      : undefined;
    return {
      id: option.id,
      name: option.site.name,
      usable: option.observedMinutes > 0,
      score: null,
      rank: option.rank,
      readyAt: option.readyAt,
      finishBy: option.finishBy,
      minutes: option.observedMinutes,
      slots: option.slots
        .filter((slot) => slot.kind === "observe")
        .map((slot) => ({
          targetName: slot.planTargetId
            ? targetNames.get(slot.planTargetId) ?? null
            : null,
          startsAt: slot.startsAt,
          endsAt: slot.endsAt,
        })),
      explanations: [...option.reasons, ...option.warnings],
      bortle: option.baseline.estimatedBortle ?? "Unknown",
      cloud: conditions?.measurements?.cloudCoverPct ?? null,
      moon:
        option.moonIlluminationPct == null
          ? "Unknown"
          : Math.round(option.moonIlluminationPct) + "%",
      travelMinutes:
        option.outbound?.durationSeconds == null
          ? null
          : Math.round(option.outbound.durationSeconds / 60),
    };
  });

  return {
    night: comparison.plan.earliestDepartureAt
      ? Temporal.Instant.from(comparison.plan.earliestDepartureAt)
          .toZonedDateTimeISO(zone)
          .toPlainDate()
          .toString()
      : night,
    zone,
    comparisonId: comparison.id,
    version: comparison.plan.inputVersion,
    source: "backend" as const,
    status: {
      model1: "NOT_USED",
      model2Conditions: "NOT_USED",
      model2Lightgbm: "NOT_USED",
    },
    warnings: [...new Set([
      ...comparison.reasons,
      ...comparison.options.flatMap((option) => option.warnings),
    ])],
    sites,
  };
}

async function fetchComparison(
  id: string,
  night: string,
  run: string | null,
): Promise<ComparisonResult> {
  const path = "/plans/" + encodeURIComponent(id);
  const params = new URLSearchParams(
    run ? { comparisonId: run } : { nightDate: night },
  );
  let engine = await api<Engine | null>(path + "/best-plan?" + params);
  if (!engine) {
    if (run) return fetchBackendComparison(id, night, run);
    const plan = await api<Saved>(path);
    engine = await api<Engine>(path + "/best-plan?save=true&" + params, {
      method: "POST",
      body: {
        expectedVersion: plan.inputVersion,
        packMinutes: 10,
        weather: "live",
      },
    });
  }
  const saved = await api<Snapshot>(
    path + "/recommendations/" + engine.comparisonId,
  );
  const zone = saved.plan.timeZone ?? "UTC";
  const ranked = [
    ...(engine.selected ? [engine.selected] : []),
    ...engine.alternatives,
  ];
  const sites: ComparisonSite[] = ranked.map((candidate, index) => {
    const option = saved.options.find(
      (item) => item.id === engine.optionIds[candidate.site.id],
    );
    if (!option) throw Error("The saved site option is unavailable.");
    const startsAt = candidate.slots[0]?.startsAt;
    const firstHour = startsAt?.slice(0, 13);
    const conditions = firstHour
      ? option.conditions.find((c) => c.validAt.slice(0, 13) === firstHour)
      : undefined;
    return {
      id: option.id,
      name: candidate.site.name,
      usable: option.observedMinutes > 0,
      score:
        candidate.overallScore === null
          ? "—"
          : Math.round(candidate.overallScore * 100),
      rank: index + 1,
      minutes: option.observedMinutes,
      slots: candidate.slots,
      explanations: [
        ...(candidate.hardFailures ?? []),
        ...candidate.explanations,
      ],
      bortle: option.baseline.estimatedBortle ?? "Unknown",
      cloud: conditions?.measurements?.cloudCoverPct ?? null,
      moon:
        option.moonIlluminationPct == null
          ? "Unknown"
          : Math.round(option.moonIlluminationPct) + "%",
      travelMinutes:
        option.outbound?.durationSeconds == null
          ? null
          : Math.round(option.outbound.durationSeconds / 60),
    };
  });
  return {
    night: saved.plan.earliestDepartureAt
      ? Temporal.Instant.from(saved.plan.earliestDepartureAt)
          .toZonedDateTimeISO(zone)
          .toPlainDate()
          .toString()
      : night,
    zone,
    comparisonId: engine.comparisonId,
    version: engine.inputVersion,
    source: "engine" as const,
    status: engine.modelStatus,
    warnings: engine.warnings,
    sites,
  };
}

const pending = new Map<string, Promise<ComparisonResult>>();
export function comparisonFor(
  id: string,
  night: string,
  run: string | null = null,
  source: "engine" | "backend" = "engine",
) {
  const key = [currentSession()?.user.id, id, night, run, source].join("/");
  const existing = pending.get(key);
  if (existing) return existing;
  const work = (source === "backend"
    ? fetchBackendComparison(id, night, run)
    : fetchComparison(id, night, run)
  ).finally(() =>
    pending.delete(key),
  );
  pending.set(key, work);
  return work;
}
