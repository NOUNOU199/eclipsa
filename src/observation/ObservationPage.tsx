import { useEffect, useMemo, useRef, useState } from "react";
import { Link, useParams, useSearchParams } from "react-router-dom";
import { Menu, X } from "lucide-react";
import StarGlyph from "../components/StarGlyph";
import {
  ObservationProvider,
  useObservation,
} from "./ObservationContext";
import { ObservationBackdrop } from "./ObservationBackdrop";
import { SummaryPanel } from "./SummaryPanel";
import { TargetSection } from "./TargetSection";
import { LocationsSection } from "./LocationsSection";
import { DatesSection } from "./DatesSection";
import { TransportSection } from "./TransportSection";
import { EquipmentSection } from "./EquipmentSection";
import { NotesSection } from "./NotesSection";
import { ReviewSection } from "./ReviewSection";
import { ActionBar } from "./ActionBar";
import { IssuesList } from "./IssuesList";
import WizardSidebar from "./WizardSidebar";
import { SECTIONS } from "./derive";
import { validateRequest } from "./validation";
import { S, fill } from "./strings";
import { relativeSavedLabel } from "./time";
import { goToField, STEP_NAVIGATE_EVENT } from "./focus";
import { useReducedMotion } from "../hooks/useReducedMotion";
import type { SectionId } from "./types";
import { ArrowLeftIcon, ArrowRightIcon, MoonIcon } from "./Icons";
import "../styles/observation.css";

type RailMode = "expanded" | "collapsed" | "hidden";

function Toasts() {
  const { toasts, dismissToast } = useObservation();
  if (toasts.length === 0) return null;
  return (
    <div className="obs-toasts" aria-live="polite">
      {toasts.map((toast) => (
        <div className="obs-toast" key={toast.id}>
          <span>{toast.message}</span>
          {toast.secondaryLabel ? (
            <button
              type="button"
              className="obs-toast__action"
              onClick={() => {
                toast.onSecondary?.();
                dismissToast(toast.id);
              }}
            >
              {toast.secondaryLabel}
            </button>
          ) : null}
          {toast.actionLabel && toast.onAction ? (
            <button
              type="button"
              className="obs-toast__action"
              onClick={() => {
                toast.onAction?.();
                dismissToast(toast.id);
              }}
            >
              {toast.actionLabel}
            </button>
          ) : null}
          <button
            type="button"
            className="obs-toast__close"
            aria-label={S.misc.close}
            onClick={() => dismissToast(toast.id)}
          >
            ×
          </button>
        </div>
      ))}
    </div>
  );
}

function WizardNav({
  onPrevious,
  onContinue,
  onSave,
  saving,
  isFirst,
}: {
  onPrevious: () => void;
  onContinue: () => void;
  onSave: () => void;
  saving: boolean;
  isFirst: boolean;
}) {
  return (
    <footer className="obs-wizard-nav" aria-label="Step navigation">
      <div className="obs-wizard-nav__left">
        <button
          type="button"
          className="obs-btn obs-btn--ghost"
          onClick={onPrevious}
          disabled={isFirst}
        >
          <ArrowLeftIcon size={15} />
          Previous
        </button>
        <button
          type="button"
          className="obs-btn obs-btn--ghost obs-wizard-nav__save"
          onClick={onSave}
          disabled={saving}
        >
          {saving ? S.actions.saving : S.actions.saveDraft}
        </button>
      </div>
      <button
        type="button"
        className="obs-btn obs-btn--light obs-wizard-nav__next"
        onClick={onContinue}
      >
        Continue
        <ArrowRightIcon size={16} />
      </button>
    </footer>
  );
}

function ObservationInner() {
  const { id } = useParams();
  const {
    request,
    loading,
    readOnly,
    nightVision,
    toggleNightVision,
    offline,
    saveNow,
    saveState,
    lastSavedAt,
    notify,
  } = useObservation();
  const reducedMotion = useReducedMotion();
  const [active, setActive] = useState<SectionId>("targets");
  const [attempted, setAttempted] = useState(false);
  const [maxUnlocked, setMaxUnlocked] = useState(0);
  const [railMode, setRailMode] = useState<RailMode>("expanded");
  const [summaryOpen, setSummaryOpen] = useState(false);
  const [stepsOpen, setStepsOpen] = useState(false);
  const initialized = useRef(false);
  const stepsCloseRef = useRef<HTMLButtonElement>(null);
  const activeRef = useRef<SectionId>(active);

  useEffect(() => {
    activeRef.current = active;
  }, [active]);

  const issues = useMemo(() => validateRequest(request), [request]);
  const activeIndex = Math.max(
    0,
    SECTIONS.findIndex((section) => section.id === active)
  );
  const activeSection = SECTIONS[activeIndex];

  const saveLabel = readOnly
    ? S.actions.readonly
    : saveState === "saving"
      ? S.rail.saving
      : saveState === "error"
        ? S.rail.savingError
        : lastSavedAt
          ? fill(S.rail.savedAgo, { time: relativeSavedLabel(lastSavedAt) })
          : S.rail.saved;

  useEffect(() => {
    document.title = "Describe the observation — AstroGaze";
  }, []);

  useEffect(() => {
    if (id || loading || !request.id) return;
    const target = `/plan/${request.id}/edit`;
    if (window.location.pathname !== target) {
      window.history.replaceState({}, "", target);
    }
  }, [id, loading, request.id]);

  // Resume at the first step that still needs attention.
  useEffect(() => {
    if (loading || initialized.current) return;
    initialized.current = true;
    const initialIssues = validateRequest(request);
    let unlock = 0;
    for (let index = 0; index < SECTIONS.length; index += 1) {
      const hasError = initialIssues.some(
        (issue) =>
          issue.severity === "error" && issue.fixAction === SECTIONS[index].id
      );
      if (hasError) {
        unlock = index;
        break;
      }
      unlock = Math.min(SECTIONS.length - 1, index + 1);
    }
    setMaxUnlocked(unlock);
    setActive(SECTIONS[Math.min(unlock, SECTIONS.length - 1)].id);
  }, [loading, request]);

  useEffect(() => {
    const handler = (event: Event) => {
      const detail = (event as CustomEvent<{ section?: SectionId }>).detail;
      const section = detail?.section;
      if (!section) return;
      const index = SECTIONS.findIndex((item) => item.id === section);
      if (index < 0) return;
      if (activeRef.current !== section) {
        setAttempted(false);
        window.scrollTo({
          top: 0,
          behavior: reducedMotion ? "auto" : "smooth",
        });
      }
      setActive(section);
      setMaxUnlocked((value) => Math.max(value, index));
    };
    window.addEventListener(STEP_NAVIGATE_EVENT, handler);
    return () => window.removeEventListener(STEP_NAVIGATE_EVENT, handler);
  }, [reducedMotion]);

  useEffect(() => {
    if (!stepsOpen && !summaryOpen) return;
    const previous = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    const onKey = (event: KeyboardEvent) => {
      if (event.key === "Escape") {
        setStepsOpen(false);
        setSummaryOpen(false);
      }
    };
    window.addEventListener("keydown", onKey);
    if (stepsOpen) stepsCloseRef.current?.focus();
    return () => {
      document.body.style.overflow = previous;
      window.removeEventListener("keydown", onKey);
    };
  }, [stepsOpen, summaryOpen]);

  const goToStep = (section: SectionId) => {
    setActive(section);
    setAttempted(false);
    window.scrollTo({ top: 0, behavior: reducedMotion ? "auto" : "smooth" });
  };

  const handleSelect = (section: SectionId) => {
    const index = SECTIONS.findIndex((item) => item.id === section);
    if (index > maxUnlocked) return;
    goToStep(section);
    setStepsOpen(false);
  };

  const handlePrevious = () => {
    const previous = SECTIONS[activeIndex - 1];
    if (previous) goToStep(previous.id);
  };

  const handleContinue = () => {
    const stepErrors = issues.filter(
      (issue) => issue.severity === "error" && issue.fixAction === active
    );
    if (stepErrors.length > 0) {
      setAttempted(true);
      const first = stepErrors[0];
      window.setTimeout(() => goToField(active, first.fieldPath), 40);
      return;
    }
    setAttempted(false);
    void saveNow();
    const nextIndex = activeIndex + 1;
    if (nextIndex < SECTIONS.length) {
      setMaxUnlocked((value) => Math.max(value, nextIndex));
      goToStep(SECTIONS[nextIndex].id);
    }
  };

  const handleSave = () => {
    void saveNow().then(() => {
      notify({ message: S.actions.toastSaved });
    });
  };

  const showSteps = () => {
    if (window.matchMedia("(max-width: 1199px)").matches) {
      setStepsOpen(true);
    } else {
      setRailMode("expanded");
    }
  };

  const stepErrors = issues.filter(
    (issue) => issue.severity === "error" && issue.fixAction === active
  );
  const railIssues =
    active === "review"
      ? issues
      : issues.filter((issue) => issue.fixAction === active);
  const showIssuesRail =
    active === "review" || (attempted && stepErrors.length > 0);

  if (loading) {
    return (
      <div className="obs-page">
        <ObservationBackdrop />
        <div className="obs-loading" role="status" aria-live="polite">
          <span className="obs-spinner" aria-hidden="true" />
          <p>Loading your draft...</p>
        </div>
      </div>
    );
  }

  const renderSection = () => {
    switch (active) {
      case "targets":
        return <TargetSection />;
      case "locations":
        return <LocationsSection />;
      case "dates":
        return <DatesSection />;
      case "transport":
        return <TransportSection />;
      case "equipment":
        return <EquipmentSection />;
      case "notes":
        return <NotesSection />;
      case "review":
        return <ReviewSection issues={issues} />;
      default:
        return null;
    }
  };

  const sidebar = (
    <WizardSidebar
      request={request}
      issues={issues}
      active={active}
      maxUnlocked={maxUnlocked}
      onSelect={handleSelect}
      collapsed={railMode === "collapsed"}
      onCollapse={() =>
        setRailMode((mode) =>
          mode === "collapsed" ? "expanded" : "collapsed"
        )
      }
      onHide={() => setRailMode("hidden")}
      saveLabel={saveLabel}
      saveError={saveState === "error"}
    />
  );

  return (
    <div className={`obs-page${nightVision ? " is-night" : ""}`}>
      <ObservationBackdrop />

      <header className="obs-topbar">
        <div className="obs-topbar__left">
          <Link className="obs-brand" to="/" aria-label={`${S.brand} home`}>
            <StarGlyph className="obs-brand__star" size={12} />
            <span>{S.brand}</span>
          </Link>
          <Link className="obs-topbar__back" to="/dashboard">
            <ArrowLeftIcon size={14} />
            <span>{S.nav.dashboard}</span>
          </Link>
        </div>

        <span
          className={`obs-status-pill obs-status-pill--${request.status}`}
        >
          {S.status[request.status]}
        </span>

        <div className="obs-topbar__right">
          <span
            className={`obs-save-status${
              saveState === "error" ? " is-error" : ""
            }`}
            aria-live="polite"
          >
            <span className="obs-save-status__dot" aria-hidden="true" />
            {saveLabel}
          </span>
          <button
            type="button"
            className="obs-btn obs-btn--ghost obs-btn--sm"
            onClick={() => setSummaryOpen(true)}
            aria-haspopup="dialog"
          >
            View draft
          </button>
          {railMode === "hidden" ? (
            <button
              type="button"
              className="obs-btn obs-btn--ghost obs-btn--sm obs-steps-restore"
              onClick={showSteps}
            >
              Show steps
            </button>
          ) : null}
          <button
            type="button"
            className="obs-btn obs-btn--ghost obs-btn--sm obs-steps-trigger--mobile"
            onClick={() => setStepsOpen(true)}
            aria-haspopup="dialog"
          >
            <Menu size={15} strokeWidth={1.8} aria-hidden="true" />
            Steps
          </button>
          <button
            type="button"
            className={`obs-night-toggle${nightVision ? " is-on" : ""}`}
            aria-pressed={nightVision}
            title={nightVision ? S.nav.nightVisionOn : S.nav.nightVisionOff}
            onClick={toggleNightVision}
          >
            <MoonIcon size={15} />
            <span>{S.nav.nightVision}</span>
          </button>
        </div>
      </header>

      {offline ? (
        <p className="obs-offline" role="status">
          {S.actions.offline}
        </p>
      ) : null}

      <div
        className={`obs-wizard${
          railMode === "hidden" ? " obs-wizard--hidden" : ""
        }`}
        data-rail={railMode}
      >
        {railMode !== "hidden" ? sidebar : null}

        <main className="obs-main obs-wizard__main" id="main" onBlur={() => void saveNow()}>
          <div className="obs-step-progress">
            <div className="obs-step-progress__meta">
              <span>
                Step {activeIndex + 1} of {SECTIONS.length}
              </span>
              <span>{activeSection.title}</span>
            </div>
            <div
              className="obs-step-progress__track"
              role="progressbar"
              aria-valuemin={1}
              aria-valuemax={SECTIONS.length}
              aria-valuenow={activeIndex + 1}
              aria-label="Planning progress"
            >
              <span
                style={{
                  width: `${((activeIndex + 1) / SECTIONS.length) * 100}%`,
                }}
              />
            </div>
          </div>

          {attempted && stepErrors.length > 0 ? (
            <div className="obs-step-alert obs-step-alert--inline">
              <IssuesList issues={stepErrors} id="step-issues" />
            </div>
          ) : null}

          <div className="obs-step" key={active}>
            {renderSection()}
          </div>

          {active === "review" ? (
            <ActionBar issues={issues} onPrevious={handlePrevious} />
          ) : (
            <WizardNav
              onPrevious={handlePrevious}
              onContinue={handleContinue}
              onSave={handleSave}
              saving={saveState === "saving"}
              isFirst={activeIndex === 0}
            />
          )}
        </main>

        {showIssuesRail ? (
          <aside className="obs-issues-rail" aria-label="Validation issues">
            <div className="obs-issues-rail__head">
              <div>
                <p className="obs-eyebrow">Validation</p>
                <h2 className="obs-issues-rail__title">Issues</h2>
              </div>
              <span className="obs-issues-rail__count">{railIssues.length}</span>
            </div>
            <IssuesList issues={railIssues} id="issues-rail-list" />
          </aside>
        ) : null}
      </div>

      <SummaryPanel
        issues={issues}
        open={summaryOpen}
        onClose={() => setSummaryOpen(false)}
      />

      {stepsOpen ? (
        <>
          <div
            className="obs-drawer-backdrop"
            aria-hidden="true"
            onClick={() => setStepsOpen(false)}
          />
          <aside
            className="obs-steps-drawer"
            role="dialog"
            aria-modal="true"
            aria-label="Planning steps"
          >
            <div className="obs-steps-drawer__head">
              <div>
                <p className="obs-eyebrow">Planning</p>
                <p className="obs-steps-drawer__title">Steps</p>
              </div>
              <button
                type="button"
                ref={stepsCloseRef}
                className="obs-icon-btn"
                aria-label="Close steps"
                onClick={() => setStepsOpen(false)}
              >
                <X size={17} />
              </button>
            </div>
            <WizardSidebar
              request={request}
              issues={issues}
              active={active}
              maxUnlocked={maxUnlocked}
              onSelect={handleSelect}
              saveLabel={saveLabel}
              saveError={saveState === "error"}
              mobile
            />
          </aside>
        </>
      ) : null}

      <Toasts />
    </div>
  );
}

export default function ObservationPage() {
  const { id } = useParams();
  const [params] = useSearchParams();
  const duplicateId = params.get("duplicate");
  const draftId = id ?? duplicateId ?? undefined;

  return (
    <ObservationProvider draftId={draftId} duplicate={Boolean(duplicateId)}>
      <ObservationInner />
    </ObservationProvider>
  );
}
