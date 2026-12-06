import { Temporal } from "@js-temporal/polyfill";
import { api, currentSession } from "./api";
import { createEmptyRequest, makeArea, makeTarget } from "../observation/defaults";
import type { ObservationRequest } from "../observation/types";
import { configuration, fromGear, type Gear } from "./equipmentProfileService";
export type Saved = {
  id: string;
  createdAt: string;
  inputVersion: number;
  editorState: string | null;
  origin: { lat: number; lon: number } | null;
  timeZone: string | null;
  earliestDepartureAt: string | null;
  latestReturnAt: string | null;
  latestFinishAt: string | null;
  candidateNights?: { earliestDepartureAt: string }[];
  accessNeeds?: string | null;
  maxTravelMinutes: number | null;
  siteSelection: {
    mode: string;
    siteId?: string;
    radiusKm?: number;
    areas?: { lat: number; lon: number; radiusKm: number }[];
  } | null;
  currentGearId: string | null;
  gearSnapshots: { id: string; configuration: Gear }[];
  targets: {
    id: string;
    targetId: string;
    priority: number;
    mustSee: boolean;
    requiredMinutes: number;
    technique: string;
  }[];
};
const versions = new Map<string, Saved>();
const key = (id: string) => currentSession()?.user.id + "/" + id;
const queue = new Map<string, Promise<void>>();
export function editor(p: Saved) {
  let r = createEmptyRequest();
  if (p.editorState) r = JSON.parse(p.editorState);
  return { ...r, id: p.id };
}
async function load(id: string) {
  const p = await api<Saved>("/plans/" + id);
  versions.set(key(id), p);
  const r = editor(p);
  if (!p.editorState) {
    const zone = p.timeZone ?? "UTC";
    if (p.origin)
      r.start = {
        lat: p.origin.lat,
        lng: p.origin.lon,
        label: "Departure point",
        timeZone: zone,
        source: "map",
      };
    if (p.earliestDepartureAt) {
      const dt = Temporal.Instant.from(
        p.earliestDepartureAt,
      ).toZonedDateTimeISO(zone);
      r.dates = [dt.toPlainDate().toString()];
      r.earliestDeparture = dt.toPlainTime().toString().slice(0, 5);
    }
    if (p.candidateNights?.length) {
      r.dates = p.candidateNights.map(({ earliestDepartureAt }) =>
        Temporal.Instant.from(earliestDepartureAt).toZonedDateTimeISO(zone).toPlainDate().toString()
      );
    }
    const deadline = p.latestReturnAt ?? p.latestFinishAt;
    if (deadline)
      r.latestReturnHome = Temporal.Instant.from(deadline)
        .toZonedDateTimeISO(zone)
        .toPlainTime()
        .toString()
        .slice(0, 5);
    r.maxTravelMinutesOneWay = p.maxTravelMinutes;
    const g = p.gearSnapshots.find((x) => x.id === p.currentGearId);
    if (g) r.equipment = fromGear(g.configuration);
    if (p.siteSelection?.siteId) {
      const s = await api<{ lat: number; lon: number; name: string }>(
        "/sites/" + p.siteSelection.siteId,
      );
      r.searchMode = "fixed_site";
      r.fixedSite = {
        siteId: p.siteSelection.siteId,
        label: s.name,
        lat: s.lat,
        lng: s.lon,
      };
    } else if (p.siteSelection?.areas?.length) {
      r.searchMode = "around_areas";
      r.areas = p.siteSelection.areas.map(({lat, lon, radiusKm}, index) =>
        makeArea({lat, lng: lon, radiusKm, label: 'Preferred area ' + (index + 1), source: 'map'})
      );
    } else r.searchMode = "anywhere_within_travel_limit";
    r.targets = await Promise.all(
      p.targets.map(async (t) => {
        const obj = await api<{ name: string; commonName: string | null; sourceId: string }>(
          "/targets/" + t.targetId,
          { public: true },
        );
        return {
          ...makeTarget({
            name: obj.commonName ?? obj.name,
            category: "other",
            catalogueId: obj.sourceId,
            apiTargetId: t.targetId,
          }),
          id: t.id,
          priority: t.mustSee ? ("must" as const) : t.priority <= 2 ? ("optional" as const) : ("important" as const),
          durationMin: t.requiredMinutes,
          technique:
            t.technique === "photo"
              ? ("photography" as const)
              : ("visual" as const),
        };
      }),
    );
  }
  return r;
}
function inputs(r: ObservationRequest) {
  const frozen = r.status === "frozen",
    day = r.dates.slice().sort()[0],
    zone = r.start?.timeZone ?? "UTC";
  if (r.dates.length > 7) throw Error("Choose up to seven observing nights.");
  if (frozen && r.targets.some((t) => !t.apiTargetId || t.technique === "both"))
    throw Error(
      "Each model target needs a catalogue match and one observing technique.",
    );
  const date = day ? Temporal.PlainDate.from(day) : null;
  const stamp = (time: string | null, next = false) =>
    date && time
      ? date
          .add({ days: next ? 1 : 0 })
          .toPlainDateTime(time)
          .toZonedDateTime(zone)
          .toInstant()
          .toString()
      : null;
  const targets = r.targets
    .filter((t) => t.apiTargetId)
    .map((t) => ({
      targetId: t.apiTargetId!,
      technique: t.technique === "photography" ? "photo" : "visual",
      priority: t.priority === "must" ? 5 : t.priority === "important" ? 3 : 1,
      mustSee: t.priority === "must",
      requiredMinutes: t.durationMin,
      eventWindowStart: t.eventWindow?.start
        ? Temporal.PlainDateTime.from(t.eventWindow.start)
            .toZonedDateTime(zone)
            .toInstant()
            .toString()
        : null,
      eventWindowEnd: t.eventWindow?.end
        ? Temporal.PlainDateTime.from(t.eventWindow.end)
            .toZonedDateTime(zone)
            .toInstant()
            .toString()
        : null,
    }));
  return {
    candidateNights:
      r.earliestDeparture && r.latestReturnHome
        ? r.dates.map((d) => {
            const start = Temporal.PlainDate.from(d);
            const end = start.add({
              days: r.latestReturnHome! <= r.earliestDeparture! ? 1 : 0,
            });
            return {
              earliestDepartureAt: start
                .toPlainDateTime(r.earliestDeparture!)
                .toZonedDateTime(zone)
                .toInstant()
                .toString(),
              latestReturnAt: end
                .toPlainDateTime(r.latestReturnHome!)
                .toZonedDateTime(zone)
                .toInstant()
                .toString(),
            };
          })
        : [],
    editorState: JSON.stringify(r),
    origin: r.start ? { lat: r.start.lat, lon: r.start.lng } : null,
    timeZone: zone,
    earliestDepartureAt: stamp(r.earliestDeparture),
    latestReturnAt: stamp(
      r.latestReturnHome,
      !!r.earliestDeparture &&
        !!r.latestReturnHome &&
        r.latestReturnHome <= r.earliestDeparture,
    ),
    maxTravelMinutes: r.maxTravelMinutesOneWay,
    siteSelection:
      r.searchMode === "fixed_site"
        ? r.fixedSite?.siteId
          ? { mode: "fixed", siteId: r.fixedSite.siteId }
          : r.fixedSite
            ? {
                mode: "privatePin",
                lat: r.fixedSite.lat,
                lon: r.fixedSite.lng,
                name: r.fixedSite.label,
              }
            : null
        : {
            mode: "nearby",
            radiusKm: 150,
            areas:
              r.searchMode === "around_areas"
                ? r.areas.map((area) => ({
                    lat: area.lat,
                    lon: area.lng,
                    radiusKm: area.radiusKm,
                  }))
                : [],
          },
    gear: r.equipment.type
      ? { configuration: configuration(r.equipment) }
      : null,
    targets,
  };
}
async function write(r: ObservationRequest, k: string) {
  const prev = versions.get(k),
    body = inputs(r);
  if (prev?.editorState === body.editorState) return;
  if (!prev) {
    versions.set(
      k,
      await api<Saved>("/plans", {
        method: "POST",
        body: { ...body, clientId: r.id },
      }),
    );
    return;
  }
  const edits = body.targets.flatMap((t) => {
    const old = prev.targets.find((s) => s.targetId === t.targetId);
    if (!old) return [];
    const { targetId, ...fields } = t;
    void targetId;
    return [{ ...fields, id: old.id }];
  });
  const patch: Record<string, unknown> = {
    ...body,
    expectedVersion: prev.inputVersion,
    targets: {
      add: body.targets.filter(
        (t) => !prev.targets.some((s) => s.targetId === t.targetId),
      ),
      edit: edits,
      remove: prev.targets
        .filter((t) => !body.targets.some((s) => s.targetId === t.targetId))
        .map((s) => s.id),
    },
  };
  if (prev.latestFinishAt && !prev.latestReturnAt) {
    patch.latestFinishAt = body.latestReturnAt;
    patch.latestReturnAt = null;
    patch.candidateNights = body.candidateNights.map(({ latestReturnAt, ...night }) => ({
      ...night, latestFinishAt: latestReturnAt,
    }));
  }
  if (prev.editorState) {
    const before = inputs(editor(prev));
    for (const field of ["gear", "siteSelection"] as const)
      if (JSON.stringify(before[field]) === JSON.stringify(body[field]))
        delete patch[field];
  }
  versions.set(
    k,
    await api<Saved>("/plans/" + r.id, { method: "PATCH", body: patch }),
  );
}
export const draftService = {
  load,
  save(r: ObservationRequest) {
    const k = key(r.id);
    const next = (queue.get(k) ?? Promise.resolve())
      .catch(() => {})
      .then(() => write(r, k));
    queue.set(k, next);
    return next;
  },
  async list() {
    const plans = await api<{ id: string }[]>("/me/plans?limit=100");
    return Promise.all(plans.map((p) => load(p.id)));
  },
};
