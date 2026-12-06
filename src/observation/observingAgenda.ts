import { selectedEquipment } from "./defaults";
import { formatZoneOffset } from "./time";
import type { EquipmentConfig, Target } from "./types";

export const MINUTE = 60_000;

export type AgendaBlock = {
  id: string;
  label: string;
  start: number;
  end: number;
  target?: Target;
};

function eventInstant(value: string, timeZone?: string) {
  if (!timeZone || /(?:Z|[+-]\d{2}:\d{2})$/i.test(value)) return Date.parse(value);
  const wall = Date.parse(`${value}Z`);
  if (!Number.isFinite(wall)) return wall;
  const offset = formatZoneOffset(timeZone, new Date(wall), "en");
  return Date.parse(`${value}${offset.replace("UTC", "")}`);
}

export function buildObservingAgenda(targets: Target[], arrivedAt: number, setupMinutes: number, timeZone?: string) {
  const setupEnd = arrivedAt + Math.max(0, setupMinutes) * MINUTE;
  const blocks: AgendaBlock[] = setupEnd > arrivedAt
    ? [{ id: "setup", label: "Set up equipment", start: arrivedAt, end: setupEnd }]
    : [];
  const unscheduled: Target[] = [];
  const windowed = targets.flatMap((target) => target.eventWindow ? [{
    target,
    start: eventInstant(target.eventWindow.start, timeZone),
    end: eventInstant(target.eventWindow.end, timeZone),
  }] : []);
  windowed.sort((a, b) => a.end - b.end);

  const add = (target: Target, earliest: number, deadline: number) => {
    const duration = Math.max(5, target.durationMin) * MINUTE;
    let start = Math.max(setupEnd, earliest);
    for (const block of blocks) {
      if (start + duration <= block.start) break;
      start = Math.max(start, block.end);
    }
    if (!Number.isFinite(start) || start + duration > deadline || Number.isNaN(deadline)) {
      unscheduled.push(target);
      return;
    }
    blocks.push({ id: target.id, label: target.name, start, end: start + duration, target });
    blocks.sort((a, b) => a.start - b.start);
  };

  for (const window of windowed) add(window.target, window.start, window.end);
  for (const target of targets) {
    if (!target.eventWindow) add(target, setupEnd, Infinity);
  }

  return { blocks, unscheduled };
}

export function gearAdvice(gear: EquipmentConfig, target?: Target) {
  const selection = selectedEquipment(gear);
  if (!target) {
    return {
      title: "Prepare your setup",
      detail: selection.includes("telescope")
        ? "Level and align the mount, then check finder alignment on a bright star."
        : "Give your eyes time to adapt and lay out the equipment you brought.",
    };
  }

  const narrow = target.category === "moon" || target.category === "planet";
  const photo = target.technique !== "visual";
  const visual = () => {
    if (selection.includes("telescope") && (narrow || !selection.includes("binoculars"))) {
      return {
        title: gear.telescope.model || "Telescope",
        detail: "Start with a low power eyepiece to find and centre the target. Increase magnification when the view is steady.",
      };
    }
    if (selection.includes("binoculars")) {
      return {
        title: "Binoculars",
        detail: "Use the wide field to find the target and brace your elbows or use a tripod for a steadier view.",
      };
    }
    if (selection.includes("naked_eye")) return {
      title: "Naked eye",
      detail: "Use bright landmarks to orient yourself. Spotting faint targets may require optics.",
    };
    return {
      title: "Choose an observing tool",
      detail: "No standard visual instrument is listed. Use an instrument you brought that suits this target.",
    };
  };

  if (photo && selection.includes("camera")) {
    return {
      title: gear.camera.cameraModel || "Camera",
      detail: "Focus on a bright star and check a short test exposure. Use tracking if your mount supports it and keep exposures short if stars begin to trail.",
    };
  }
  const advice = visual();
  return photo
    ? { ...advice, detail: `${advice.detail} No camera is listed for the planned photography.` }
    : advice;
}
