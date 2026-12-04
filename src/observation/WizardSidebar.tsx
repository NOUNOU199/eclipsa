import { useMemo } from "react";
import {
  CalendarDays,
  Check,
  ClipboardCheck,
  Lock,
  MapPin,
  NotebookPen,
  PanelLeftClose,
  PanelLeftOpen,
  Route,
  Target,
  Telescope,
  TriangleAlert,
  X,
  type LucideIcon,
} from "lucide-react";
import { SECTIONS, sectionStatus } from "./derive";
import type {
  ObservationRequest,
  SectionId,
  ValidationIssue,
} from "./types";

const STEP_ICONS: Record<SectionId, LucideIcon> = {
  targets: Target,
  locations: MapPin,
  dates: CalendarDays,
  transport: Route,
  equipment: Telescope,
  notes: NotebookPen,
  review: ClipboardCheck,
};

type WizardSidebarProps = {
  request: ObservationRequest;
  issues: ValidationIssue[];
  active: SectionId;
  maxUnlocked: number;
  onSelect: (section: SectionId) => void;
  collapsed?: boolean;
  onCollapse?: () => void;
  onHide?: () => void;
  saveLabel: string;
  saveError?: boolean;
  mobile?: boolean;
};

export default function WizardSidebar({
  request,
  issues,
  active,
  maxUnlocked,
  onSelect,
  collapsed = false,
  onCollapse,
  onHide,
  saveLabel,
  saveError = false,
  mobile = false,
}: WizardSidebarProps) {
  const steps = useMemo(
    () =>
      SECTIONS.map((section, index) => ({
        ...section,
        index,
        status: sectionStatus(request, issues, section.id),
      })),
    [request, issues]
  );

  return (
    <aside
      className={`obs-wizard-rail${collapsed ? " is-collapsed" : ""}${
        mobile ? " obs-wizard-rail--mobile" : ""
      }`}
      aria-label="Planning steps"
    >
      <div className="obs-wizard-rail__head">
        {!collapsed ? (
          <span className="obs-wizard-rail__label">Steps</span>
        ) : null}
        {!mobile ? (
          <div className="obs-wizard-rail__controls">
            {onCollapse ? (
              <button
                type="button"
                className="obs-wizard-rail__icon-btn"
                onClick={onCollapse}
                aria-label={collapsed ? "Expand steps" : "Collapse steps"}
                title={collapsed ? "Expand steps" : "Collapse steps"}
              >
                {collapsed ? (
                  <PanelLeftOpen size={15} strokeWidth={1.7} />
                ) : (
                  <PanelLeftClose size={15} strokeWidth={1.7} />
                )}
              </button>
            ) : null}
            {onHide ? (
              <button
                type="button"
                className="obs-wizard-rail__icon-btn"
                onClick={onHide}
                aria-label="Hide steps"
                title="Hide steps"
              >
                <X size={15} strokeWidth={1.7} />
              </button>
            ) : null}
          </div>
        ) : null}
      </div>

      <ol className="obs-wizard-rail__list">
        {steps.map((step) => {
          const Icon = STEP_ICONS[step.id];
          const locked = step.index > maxUnlocked;
          const isActive = step.id === active;
          const done =
            !locked &&
            (step.status === "complete" || step.status === "unknown_info");
          const attention = !locked && step.status === "needs_attention";
          const meta = locked
            ? "Locked"
            : attention
              ? "Needs attention"
              : done
                ? "Complete"
                : `Step ${step.number}`;

          return (
            <li key={step.id}>
              <button
                type="button"
                className={`obs-wizard-step${isActive ? " is-active" : ""}${
                  done ? " is-complete" : ""
                }${attention ? " has-attention" : ""}${
                  locked ? " is-locked" : ""
                }`}
                onClick={() => onSelect(step.id)}
                disabled={locked}
                aria-current={isActive ? "step" : undefined}
                aria-label={`Step ${step.number}: ${step.title}${
                  locked ? " (locked)" : ""
                }`}
                title={collapsed ? step.title : undefined}
              >
                <span className="obs-wizard-step__icon" aria-hidden="true">
                  {locked ? (
                    <Lock size={14} strokeWidth={1.7} />
                  ) : done && !isActive ? (
                    <Check size={16} strokeWidth={2} />
                  ) : (
                    <Icon size={17} strokeWidth={1.6} />
                  )}
                </span>
                {!collapsed ? (
                  <span className="obs-wizard-step__text">
                    <span className="obs-wizard-step__title">
                      {step.title}
                    </span>
                    <span className="obs-wizard-step__meta">{meta}</span>
                  </span>
                ) : null}
                {!collapsed && attention ? (
                  <TriangleAlert
                    className="obs-wizard-step__alert"
                    size={14}
                    strokeWidth={1.7}
                    aria-hidden="true"
                  />
                ) : null}
              </button>
            </li>
          );
        })}
      </ol>

      {!collapsed ? (
        <div
          className={`obs-wizard-rail__saved${
            saveError ? " is-error" : ""
          }`}
          aria-live="polite"
        >
          <span className="obs-wizard-rail__dot" aria-hidden="true" />
          {saveLabel}
        </div>
      ) : null}
    </aside>
  );
}
