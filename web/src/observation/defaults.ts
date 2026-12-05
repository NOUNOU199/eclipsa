import type {
  Area,
  BeginnerGoal,
  EquipmentChoice,
  EquipmentConfig,
  EquipmentType,
  ObservationRequest,
  Target,
  TargetCategory,
  Technique,
  TransportConfig,
} from "./types";

export function createId(prefix: string): string {
  if (prefix === "req") return crypto.randomUUID();
  if (typeof crypto !== "undefined" && "randomUUID" in crypto) {
    return `${prefix}_${crypto.randomUUID()}`;
  }
  return `${prefix}_${Date.now()}_${Math.random().toString(36).slice(2, 8)}`;
}

export const DEFAULT_AREA_RADIUS_KM = 30;
export const DEFAULT_EARLIEST_DEPARTURE = "19:00";
export const DEFAULT_LATEST_RETURN = "05:00";

export const CATEGORY_LABELS: Record<TargetCategory, string> = {
  planet: "Planet",
  moon: "Moon",
  nebula: "Nebula",
  galaxy: "Galaxy",
  cluster: "Star cluster",
  star: "Star",
  constellation: "Constellation",
  other: "Other",
};

export const CATEGORY_ICONS: Record<TargetCategory, string> = {
  planet: "planet",
  moon: "moon",
  nebula: "nebula",
  galaxy: "galaxy",
  cluster: "cluster",
  star: "star",
  constellation: "constellation",
  other: "other",
};

export const PRIORITY_LABELS = {
  must: "Must see",
  important: "Important",
  optional: "Optional",
} as const;

export const TECHNIQUE_LABELS = {
  visual: "Visual",
  photography: "Photography",
  both: "Both",
} as const;

/**
 * Suggested observing time by category and technique. These are editable
 * suggestions, never measurements — `durationIsDefault` tracks that.
 */
export function suggestedDuration(
  category: TargetCategory,
  technique: Technique
): number {
  const base: Record<TargetCategory, number> = {
    planet: 30,
    moon: 30,
    nebula: 45,
    galaxy: 45,
    cluster: 30,
    star: 20,
    constellation: 20,
    other: 30,
  };
  const value = base[category] ?? 30;
  if (technique === "photography") return value + 30;
  if (technique === "both") return value + 15;
  return value;
}

export function selectedEquipment(gear: EquipmentConfig): EquipmentChoice[] {
  if (gear.types) return gear.types;
  if (gear.type === "telescope_camera") return ["telescope", "camera"];
  return gear.type ? [gear.type] : [];
}

export function defaultSetupMinutes(type: EquipmentType): number {
  switch (type) {
    case "telescope":
      return 30;
    case "telescope_camera":
      return 45;
    case "camera":
      return 15;
    case "binoculars":
      return 5;
    case "naked_eye":
      return 0;
    case "other":
      return 15;
    default:
      return 15;
  }
}

export function createTransportConfig(): TransportConfig {
  return {
    mode: null,
    otherText: "",
    parking: null,
    walkLimit: null,
    accessPref: null,
    routePref: null,
  };
}

export function createEquipmentConfig(): EquipmentConfig {
  return {
    type: null,
    telescope: {
      model: "",
      apertureMm: "",
      focalLengthMm: "",
      mount: null,
      tracking: null,
      slewLimits: "",
      meridianFlipNeeded: null,
      meridianFlipBufferMin: "",
    },
    binoculars: { magnification: "", objectiveMm: "", typed: "" },
    camera: {
      cameraModel: "",
      lens: "",
      mount: null,
      tracking: null,
      accessories: "",
    },
    other: { name: "", description: "" },
    setupTimeMin: 15,
    setupTimeIsDefault: true,
    accessories: [],
    limitations: "",
    profileId: null,
  };
}

export function createEmptyRequest(): ObservationRequest {
  return {
    id: createId("req"),
    status: "draft",
    updatedAt: new Date().toISOString(),
    targets: [],
    beginnerGoal: null,
    beginnerGoalConfirmed: false,
    start: null,
    searchMode: "around_areas",
    areas: [],
    fixedSite: null,
    maxTravelMinutesOneWay: null,
    dates: [],
    earliestDeparture: DEFAULT_EARLIEST_DEPARTURE,
    latestReturnHome: DEFAULT_LATEST_RETURN,
    transport: createTransportConfig(),
    equipment: createEquipmentConfig(),
    notes: "",
    unknowns: [],
    mapCamera: null,
  };
}

export function makeTarget(input: {
  name: string;
  category: TargetCategory;
  catalogueId?: string;
  technique?: Technique;
  apiTargetId?:string;
  custom?: boolean;
}): Target {
  const technique: Technique = input.technique ?? "visual";
  return {
    id: createId("tgt"),
    name: input.name,
    category: input.category,
    catalogueId: input.catalogueId,
    priority: "important",
    technique,
    durationMin: suggestedDuration(input.category, technique),
    durationIsDefault: true,
    apiTargetId:input.apiTargetId,
    custom: input.custom,
  };
}

export function makeArea(input: {
  label: string;
  lat: number;
  lng: number;
  radiusKm?: number;
  source?: Area["source"];
}): Area {
  return {
    id: createId("area"),
    label: input.label,
    lat: input.lat,
    lng: input.lng,
    radiusKm: input.radiusKm ?? DEFAULT_AREA_RADIUS_KM,
    source: input.source ?? "search",
  };
}

export const GOAL_LABELS: Record<BeginnerGoal, string> = {
  planets: "Planets",
  galaxies: "Galaxies",
  nebulae: "Nebulae",
  clusters: "Star clusters",
  naked_eye_bright: "Bright objects visible to the naked eye",
};
