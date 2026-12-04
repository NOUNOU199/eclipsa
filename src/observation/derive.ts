import type {
  ObservationRequest,
  SectionId,
  SectionStatus,
  ValidationIssue,
} from "./types";
import { S } from "./strings";
import {
  formatDateLong,
  formatMinutes,
  formatZoneOffset,
  windowMinutes,
} from "./time";

export const SECTIONS: { id: SectionId; number: string; title: string }[] = [
  { id: "targets", number: "01", title: S.targets.title },
  { id: "locations", number: "02", title: S.locations.title },
  { id: "dates", number: "03", title: S.dates.title },
  { id: "transport", number: "04", title: S.transport.title },
  { id: "equipment", number: "05", title: S.equipment.title },
  { id: "notes", number: "06", title: S.notes.title },
  { id: "review", number: "07", title: S.review.title },
];

const UNKNOWN_LABELS: Record<string, string> = {
  "equipment.telescope": "Telescope technical details",
  "equipment.telescope.mount": "Telescope mount type",
  "equipment.telescope.tracking": "Mount tracking capability",
  "equipment.telescope.aperture": "Telescope aperture",
  "equipment.telescope.focalLength": "Telescope focal length",
  "equipment.telescope.slew": "Slew or movement limits",
  "equipment.telescope.meridian": "Meridian-flip constraints",
  "equipment.binoculars": "Binocular details",
  "equipment.binoculars.magnification": "Binocular magnification",
  "equipment.binoculars.objective": "Binocular objective diameter",
  "equipment.camera": "Camera technical details",
  "equipment.camera.model": "Camera model",
  "equipment.camera.mount": "Camera mount",
  "equipment.camera.tracking": "Camera tracking capability",
};

export type UnknownEntry = { path: string; label: string };

export function collectUnknowns(request: ObservationRequest): UnknownEntry[] {
  return request.unknowns.map((path) => ({
    path,
    label: UNKNOWN_LABELS[path] ?? path.replace(/^equipment\./, ""),
  }));
}

export function sectionStatus(
  request: ObservationRequest,
  issues: ValidationIssue[],
  section: SectionId
): SectionStatus {
  const sectionIssues = issues.filter((issue) => issue.fixAction === section);
  if (sectionIssues.some((issue) => issue.severity === "error")) {
    return "needs_attention";
  }
  if (collectUnknowns(request).some((entry) => entry.path.includes(section))) {
    return "unknown_info";
  }
  if (sectionIssues.some((issue) => issue.severity === "warning")) {
    return "needs_attention";
  }

  switch (section) {
    case "targets":
      if (request.targets.length > 0 || request.beginnerGoalConfirmed)
        return "complete";
      return "not_started";
    case "locations":
      if (request.start && request.areas.length > 0) return "complete";
      if (request.start || request.areas.length > 0) return "in_progress";
      return "not_started";
    case "dates":
      if (request.dates.length > 0 && request.earliestDeparture && request.latestReturnHome)
        return "complete";
      if (
        request.dates.length > 0 ||
        request.earliestDeparture ||
        request.latestReturnHome
      )
        return "in_progress";
      return "not_started";
    case "transport":
      return request.transport.mode ? "complete" : "not_started";
    case "equipment":
      return request.equipment.type ? "complete" : "not_started";
    case "notes":
      return request.notes.trim() ? "complete" : "not_started";
    case "review":
      return "in_progress";
    default:
      return "not_started";
  }
}

export type TimeBudget = {
  windowMin: number | null;
  targetMin: number;
  setupMin: number;
  travelMin: number | null;
  requiredMin: number;
};

export function timeBudget(request: ObservationRequest): TimeBudget {
  const targetMin = request.targets.reduce(
    (sum, target) => sum + Math.max(0, target.durationMin || 0),
    0
  );
  const setupMin = Math.max(0, request.equipment.setupTimeMin || 0);
  return {
    windowMin: windowMinutes(
      request.earliestDeparture,
      request.latestReturnHome
    ),
    targetMin,
    setupMin,
    travelMin: request.maxTravelMinutesOneWay,
    requiredMin:
      targetMin + setupMin + (request.maxTravelMinutesOneWay ?? 0) * 2,
  };
}

export function budgetLine(request: ObservationRequest): string {
  const budget = timeBudget(request);
  return `Available window ~ ${formatMinutes(
    budget.windowMin
  )} | Targets ~ ${budget.targetMin} min + setup ${budget.setupMin} min + travel (up to 2 x ${budget.travelMin ?? 0} min)`;
}

export function timeZoneLabel(request: ObservationRequest): string {
  if (!request.start) return S.dates.timeZoneUnknown;
  return `Times in ${request.start.timeZone} (${formatZoneOffset(
    request.start.timeZone
  )})`;
}

export function dateListLabel(dates: string[]): string {
  if (dates.length === 0) return S.review.none;
  return [...dates]
    .sort()
    .map((date) => formatDateLong(date))
    .join(", ");
}

export function offsetLabel(zone: string): string {
  return formatZoneOffset(zone);
}
