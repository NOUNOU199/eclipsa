import { draftService } from "../services/draftService";
import type { ObservationRequest } from "../observation/types";
import type {
  DashboardData,
  FeedItem,
  PlanSummary,
} from "./types";

const mockFeed: FeedItem[] = [
  {
    id: "feed-01",
    displayName: "Orbit Notes",
    handle: "@orbit.notes",
    caption: "Logged a wide-field run under a clear southern horizon.",
    thumbUrl: "/feed/feed-01.svg",
    kind: "observation",
    timeLabel: "2h ago",
  },
  {
    id: "feed-02",
    displayName: "Night Archive",
    handle: "@night.archive",
    caption: "A quiet pass through Cygnus, five targets completed.",
    thumbUrl: "/feed/feed-02.svg",
    kind: "observation",
    timeLabel: "5h ago",
  },
  {
    id: "feed-03",
    displayName: "Lens & Light",
    handle: "@lens.and.light",
    caption: "Tracking the summer triangle before moonrise.",
    thumbUrl: "/feed/feed-03.svg",
    kind: "milestone",
    timeLabel: "8h ago",
  },
  {
    id: "feed-04",
    displayName: "Dark Sky Log",
    handle: "@dark.sky.log",
    caption: "Cold air and steady seeing at a Bortle 3 site.",
    thumbUrl: "/feed/feed-04.svg",
    kind: "trip",
    timeLabel: "Yesterday",
  },
  {
    id: "feed-05",
    displayName: "Field Notes",
    handle: "@field.notes",
    caption: "Pleiades framed just before moonrise.",
    thumbUrl: "/feed/feed-05.svg",
    kind: "observation",
    timeLabel: "Yesterday",
  },
  {
    id: "feed-06",
    displayName: "Atlas Camp",
    handle: "@atlas.camp",
    caption: "Published a new plan for the December dark window.",
    thumbUrl: "/feed/feed-06.svg",
    kind: "plan",
    timeLabel: "2d ago",
  },
];

const mockSavedPlans: PlanSummary[] = [
  {
    id: "plan-01",
    name: "Andromeda night",
    dateLabel: "12 Dec 2026",
    instrument: "telescope",
    status: "ready",
    location: "Tikjda",
    targetCount: 6,
  },
  {
    id: "plan-02",
    name: "Moonless window",
    dateLabel: "18 Dec 2026",
    instrument: "binoculars",
    status: "draft",
    location: "Chrea",
    targetCount: 4,
  },
  {
    id: "plan-03",
    name: "Wide field survey",
    dateLabel: "02 Jan 2027",
    instrument: "camera",
    status: "ready",
    location: "Theniet El Had",
    targetCount: 9,
  },
  {
    id: "plan-04",
    name: "Pleiades before moonrise",
    dateLabel: "09 Jan 2027",
    instrument: "telescope",
    status: "ready",
    location: "Djurdjura",
    targetCount: 3,
  },
  {
    id: "plan-05",
    name: "Lunar terminator",
    dateLabel: "16 Jan 2027",
    instrument: "camera",
    status: "draft",
    location: "Bou Saada",
    targetCount: 2,
  },
  {
    id: "plan-06",
    name: "Naked-eye constellations",
    dateLabel: "24 Jan 2027",
    instrument: "naked eye",
    status: "ready",
    location: "Ain Oussera",
    targetCount: 5,
  },
  {
    id: "plan-07",
    name: "Globular clusters",
    dateLabel: "01 Feb 2027",
    instrument: "telescope",
    status: "draft",
    location: "Tikjda",
    targetCount: 7,
  },
  {
    id: "plan-08",
    name: "Planetary conjunction",
    dateLabel: "11 Feb 2027",
    instrument: "binoculars",
    status: "ready",
    location: "Chrea",
    targetCount: 2,
  },
];

export const mockData: DashboardData = {
  observer: {
    displayName: "Nadia Rahal",
    firstName: "Nadia",
    handle: "@nadia.sky",
  },
  ticker: [
    { label: "MOON", value: "62%" },
    { label: "DARK FROM", value: "18:41" },
    { label: "CLOUDS", value: "12%" },
    { label: "DEW GAP", value: "6C" },
    { label: "WIND", value: "9 KM/H" },
    { label: "TIME ZONE", value: "UTC+1" },
  ],
  resumeTrip: {
    id: "trip-01",
    planName: "Tikjda deep sky run",
    siteName: "Tikjda, Djurdjura",
    state: "travelling",
    startsAtLabel: "Tonight, 19:40",
    planId: "plan-01",
  },
  savedPlans: mockSavedPlans,
  totalPlans: 12,
  latestTrip: {
    id: "trip-02",
    siteName: "Chrea",
    dateLabel: "28 Nov 2026",
    outcome: "finished",
    targetsDone: 6,
    targetsTotal: 8,
    planName: "Chrea · Moonless window",
    summary: "Clear skies held until 01:20. Dew formed early on the corrector plate.",
  },
  latestSession: {
    id: "session-01",
    activeMinutes: 161,
    dateLabel: "06 Dec 2026",
    targetsDone: 4,
    targetsTotal: 5,
    skippedTargets: 1,
    skippedNote: "M33 was skipped after a low cloud bank.",
    recentMinutes: [
      { label: "18:40", minutes: 22 },
      { label: "19:00", minutes: 34 },
      { label: "19:20", minutes: 18 },
      { label: "19:40", minutes: 41 },
      { label: "20:00", minutes: 26 },
      { label: "20:20", minutes: 12 },
      { label: "20:40", minutes: 8 },
      { label: "21:00", minutes: 19 },
      { label: "21:20", minutes: 31 },
      { label: "21:40", minutes: 44 },
    ],
  },
  feed: mockFeed,
  draftProgress: {
    percent: 62,
    nextStep: "Confirm departure time",
  },
};

export const emptyData: DashboardData = {
  observer: {
    displayName: "New Observer",
    firstName: "Observer",
    handle: "@new.observer",
  },
  ticker: mockData.ticker,
  resumeTrip: null,
  savedPlans: [],
  totalPlans: 0,
  latestTrip: null,
  latestSession: null,
  feed: [],
  draftProgress: null,
};

const dateFormatter = new Intl.DateTimeFormat("en-GB", {
  day: "2-digit",
  month: "short",
  year: "numeric",
});

function formatPlanDate(draft: ObservationRequest): string {
  const candidate = draft.dates[0] ?? draft.updatedAt;
  const date = new Date(candidate);
  if (Number.isNaN(date.getTime())) return "Unscheduled";
  return dateFormatter.format(date);
}

function instrumentLabel(
  type: ObservationRequest["equipment"]["type"]
): PlanSummary["instrument"] {
  if (type === "telescope" || type === "telescope_camera") return "telescope";
  if (type === "binoculars") return "binoculars";
  if (type === "camera") return "camera";
  return "naked eye";
}

function draftToPlan(draft: ObservationRequest): PlanSummary {
  const location =
    draft.start?.label ??
    draft.fixedSite?.label ??
    draft.areas[0]?.label;

  return {
    id: draft.id,
    name: location ? `${location} observing plan` : "Untitled observing plan",
    dateLabel: formatPlanDate(draft),
    instrument: instrumentLabel(draft.equipment.type),
    status: draft.status === "draft" ? "draft" : "ready",
    location,
    targetCount: draft.targets.length,
    updatedAt: draft.updatedAt,
  };
}

async function loadDraftPlans(): Promise<PlanSummary[]> {
  try {
    const drafts = await draftService.list();
    return drafts.map(draftToPlan);
  } catch {
    return [];
  }
}

export async function getDashboard(empty = false): Promise<DashboardData> {
  await new Promise<void>((resolve) => {
    window.setTimeout(resolve, 480);
  });

  if (empty) return emptyData;

  const draftPlans = await loadDraftPlans();
  const seen = new Set<string>();
  const savedPlans = [...draftPlans, ...mockData.savedPlans]
    .filter((plan) => {
      if (seen.has(plan.id)) return false;
      seen.add(plan.id);
      return true;
    })
    .slice(0, 10);

  return {
    ...mockData,
    savedPlans,
    totalPlans: Math.max(mockData.totalPlans, draftPlans.length + mockData.savedPlans.length),
  };
}
