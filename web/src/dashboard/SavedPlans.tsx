import { Link } from "react-router-dom";
import {
  ArrowUpRight,
  CalendarDays,
  MapPin,
  NotebookPen,
  Target,
} from "lucide-react";
import DashboardEmptyState from "./DashboardEmptyState";
import type { PlanSummary } from "./types";

type SavedPlansProps = {
  plans: PlanSummary[];
  totalPlans: number;
};

const INSTRUMENT_LABELS: Record<PlanSummary["instrument"], string> = {
  telescope: "Telescope",
  binoculars: "Binoculars",
  camera: "Camera",
  "naked eye": "Naked eye",
};

function SavedPlanItem({ plan }: { plan: PlanSummary }) {
  return (
    <Link
      className="dash-plan"
      to={`/plan/${plan.id}/${plan.comparisonId ? "compare?run=" + plan.comparisonId : plan.hasComparison ? "compare" : "edit"}`}
      aria-label={`Reopen ${plan.name}`}
    >
      <span className="dash-plan__icon" aria-hidden="true">
        <NotebookPen size={17} strokeWidth={1.5} />
      </span>

      <span className="dash-plan__main">
        <span className="dash-plan__name">{plan.name}</span>
        <span className="dash-plan__meta">
          <span>
            <CalendarDays size={12} strokeWidth={1.6} aria-hidden="true" />
            {plan.dateLabel}
          </span>
          {plan.location ? (
            <span>
              <MapPin size={12} strokeWidth={1.6} aria-hidden="true" />
              {plan.location}
            </span>
          ) : null}
          {plan.targetCount ? (
            <span>
              <Target size={12} strokeWidth={1.6} aria-hidden="true" />
              {plan.targetCount} targets
            </span>
          ) : null}
        </span>
      </span>

      <span className="dash-plan__tags">
        <span className="dash-chip">{INSTRUMENT_LABELS[plan.instrument]}</span>
        <span
          className={`dash-chip dash-chip--${
            plan.status === "ready" ? "success" : "muted"
          }`}
        >
          {plan.status === "ready" ? "Ready" : "Draft"}
        </span>
      </span>

      <span className="dash-plan__open" aria-hidden="true">
        <ArrowUpRight size={15} strokeWidth={2} />
      </span>
    </Link>
  );
}

export default function SavedPlans({ plans, totalPlans }: SavedPlansProps) {
  const visible = plans.slice(0, 10);

  return (
    <section className="dash-card dash-saved" data-anim="reveal">
      <div className="dash-section__head">
        <div>
          <p className="dash-eyebrow">Ready to reopen</p>
          <h2 className="dash-section__title">Saved plans</h2>
        </div>
        <div className="dash-section__aside">
          <span className="dash-count">
            {visible.length}
            <span className="dash-count__muted"> / {Math.min(10, Math.max(totalPlans, visible.length))}</span>
          </span>
          <Link className="dash-link" to="/plans">
            View all
            <ArrowUpRight size={14} strokeWidth={2} aria-hidden="true" />
          </Link>
        </div>
      </div>

      {visible.length ? (
        <div className="dash-saved__list">
          {visible.map((plan) => (
            <SavedPlanItem plan={plan} key={plan.id} />
          ))}
        </div>
      ) : (
        <DashboardEmptyState
          icon={NotebookPen}
          title="No saved plans yet"
          description="Describe a night to build your first observing plan. It will appear here for quick access."
          actionLabel="Create a plan"
          actionTo="/plan/new"
          compact
        />
      )}
    </section>
  );
}
