export type TripState =
  | "siteConfirmed"
  | "travelling"
  | "setUp"
  | "observing"
  | "paused";

export type Trip = {
  id: string;
  planName: string;
  state: TripState;
  startsAtLabel: string;
  siteName?: string;
  planId?: string;
};

export type PlanSummary = {
  id: string;
  name: string;
  dateLabel: string;
  instrument: "telescope" | "binoculars" | "camera" | "naked eye";
  status: "draft" | "ready";
  location?: string;
  targetCount?: number;
  updatedAt?: string;
  hasComparison?: boolean;
  inputVersion?: number;
  canDeleteDraft?: boolean;
  comparisonId?: string;
};

export type EndedTrip = {
  id: string;
  siteName: string;
  dateLabel: string;
  outcome: "finished" | "stoppedEarly" | "cancelledBeforeObserving";
  targetsDone: number;
  targetsTotal: number;
  planName?: string;
  summary?: string;
};

export type SessionSummary = {
  id?: string;
  activeMinutes: number;
  dateLabel: string;
  targetsDone: number;
  targetsTotal: number;
  skippedTargets?: number;
  skippedNote?: string;
  recentMinutes: { label: string; minutes: number }[];
};

export type FeedItemKind =
  | "observation"
  | "trip"
  | "plan"
  | "milestone";

export type FeedItem = {
  id: string;
  handle: string;
  displayName?: string;
  caption: string;
  thumbUrl: string;
  kind?: FeedItemKind;
  timeLabel?: string;
  avatarUrl?: string;
};

export type Observer = {
  displayName: string;
  handle: string;
  firstName?: string;
  avatarUrl?: string;
};

export type DashboardData = {
  followingCount?:number;
  observer: Observer;
  ticker: { label: string; value: string }[];
  resumeTrip: Trip | null;
  savedPlans: PlanSummary[];
  totalPlans: number;
  latestTrip: EndedTrip | null;
  tripHistory?: EndedTrip[];
  latestSession: SessionSummary | null;
  feed: FeedItem[];
  draftProgress: { percent: number; nextStep: string } | null;
};
