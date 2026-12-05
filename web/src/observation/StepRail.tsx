import { useObservation } from "./ObservationContext";
import { SECTIONS, sectionStatus } from "./derive";
import { useMemo } from "react";
import type { SectionId, ValidationIssue } from "./types";
import { S, fill } from "./strings";
import { relativeSavedLabel } from "./time";

const STATUS_LABELS: Record<string, string> = {
  not_started: "Not started",
  in_progress: "In progress",
  complete: "Complete",
  needs_attention: "Needs attention",
  unknown_info: "Unknown information",
};

export function StepRail({
  issues,
  active,
  onNavigate,
}: {
  issues: ValidationIssue[];
  active: SectionId;
  onNavigate: (id: SectionId) => void;
}) {
  const { request, saveState, lastSavedAt, readOnly } = useObservation();

  const statuses = useMemo(
    () =>
      SECTIONS.map((section) => ({
        ...section,
        status: sectionStatus(request, issues, section.id),
      })),
    [request, issues]
  );

  const completed = statuses.filter(
    (section) =>
      section.status === "complete" || section.status === "unknown_info"
  ).length;

  const saveLabel = readOnly
    ? S.actions.readonly
    : saveState === "saving"
    ? S.rail.saving
    : saveState === "error"
    ? S.rail.savingError
    : lastSavedAt
    ? fill(S.rail.savedAgo, { time: relativeSavedLabel(lastSavedAt) })
    : S.rail.saved;

  return (
    <nav className="obs-rail" aria-label={S.rail.label}>
      <div className="obs-rail__progress" aria-hidden="true">
        <span
          style={{ width: `${(completed / SECTIONS.length) * 100}%` }}
        />
      </div>
      <ol className="obs-rail__list">
        {statuses.map((section) => {
          const isActive = active === section.id;
          return (
            <li key={section.id}>
              <button
                type="button"
                className={`obs-rail__item obs-rail__item--${section.status}${
                  isActive ? " is-active" : ""
                }`}
                aria-current={isActive ? "step" : undefined}
                onClick={() => onNavigate(section.id)}
              >
                <span className="obs-rail__number obs-tnum">
                  {section.number}
                </span>
                <span className="obs-rail__title">{section.title}</span>
                <span
                  className={`obs-status-dot obs-status-dot--${section.status}`}
                  title={STATUS_LABELS[section.status]}
                  aria-label={STATUS_LABELS[section.status]}
                />
              </button>
            </li>
          );
        })}
      </ol>
      <p
        className={`obs-rail__saved${
          saveState === "error" ? " is-error" : ""
        }`}
        aria-live="polite"
      >
        <span className="obs-status-dot obs-status-dot--saved" aria-hidden="true" />
        {saveLabel}
      </p>
    </nav>
  );
}
