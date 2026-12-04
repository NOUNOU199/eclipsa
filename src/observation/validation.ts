import type {
  ObservationRequest,
  ValidationIssue,
} from "./types";
import { isPastDate, parseTimeToMinutes, windowMinutes } from "./time";

const SEVERITY_ORDER = { error: 0, warning: 1, info: 2 } as const;

function hasUnknown(request: ObservationRequest, path: string): boolean {
  return request.unknowns.some((entry) =>
    entry === path || entry.startsWith(`${path}.`)
  );
}

function targetEventDateMismatch(
  request: ObservationRequest,
  start: string
): boolean {
  if (!start) return false;
  const datePart = start.slice(0, 10);
  return !request.dates.includes(datePart);
}

/**
 * Live validation. Never mutates the request; every entered value survives a
 * failure. Issues carry a DOM field path so the UI can focus the exact field.
 */
export function validateRequest(
  request: ObservationRequest,
  now = new Date()
): ValidationIssue[] {
  const issues: ValidationIssue[] = [];

  // 1. Required information: starting location.
  if (!request.start) {
    issues.push({
      id: "start-required",
      severity: "error",
      fieldPath: "start-location",
      message: "Add a starting location so we can calculate the journey.",
      fixAction: "locations",
    });
  }

  // 2. At least one target or a confirmed beginner goal.
  if (request.targets.length === 0 && !request.beginnerGoalConfirmed) {
    issues.push({
      id: "targets-required",
      severity: "error",
      fieldPath: "target-search",
      message:
        "Add at least one target, or confirm a beginner goal to let us suggest some.",
      fixAction: "targets",
    });
  }

  // 3. At least one valid (non-past) date.
  const validDates = request.dates.filter((date) => !isPastDate(date, now));
  if (validDates.length === 0) {
    issues.push({
      id: "dates-required",
      severity: "error",
      fieldPath: "dates-calendar",
      message: "Select at least one night you are available.",
      fixAction: "dates",
    });
  }
  if (validDates.length !== request.dates.length) {
    issues.push({
      id: "dates-past",
      severity: "warning",
      fieldPath: "dates-calendar",
      message: "Some selected dates are in the past and will not be used.",
      fixAction: "dates",
    });
  }

  // 4. Departure / return constraints (midnight crossing allowed).
  const departure = parseTimeToMinutes(request.earliestDeparture);
  const returnHome = parseTimeToMinutes(request.latestReturnHome);
  if (departure === null) {
    issues.push({
      id: "departure-missing",
      severity: "error",
      fieldPath: "departure-time",
      message: "Set the earliest time you can leave your starting location.",
      fixAction: "dates",
    });
  }
  if (returnHome === null) {
    issues.push({
      id: "return-missing",
      severity: "error",
      fieldPath: "return-time",
      message:
        "Set the latest time you must be home, including packing and travel back.",
      fixAction: "dates",
    });
  }
  if (
    departure !== null &&
    returnHome !== null &&
    departure === returnHome
  ) {
    issues.push({
      id: "time-window-empty",
      severity: "warning",
      fieldPath: "return-time",
      message:
        "Departure and return are identical; this is treated as a full 24-hour window.",
      fixAction: "dates",
    });
  }

  // 5. Per-target duration and event windows.
  for (const target of request.targets) {
    if (!Number.isFinite(target.durationMin) || target.durationMin < 5) {
      issues.push({
        id: `duration-${target.id}`,
        severity: "error",
        fieldPath: `target-duration-${target.id}`,
        message: `Time needed for ${target.name} must be at least 5 minutes.`,
        fixAction: "targets",
      });
    }
    const event = target.eventWindow;
    if (event) {
      const start = event.start ? new Date(event.start).getTime() : NaN;
      const end = event.end ? new Date(event.end).getTime() : NaN;
      if (Number.isNaN(start) || Number.isNaN(end)) {
        issues.push({
          id: `event-missing-${target.id}`,
          severity: "error",
          fieldPath: `event-window-${target.id}`,
          message: `Complete the event start and end for ${target.name}.`,
          fixAction: "targets",
        });
      } else if (end <= start) {
        issues.push({
          id: `event-order-${target.id}`,
          severity: "error",
          fieldPath: `event-window-${target.id}`,
          message: `The event end for ${target.name} must be after the start.`,
          fixAction: "targets",
        });
      } else if (event.start && targetEventDateMismatch(request, event.start)) {
        issues.push({
          id: `event-date-${target.id}`,
          severity: "warning",
          fieldPath: `event-window-${target.id}`,
          message: `The event for ${target.name} is not on one of the selected dates.`,
          fixAction: "targets",
        });
      }
    }
  }

  // 6. Time budget (hard conflict only when clearly impossible).
  const window = windowMinutes(
    request.earliestDeparture,
    request.latestReturnHome
  );
  const targetMinutes = request.targets.reduce(
    (sum, target) => sum + Math.max(0, target.durationMin || 0),
    0
  );
  const setup = Math.max(0, request.equipment.setupTimeMin || 0);
  const travel = Math.max(0, request.maxTravelMinutesOneWay ?? 0);
  const required = targetMinutes + setup + travel * 2;
  if (window !== null && required > window) {
    issues.push({
      id: "time-budget",
      severity: "error",
      fieldPath: "return-time",
      message: `The window is about ${window} min but targets, setup and travel need about ${required} min. Widen the window or reduce the request.`,
      fixAction: "dates",
    });
  }

  // 7. Equipment consistency (warnings; unknown stays unknown).
  const equipment = request.equipment;
  const photographic =
    equipment.type === "camera" || equipment.type === "telescope_camera";
  const visualOnly =
    equipment.type === "naked_eye" || equipment.type === "binoculars";
  const photographyTarget = request.targets.some(
    (target) =>
      target.technique === "photography" || target.technique === "both"
  );
  if (photographyTarget && visualOnly) {
    issues.push({
      id: "equipment-photography",
      severity: "warning",
      fieldPath: "equipment-type",
      message:
        "A target is marked for photography but the equipment is visual only.",
      fixAction: "equipment",
    });
  }

  if (
    (equipment.type === "telescope" ||
      equipment.type === "telescope_camera") &&
    !hasUnknown(request, "equipment.telescope")
  ) {
    if (!equipment.telescope.mount) {
      issues.push({
        id: "equipment-mount",
        severity: "warning",
        fieldPath: "telescope-mount",
        message: "Choose a mount type, or mark it as I don't know.",
        fixAction: "equipment",
      });
    }
    if (!equipment.telescope.tracking) {
      issues.push({
        id: "equipment-tracking",
        severity: "warning",
        fieldPath: "telescope-tracking",
        message: "Choose mount tracking capability, or mark it as I don't know.",
        fixAction: "equipment",
      });
    }
    if (
      equipment.telescope.meridianFlipNeeded &&
      equipment.telescope.meridianFlipNeeded !== "unknown" &&
      equipment.telescope.mount !== "equatorial"
    ) {
      issues.push({
        id: "equipment-meridian",
        severity: "warning",
        fieldPath: "telescope-meridian",
        message:
          "Meridian-flip constraints only apply to an equatorial mount.",
        fixAction: "equipment",
      });
    }
  }

  if (
    equipment.type === "binoculars" &&
    !hasUnknown(request, "equipment.binoculars") &&
    (!equipment.binoculars.magnification ||
      !equipment.binoculars.objectiveMm)
  ) {
    issues.push({
      id: "equipment-binoculars",
      severity: "warning",
      fieldPath: "binocular-magnification",
      message:
        "Add the binocular magnification and objective diameter, or mark them as I don't know.",
      fixAction: "equipment",
    });
  }

  if (photographic && !hasUnknown(request, "equipment.camera")) {
    if (!equipment.camera.cameraModel) {
      issues.push({
        id: "equipment-camera",
        severity: "warning",
        fieldPath: "camera-model",
        message: "Add a camera model, or mark it as I don't know.",
        fixAction: "equipment",
      });
    }
    if (!equipment.camera.tracking) {
      issues.push({
        id: "equipment-camera-tracking",
        severity: "warning",
        fieldPath: "camera-tracking",
        message: "Choose tracking capability, or mark it as I don't know.",
        fixAction: "equipment",
      });
    }
  }

  // 8. Search-mode requirements.
  if (request.searchMode === "around_areas" && request.areas.length === 0) {
    issues.push({
      id: "areas-required",
      severity: "error",
      fieldPath: "areas-list",
      message:
        "Add at least one preferred area, or change the search preference.",
      fixAction: "locations",
    });
  }
  if (request.searchMode === "fixed_site" && !request.fixedSite) {
    issues.push({
      id: "fixed-required",
      severity: "error",
      fieldPath: "fixed-site",
      message: "Pick a fixed observation point on the map.",
      fixAction: "locations",
    });
  }
  if (
    request.searchMode === "anywhere_within_travel_limit" &&
    request.maxTravelMinutesOneWay === null
  ) {
    issues.push({
      id: "travel-required",
      severity: "error",
      fieldPath: "max-travel",
      message:
        "Set a maximum one-way travel time for the anywhere-within-limit mode.",
      fixAction: "locations",
    });
  }
  if (
    request.start &&
    request.maxTravelMinutesOneWay === null &&
    request.searchMode !== "fixed_site"
  ) {
    issues.push({
      id: "travel-suggested",
      severity: "warning",
      fieldPath: "max-travel",
      message:
        "Set a maximum travel time so reachable sites can be compared.",
      fixAction: "locations",
    });
  }

  // 9. Transport requirements surfaced as messages, not disabled UI.
  if (request.transport.mode === "walking" && !request.transport.walkLimit) {
    issues.push({
      id: "walk-required",
      severity: "error",
      fieldPath: "walking-distance",
      message: "Choose a walking distance for a walking trip.",
      fixAction: "transport",
    });
  }
  if (
    request.transport.mode === "other" &&
    !request.transport.otherText.trim()
  ) {
    issues.push({
      id: "transport-other",
      severity: "error",
      fieldPath: "transport-other",
      message: "Describe your transport when choosing Other.",
      fixAction: "transport",
    });
  }

  return issues.sort(
    (a, b) => SEVERITY_ORDER[a.severity] - SEVERITY_ORDER[b.severity]
  );
}

export function issueCounts(issues: ValidationIssue[]) {
  return {
    errors: issues.filter((issue) => issue.severity === "error").length,
    warnings: issues.filter((issue) => issue.severity === "warning").length,
    infos: issues.filter((issue) => issue.severity === "info").length,
    total: issues.length,
  };
}

export function isFieldInvalid(
  issues: ValidationIssue[],
  fieldPath: string
): ValidationIssue | undefined {
  return issues.find(
    (issue) => issue.severity === "error" && issue.fieldPath === fieldPath
  );
}
