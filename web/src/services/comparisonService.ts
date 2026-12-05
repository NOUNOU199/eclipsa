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
  confidenceLimitations?: string[];
  dataSources?: string[];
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

async function fetchComparison(id: string, night: string, run: string | null) {
  const path = "/plans/" + encodeURIComponent(id);
  const params = new URLSearchParams(
    run ? { comparisonId: run } : { nightDate: night },
  );
  let engine = await api<Engine | null>(path + "/best-plan?" + params);
  if (!engine) {
    if (run) throw Error("Saved comparison is unavailable.");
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
  const sites = ranked.map((candidate) => {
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
      minutes: option.observedMinutes,
      slots: candidate.slots,
      hardFailures: candidate.hardFailures ?? [],
      explanations: candidate.explanations,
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
    status: engine.modelStatus,
    warnings: engine.warnings,
    confidenceLimitations: engine.confidenceLimitations ?? [],
    dataSources: engine.dataSources ?? [],
    sites,
  };
}

const pending = new Map<string, ReturnType<typeof fetchComparison>>();
export function comparisonFor(
  id: string,
  night: string,
  run: string | null = null,
) {
  const key = [currentSession()?.user.id, id, night, run].join("/");
  const existing = pending.get(key);
  if (existing) return existing;
  const work = fetchComparison(id, night, run).finally(() =>
    pending.delete(key),
  );
  pending.set(key, work);
  return work;
}
export type ComparisonResult = Awaited<ReturnType<typeof fetchComparison>>;
