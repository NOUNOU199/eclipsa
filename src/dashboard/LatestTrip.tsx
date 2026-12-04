import { Link } from "react-router-dom";
import {
  ArrowUpRight,
  CalendarDays,
  CheckCircle2,
  CloudOff,
  MapPin,
  Route,
  TriangleAlert,
} from "lucide-react";
import DashboardEmptyState from "./DashboardEmptyState";
import type { EndedTrip } from "./types";

type LatestTripProps = {
  trip: EndedTrip | null;
};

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

export default function LatestTrip({ trip }: LatestTripProps) {
  return (
    <section className="dash-card dash-trip" data-anim="reveal">
      <div className="dash-section__head">
        <div>
          <p className="dash-eyebrow">Most recent outing</p>
          <h2 className="dash-section__title">Latest trip</h2>
        </div>
        {trip ? (
          <span className={`dash-pill ${OUTCOME[trip.outcome].className}`}>
            {(() => {
              const Icon = OUTCOME[trip.outcome].Icon;
              return <Icon size={13} strokeWidth={1.8} aria-hidden="true" />;
            })()}
            {OUTCOME[trip.outcome].label}
          </span>
        ) : null}
      </div>

      {trip ? (
        <div className="dash-trip__body">
          <div className="dash-trip__heading">
            <h3 className="dash-trip__name">
              {trip.planName ?? trip.siteName}
            </h3>
            <p className="dash-trip__meta">
              <span>
                <MapPin size={13} strokeWidth={1.6} aria-hidden="true" />
                {trip.siteName}
              </span>
              <span>
                <CalendarDays size={13} strokeWidth={1.6} aria-hidden="true" />
                {trip.dateLabel}
              </span>
            </p>
          </div>

          <div className="dash-trip__targets">
            <span className="dash-trip__targets-value">
              {trip.targetsDone}
              <span> / {trip.targetsTotal}</span>
            </span>
            <span className="dash-trip__targets-label">
              targets observed
            </span>
            <span className="dash-meter" aria-hidden="true">
              <span
                style={{
                  width: `${
                    trip.targetsTotal
                      ? Math.min(100, (trip.targetsDone / trip.targetsTotal) * 100)
                      : 0
                  }%`,
                }}
              />
            </span>
          </div>

          {trip.summary ? (
            <p className="dash-trip__summary">{trip.summary}</p>
          ) : null}

          <Link className="dash-link dash-trip__link" to={`/trip/${trip.id}`}>
            <Route size={14} strokeWidth={1.6} aria-hidden="true" />
            View trip details
            <ArrowUpRight size={14} strokeWidth={2} aria-hidden="true" />
          </Link>
        </div>
      ) : (
        <DashboardEmptyState
          icon={Route}
          title="No trips logged yet"
          description="Completed, cancelled, and early-ended outings will all appear here once you take a plan into the field."
          actionLabel="Browse history"
          actionTo="/history"
          compact
        />
      )}
    </section>
  );
}
