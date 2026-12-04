import "../styles/dashboard.css";
import { useEffect, useMemo, useState } from "react";
import { Link } from "react-router-dom";
import {
  ArrowUpRight,
  CheckCircle2,
  CloudOff,
  History,
  MapPin,
  Route,
  TriangleAlert,
} from "lucide-react";
import DashboardLayout from "../dashboard/DashboardLayout";
import DashboardPageHeader from "../dashboard/DashboardPageHeader";
import DashboardSkeleton from "../dashboard/DashboardSkeleton";
import DashboardError from "../dashboard/DashboardError";
import DashboardEmptyState from "../dashboard/DashboardEmptyState";
import { useDashboardData } from "../dashboard/useDashboardData";
import type { EndedTrip } from "../dashboard/types";

type Filter = "all" | "finished" | "stoppedEarly" | "cancelledBeforeObserving";

const OUTCOME = {
  finished: {
    label: "Completed",
    className: "dash-pill--success",
    Icon: CheckCircle2,
  },
  stoppedEarly: {
    label: "Ended early",
    className: "dash-pill--warning",
    Icon: TriangleAlert,
  },
  cancelledBeforeObserving: {
    label: "Cancelled",
    className: "dash-pill--danger",
    Icon: CloudOff,
  },
} satisfies Record<
  EndedTrip["outcome"],
  { label: string; className: string; Icon: typeof CheckCircle2 }
>;

const FILTERS: { key: Filter; label: string }[] = [
  { key: "all", label: "All trips" },
  { key: "finished", label: "Completed" },
  { key: "stoppedEarly", label: "Ended early" },
  { key: "cancelledBeforeObserving", label: "Cancelled" },
];

export default function TripLogPage() {
  const { status, data, reload } = useDashboardData();
  const [filter, setFilter] = useState<Filter>("all");

  useEffect(() => {
    document.title = "Trip log — AstroGaze";
  }, []);

  const trips = useMemo(() => {
    if (!data) return [];
    return data.tripHistory ?? (data.latestTrip ? [data.latestTrip] : []);
  }, [data]);

  const filtered = useMemo(
    () => (filter === "all" ? trips : trips.filter((trip) => trip.outcome === filter)),
    [trips, filter]
  );

  const stats = useMemo(() => {
    const completed = trips.filter((trip) => trip.outcome === "finished").length;
    const ended = trips.filter(
      (trip) =>
        trip.outcome === "stoppedEarly" ||
        trip.outcome === "cancelledBeforeObserving"
    ).length;
    const targets = trips.reduce((sum, trip) => sum + trip.targetsDone, 0);
    return { total: trips.length, completed, ended, targets };
  }, [trips]);

  if (status === "error") {
    return <DashboardError onRetry={reload} />;
  }

  if (status === "loading" || !data) {
    return <DashboardSkeleton />;
  }

  return (
    <DashboardLayout observer={data.observer}>
      <DashboardPageHeader
        eyebrow="Field history"
        title="Trip log"
        description="Every outing you have taken, including completed nights, early finishes, and trips cancelled before observing began."
      />

      <main className="dash-content">
        <div className="dash-summary" data-anim="reveal">
          <div className="dash-summary__item">
            <span className="dash-summary__value">{stats.total}</span>
            <span className="dash-summary__label">Trips logged</span>
          </div>
          <div className="dash-summary__item">
            <span className="dash-summary__value">{stats.completed}</span>
            <span className="dash-summary__label">Completed</span>
          </div>
          <div className="dash-summary__item">
            <span className="dash-summary__value">{stats.ended}</span>
            <span className="dash-summary__label">Ended early or cancelled</span>
          </div>
          <div className="dash-summary__item">
            <span className="dash-summary__value">{stats.targets}</span>
            <span className="dash-summary__label">Targets observed</span>
          </div>
        </div>

        <section className="dash-panel" data-anim="reveal" aria-label="Trip history">
          <div className="dash-toolbar">
            <div className="dash-filter-tabs" role="tablist" aria-label="Filter trips">
              {FILTERS.map((item) => (
                <button
                  key={item.key}
                  type="button"
                  role="tab"
                  aria-selected={filter === item.key}
                  className={`dash-filter-tab${
                    filter === item.key ? " is-active" : ""
                  }`}
                  onClick={() => setFilter(item.key)}
                >
                  {item.label}
                </button>
              ))}
            </div>
            <span className="dash-count">
              {filtered.length}
              <span className="dash-count__muted"> shown</span>
            </span>
          </div>

          {filtered.length ? (
            <div className="dash-trip-list">
              {filtered.map((trip) => {
                const meta = OUTCOME[trip.outcome];
                const Icon = meta.Icon;
                return (
                  <Link
                    className="dash-trip-row"
                    to={`/trip/${trip.id}`}
                    key={trip.id}
                  >
                    <span className="dash-trip-row__date">
                      {trip.dateLabel}
                    </span>

                    <span className="dash-trip-row__main">
                      <span className="dash-trip-row__name">
                        {trip.planName ?? trip.siteName}
                      </span>
                      <span className="dash-trip-row__meta">
                        <span>
                          <MapPin size={12} strokeWidth={1.6} aria-hidden="true" />
                          {trip.siteName}
                        </span>
                        <span>
                          <Route size={12} strokeWidth={1.6} aria-hidden="true" />
                          {trip.targetsDone} / {trip.targetsTotal} targets
                        </span>
                      </span>
                    </span>

                    <span className={`dash-pill ${meta.className}`}>
                      <Icon size={13} strokeWidth={1.8} aria-hidden="true" />
                      {meta.label}
                    </span>

                    <span className="dash-trip-row__open" aria-hidden="true">
                      <ArrowUpRight size={15} strokeWidth={2} />
                    </span>
                  </Link>
                );
              })}
            </div>
          ) : (
            <DashboardEmptyState
              icon={History}
              title="No trips in this filter"
              description="Try another status, or plan a night to start building your observing history."
              actionLabel="Plan a night"
              actionTo="/plan/new"
            />
          )}
        </section>
      </main>
    </DashboardLayout>
  );
}
