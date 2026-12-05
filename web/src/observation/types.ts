export type TargetCategory =
  | "planet"
  | "moon"
  | "nebula"
  | "galaxy"
  | "cluster"
  | "star"
  | "constellation"
  | "other";

export type CategoryFilter = "all" | TargetCategory;

export type Priority = "must" | "important" | "optional";
export type Technique = "visual" | "photography" | "both";

export type BeginnerGoal =
  | "planets"
  | "galaxies"
  | "nebulae"
  | "clusters"
  | "naked_eye_bright";

export type SearchMode =
  | "around_areas"
  | "anywhere_within_travel_limit"
  | "fixed_site";

export type TransportMode = "car" | "walking" | "other" | null;
export type ParkingPref = "required" | "preferred" | "not_needed" | null;
export type WalkLimit =
  | "short"
  | "1km"
  | "3km"
  | "no_limit"
  | "unknown"
  | null;
export type AccessPref =
  | "easy"
  | "avoid_difficult_roads"
  | "none"
  | null;
export type RoutePref =
  | "fastest"
  | "avoid_difficult_roads"
  | "none"
  | null;

export type EquipmentType =
  | "naked_eye"
  | "binoculars"
  | "telescope"
  | "camera"
  | "telescope_camera"
  | "other"
  | null;

export type MountType =
  | "alt_az"
  | "equatorial"
  | "dobsonian"
  | "other"
  | "unknown"
  | null;

export type TrackingCapability =
  | "none"
  | "single_axis"
  | "two_axis_goto"
  | "unknown"
  | null;

export type EventWindow = {
  id: string;
  start: string;
  end: string;
  note: string;
};

export type Target = {
  apiTargetId?:string;
  id: string;
  catalogueId?: string;
  name: string;
  category: TargetCategory;
  priority: Priority;
  technique: Technique;
  durationMin: number;
  durationIsDefault: boolean;
  eventWindow?: EventWindow;
  custom?: boolean;
};

export type StartLocation = {
  label: string;
  lat: number;
  lng: number;
  source: "search" | "geolocation" | "map";
  timeZone: string;
};

export type Area = {
  id: string;
  label: string;
  lat: number;
  lng: number;
  radiusKm: number;
  source: "search" | "map";
};

export type FixedSite = {
  siteId?: string;
  label: string;
  lat: number;
  lng: number;
};

export type TransportConfig = {
  mode: TransportMode;
  otherText: string;
  parking: ParkingPref;
  walkLimit: WalkLimit;
  accessPref: AccessPref;
  routePref: RoutePref;
};

export type TelescopeDetails = {
  model: string;
  apertureMm: string;
  focalLengthMm: string;
  mount: MountType;
  tracking: TrackingCapability;
  slewLimits: string;
  meridianFlipNeeded: "yes" | "no" | "unknown" | null;
  meridianFlipBufferMin: string;
};

export type BinocularDetails = {
  magnification: string;
  objectiveMm: string;
  typed: string;
};

export type CameraDetails = {
  cameraModel: string;
  lens: string;
  mount: MountType;
  tracking: TrackingCapability;
  accessories: string;
};

export type OtherEquipment = {
  name: string;
  description: string;
};

export type EquipmentChoice = Exclude<EquipmentType, "telescope_camera" | null>;

export type EquipmentConfig = {
  slewSeconds?:number;
  exposureSeconds?:number;
  type: EquipmentType;
  types?: EquipmentChoice[];
  telescope: TelescopeDetails;
  binoculars: BinocularDetails;
  camera: CameraDetails;
  other: OtherEquipment;
  setupTimeMin: number;
  setupTimeIsDefault: boolean;
  accessories: string[];
  limitations: string;
  profileId?: string | null;
};

export type ObservationStatus = "draft" | "validated" | "frozen";

export type ObservationRequest = {
  id: string;
  status: ObservationStatus;
  updatedAt: string;
  frozenAt?: string;
  targets: Target[];
  beginnerGoal: BeginnerGoal | null;
  beginnerGoalConfirmed: boolean;
  start: StartLocation | null;
  searchMode: SearchMode;
  areas: Area[];
  fixedSite: FixedSite | null;
  maxTravelMinutesOneWay: number | null;
  dates: string[];
  earliestDeparture: string | null;
  latestReturnHome: string | null;
  transport: TransportConfig;
  equipment: EquipmentConfig;
  gearSnapshot?: EquipmentConfig;
  gearSnapshotAt?: string;
  comparison?: {
    siteId: string;
    state: "saved" | "started";
    session?: { arrivedAt: string; observedTargetIds: string[] };
  };
  notes: string;
  unknowns: string[];
  mapCamera?: { lng: number; lat: number; zoom: number } | null;
};

export type IssueSeverity = "error" | "warning" | "info";

export type ValidationIssue = {
  id: string;
  severity: IssueSeverity;
  fieldPath: string;
  message: string;
  fixAction: string;
};

export type SectionId =
  | "targets"
  | "locations"
  | "dates"
  | "equipment"
  | "notes"
  | "review";

export type SectionStatus =
  | "not_started"
  | "in_progress"
  | "complete"
  | "needs_attention"
  | "unknown_info";

export type CatalogueObject = {
  id: string;
  name: string;
  catalogueId?: string;
  aliases: string[];
  category: TargetCategory;
  description: string;
  thumbnail?: string;
  nakedEye?: boolean;
};
