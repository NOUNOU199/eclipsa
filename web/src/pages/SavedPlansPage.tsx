import "../styles/dashboard.css";
import { useEffect, useMemo, useRef, useState } from "react";
import { Link } from "react-router-dom";
import {
  ArrowUpRight,
  CalendarDays,
  MapPin,
  NotebookPen,
  Plus,
  Target,
  Trash2,
} from "lucide-react";
import DashboardLayout from "../dashboard/DashboardLayout";
import DashboardPageHeader from "../dashboard/DashboardPageHeader";
import DashboardSkeleton from "../dashboard/DashboardSkeleton";
import DashboardError from "../dashboard/DashboardError";
import DashboardEmptyState from "../dashboard/DashboardEmptyState";
import { useDashboardData } from "../dashboard/useDashboardData";
import { api, ApiError, query } from "../services/api";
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
  const [selected, setSelected] = useState<PlanSummary | null>(null);
  const [removed, setRemoved] = useState<string[]>([]);
  const [deleting, setDeleting] = useState(false);
  const [error, setError] = useState("");
  const [notice, setNotice] = useState("");
  const dialog = useRef<HTMLDialogElement>(null);
  const trigger = useRef<HTMLButtonElement>(null);
  const listHeading = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (selected) dialog.current?.showModal();
  }, [selected]);

  function close(restoreFocus = true) {
    dialog.current?.close();
    setSelected(null);
    if (restoreFocus) trigger.current?.focus();
    else listHeading.current?.focus();
  }

  async function removeDraft() {
    if (!selected || deleting || selected.inputVersion == null) return;
    const path = "/plans/" + encodeURIComponent(selected.id);
    setDeleting(true);
    setError("");
    try {
      await api(path + "?" + query({ expectedVersion: selected.inputVersion }), { method: "DELETE" });
      setRemoved(previous => [...previous, selected.id]);
      setNotice(`Deleted ${selected.name}.`);
      close(false);
    } catch (cause) {
      if (cause instanceof ApiError && [404, 409].includes(cause.status)) {
        setNotice(cause.status === 409 ? cause.message : "This draft is no longer available.");
        close(false);
        reload();
      } else {
        setError("Could not delete the draft. Check your connection and try again.");
      }
    } finally {
      setDeleting(false);
    }
  }

  useEffect(() => {
    document.title = "Saved plans — AstroGaze";
  }, []);

  const plans = useMemo(() => (data?.savedPlans ?? EMPTY_PLANS).filter(plan => !removed.includes(plan.id)), [data, removed]);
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
          <div className="dash-toolbar" ref={listHeading} tabIndex={-1}>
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

          {notice && <p className="dash-plan-feedback" role="status">{notice}</p>}
          {filtered.length ? (
            <div className="dash-plan-grid">
              {filtered.map((plan) => (
                <article className="dash-plan-card" key={plan.id}>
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
                    <div className="dash-plan-card__actions">
                      {plan.status === "draft" && plan.canDeleteDraft && plan.inputVersion != null && (
                        <button className="dash-btn dash-btn--ghost" type="button" aria-label={`Delete draft: ${plan.name}`} onClick={event => {
                          trigger.current = event.currentTarget;
                          setNotice("");
                          setError("");
                          setSelected(plan);
                        }}>
                          <Trash2 size={14} aria-hidden="true" /> Delete draft
                        </button>
                      )}
                      <Link
                        className="dash-plan-card__open"
                        to={`/plan/${plan.id}/${plan.comparisonId ? "compare?run=" + plan.comparisonId : plan.hasComparison ? "compare" : "edit"}`}
                      >
                        {plan.status === "draft" ? "Continue draft" : "Open plan"}
                        <ArrowUpRight size={14} strokeWidth={2} aria-hidden="true" />
                      </Link>
                    </div>
                  </div>
                </article>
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
        <dialog className="dash-confirm" ref={dialog} aria-labelledby="delete-draft-title" onCancel={event => {
          event.preventDefault();
          if (!deleting) close();
        }}>
          <h2 id="delete-draft-title">Delete draft?</h2>
          <p>“{selected?.name}” will be removed from your saved plans on all devices.</p>
          {error && <p role="alert">{error}</p>}
          <div className="dash-plan-card__actions">
            <button type="button" className="dash-btn dash-btn--ghost" autoFocus disabled={deleting} onClick={() => close()}>Keep draft</button>
            <button type="button" className="dash-btn dash-btn--primary" disabled={deleting} onClick={() => void removeDraft()}>{deleting ? "Deleting…" : "Delete draft"}</button>
          </div>
        </dialog>
      </main>
    </DashboardLayout>
  );
}
