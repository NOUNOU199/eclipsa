import {
  useEffect,
  useMemo,
  useState,
} from "react";
import { Link, useParams, useSearchParams } from "react-router-dom";
import StarGlyph from "../components/StarGlyph";
import {
  ObservationProvider,
  useObservation,
} from "./ObservationContext";
import { ObservationBackdrop } from "./ObservationBackdrop";
import { StepRail } from "./StepRail";
import { SummaryPanel, SummaryToggleButton } from "./SummaryPanel";
import { TargetSection } from "./TargetSection";
import { LocationsSection } from "./LocationsSection";
import { DatesSection } from "./DatesSection";
import { TransportSection } from "./TransportSection";
import { EquipmentSection } from "./EquipmentSection";
import { NotesSection } from "./NotesSection";
import { ReviewSection } from "./ReviewSection";
import { ActionBar } from "./ActionBar";
import { SECTIONS } from "./derive";
import { validateRequest } from "./validation";
import { S } from "./strings";
import type { SectionId } from "./types";
import { ArrowLeftIcon, MoonIcon } from "./Icons";
import "../styles/observation.css";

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

function MobileStepper({
  active,
  onNavigate,
}: {
  active: SectionId;
  onNavigate: (id: SectionId) => void;
}) {
  const index = SECTIONS.findIndex((section) => section.id === active);
  const section = SECTIONS[Math.max(0, index)];
  return (
    <div className="obs-mobile-stepper">
      <div className="obs-mobile-stepper__label">
        <span className="obs-eyebrow">
          Step {index + 1} of {SECTIONS.length}
        </span>
        <span>{section?.title}</span>
      </div>
      <div className="obs-mobile-stepper__track" aria-hidden="true">
        <span
          style={{ width: `${((index + 1) / SECTIONS.length) * 100}%` }}
        />
      </div>
      <div className="obs-mobile-stepper__rail" role="tablist" aria-label={S.rail.label}>
        {SECTIONS.map((item) => (
          <button
            key={item.id}
            type="button"
            role="tab"
            aria-selected={item.id === active}
            className={item.id === active ? "is-active" : ""}
            onClick={() => onNavigate(item.id)}
            aria-label={item.title}
          >
            {item.number}
          </button>
        ))}
      </div>
    </div>
  );
}

function ObservationInner() {
  const { id } = useParams();
  const {
    request,
    loading,
    nightVision,
    toggleNightVision,
    offline,
    saveNow,
  } = useObservation();
  const [active, setActive] = useState<SectionId>("targets");
  const [summaryOpen, setSummaryOpen] = useState(false);

  const issues = useMemo(() => validateRequest(request), [request]);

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

  useEffect(() => {
    if (loading || !request.id) return;
    const key = `astrogaze.observation.scroll.${request.id}`;
    const saved = Number(window.localStorage.getItem(key) ?? "0");
    if (Number.isFinite(saved) && saved > 0) {
      const timer = window.setTimeout(() => window.scrollTo(0, saved), 500);
      return () => window.clearTimeout(timer);
    }
    return undefined;
  }, [loading, request.id]);

  useEffect(() => {
    if (loading || !request.id) return;
    const key = `astrogaze.observation.scroll.${request.id}`;
    let frame = 0;
    const onScroll = () => {
      if (frame) return;
      frame = requestAnimationFrame(() => {
        frame = 0;
        try {
          window.localStorage.setItem(key, String(window.scrollY));
        } catch {
          /* ignore */
        }
      });
    };
    window.addEventListener("scroll", onScroll, { passive: true });
    return () => {
      window.removeEventListener("scroll", onScroll);
      if (frame) cancelAnimationFrame(frame);
    };
  }, [loading, request.id]);

  useEffect(() => {
    if (loading) return;
    let frame = 0;
    const updateActive = () => {
      frame = 0;
      let current: SectionId = SECTIONS[0].id;
      for (const section of SECTIONS) {
        const node = document.getElementById(section.id);
        if (node && node.getBoundingClientRect().top <= 170) {
          current = section.id;
        }
      }
      setActive(current);
    };
    const onScroll = () => {
      if (frame) return;
      frame = requestAnimationFrame(updateActive);
    };
    updateActive();
    window.addEventListener("scroll", onScroll, { passive: true });
    window.addEventListener("resize", onScroll);
    return () => {
      window.removeEventListener("scroll", onScroll);
      window.removeEventListener("resize", onScroll);
      if (frame) cancelAnimationFrame(frame);
    };
  }, [loading]);

  const navigateSection = (id: SectionId) => {
    document
      .getElementById(id)
      ?.scrollIntoView({ behavior: "smooth", block: "start" });
  };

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
          <SummaryToggleButton
            count={issues.filter((issue) => issue.severity === "error").length}
            onClick={() => setSummaryOpen(true)}
          />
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

      <div className="obs-layout">
        <StepRail
          issues={issues}
          active={active}
          onNavigate={navigateSection}
        />

        <main className="obs-main" id="main" onBlur={() => void saveNow()}>
          <div className="obs-heading">
            <p className="obs-eyebrow">{S.eyebrow}</p>
            <h1 className="obs-heading__title">{S.title}</h1>
            <p className="obs-heading__intro">{S.intro}</p>
            <p className="obs-heading__hint">{S.unknownHint}</p>
          </div>

          <MobileStepper active={active} onNavigate={navigateSection} />

          <div className="obs-sections">
            <TargetSection />
            <LocationsSection />
            <DatesSection />
            <TransportSection />
            <EquipmentSection />
            <NotesSection />
            <ReviewSection issues={issues} />
          </div>

          <ActionBar issues={issues} />
        </main>

        <SummaryPanel
          issues={issues}
          open={summaryOpen}
          onClose={() => setSummaryOpen(false)}
        />
      </div>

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
