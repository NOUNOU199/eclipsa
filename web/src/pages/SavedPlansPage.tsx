import "../styles/dashboard.css";
import { useEffect, useMemo, useState } from "react";
import { Link } from "react-router-dom";
import {
  ArrowUpRight,
  CalendarDays,
  MapPin,
  NotebookPen,
  Plus,
  Target,
} from "lucide-react";
import DashboardLayout from "../dashboard/DashboardLayout";
import DashboardPageHeader from "../dashboard/DashboardPageHeader";
import DashboardSkeleton from "../dashboard/DashboardSkeleton";
import DashboardError from "../dashboard/DashboardError";
import DashboardEmptyState from "../dashboard/DashboardEmptyState";
import { useDashboardData } from "../dashboard/useDashboardData";
import type { PlanSummary } from "../dashboard/types";

type Filter = "all" | "ready" | "draft";

const INSTRUMENT_LABELS: Record<PlanSummary["instrument"], string> = {
  telescope: "Telescope",
  binoculars: "Binoculars",
  camera: "Camera",
  "naked eye": "Naked eye",
};

const FILTERS: { key: Filter; label: string }[] = [
  { key: "all", label: "All" },
  { key: "ready", label: "Ready" },
  { key: "draft", label: "Drafts" },
];

const EMPTY_PLANS: PlanSummary[] = [];

export default function SavedPlansPage() {
  const { status, data, reload } = useDashboardData();
  const [filter, setFilter] = useState<Filter>("all");

  useEffect(() => {
    document.title = "Saved plans — AstroGaze";
  }, []);

  const plans = data?.savedPlans ?? EMPTY_PLANS;
  const filtered = useMemo(
    () => (filter === "all" ? plans : plans.filter((plan) => plan.status === filter)),
    [plans, filter]
  );

  if (status === "error") {
    return <DashboardError onRetry={reload} />;
  }

  if (status === "loading" || !data) {
    return <DashboardSkeleton />;
  }

  return (
    <DashboardLayout observer={data.observer}>
      <DashboardPageHeader
        eyebrow="Your library"
        title="Saved plans"
        description="Every observing plan you have built, ready to reopen or refine for the next clear night."
        actions={
          <Link className="dash-btn dash-btn--primary" to="/plan/new">
            <Plus size={16} strokeWidth={2} aria-hidden="true" />
            New plan
          </Link>
        }
      />

      <main className="dash-content">
        <section className="dash-panel" data-anim="reveal" aria-label="Saved plans">
          <div className="dash-toolbar">
            <div className="dash-filter-tabs" role="tablist" aria-label="Filter plans">
              {FILTERS.map((item) => {
                const count =
                  item.key === "all"
                    ? plans.length
                    : plans.filter((plan) => plan.status === item.key).length;
                return (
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
                    <span className="dash-filter-tab__count">{count}</span>
                  </button>
                );
              })}
            </div>
            <span className="dash-count">
              {filtered.length}
              <span className="dash-count__muted"> plans</span>
            </span>
          </div>

          {filtered.length ? (
            <div className="dash-plan-grid">
              {filtered.map((plan) => (
                <Link
                  className="dash-plan-card"
                  to={`/plan/${plan.id}/${plan.comparisonId ? "compare?run=" + plan.comparisonId : plan.hasComparison ? "compare" : "edit"}`}
                  key={plan.id}
                  aria-label={`Reopen ${plan.name}`}
                >
                  <div className="dash-plan-card__top">
                    <span className="dash-plan-card__icon" aria-hidden="true">
                      <NotebookPen size={18} strokeWidth={1.5} />
                    </span>
                    <span
                      className={`dash-chip dash-chip--${
                        plan.status === "ready" ? "success" : "muted"
                      }`}
                    >
                      {plan.status === "ready" ? "Ready" : "Draft"}
                    </span>
                  </div>

                  <h2 className="dash-plan-card__name">{plan.name}</h2>

                  <div className="dash-plan-card__meta">
                    <span>
                      <CalendarDays size={13} strokeWidth={1.6} aria-hidden="true" />
                      {plan.dateLabel}
                    </span>
                    {plan.location ? (
                      <span>
                        <MapPin size={13} strokeWidth={1.6} aria-hidden="true" />
                        {plan.location}
                      </span>
                    ) : null}
                    {plan.targetCount ? (
                      <span>
                        <Target size={13} strokeWidth={1.6} aria-hidden="true" />
                        {plan.targetCount} targets
                      </span>
                    ) : null}
                  </div>

                  <div className="dash-plan-card__foot">
                    <span className="dash-chip">
                      {INSTRUMENT_LABELS[plan.instrument]}
                    </span>
                    <span className="dash-plan-card__open">
                      Open plan
                      <ArrowUpRight size={14} strokeWidth={2} aria-hidden="true" />
                    </span>
                  </div>
                </Link>
              ))}
            </div>
          ) : (
            <DashboardEmptyState
              icon={NotebookPen}
              title={filter === "all" ? "No saved plans yet" : "Nothing in this filter"}
              description={
                filter === "all"
                  ? "Describe a night to build your first observing plan. It will appear here for quick access."
                  : "Try another filter, or create a new plan to fill this space."
              }
              actionLabel="Create a plan"
              actionTo="/plan/new"
            />
          )}
        </section>
      </main>
    </DashboardLayout>
  );
}
