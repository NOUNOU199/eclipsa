import { useEffect, useRef } from "react";
import { RequestSummary } from "./RequestSummary";
import { useObservation } from "./ObservationContext";
import { S } from "./strings";
import { issueCounts } from "./validation";
import type { ValidationIssue } from "./types";
import { goToField } from "./focus";
import { CloseIcon } from "./Icons";

export function SummaryPanel({
  issues,
  open,
  onClose,
}: {
  issues: ValidationIssue[];
  open: boolean;
  onClose: () => void;
}) {
  const counts = issueCounts(issues);
  const { request } = useObservation();
  const closeRef = useRef<HTMLButtonElement>(null);

  useEffect(() => {
    if (!open) return;
    closeRef.current?.focus();
    const onKey = (event: KeyboardEvent) => {
      if (event.key === "Escape") onClose();
    };
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [open, onClose]);

  return (
    <>
      {open ? (
        <div
          className="obs-summary-backdrop"
          aria-hidden="true"
          onClick={onClose}
        />
      ) : null}
      <aside
        className={`obs-summary-panel${open ? " is-open" : ""}`}
        aria-label={S.review.summaryTitle}
      >
        <div className="obs-summary-panel__head">
          <div>
            <p className="obs-eyebrow">{S.review.summaryTitle}</p>
            <h2 className="obs-summary-panel__title">
              {S.status[request.status]}
            </h2>
          </div>
          <button
            type="button"
            ref={closeRef}
            className="obs-icon-btn obs-summary-panel__close"
            aria-label={S.actions.summaryClose}
            onClick={onClose}
          >
            <CloseIcon size={16} />
          </button>
        </div>
        <div className="obs-summary-panel__scroll">
          <RequestSummary compact onNavigate={() => onClose()} />
        </div>
        <button
          type="button"
          className={`obs-summary-issues${
            counts.errors > 0 ? " has-errors" : ""
          }`}
          onClick={() => {
            onClose();
            goToField("review", "issues-list");
          }}
        >
          <span>{S.review.issuesTitle}</span>
          <span className="obs-summary-issues__count obs-tnum">
            {counts.errors > 0
              ? `${counts.errors} ${counts.errors === 1 ? "error" : "errors"}`
              : `${counts.total} total`}
          </span>
        </button>
      </aside>
    </>
  );
}

export function SummaryToggleButton({
  count,
  onClick,
}: {
  count: number;
  onClick: () => void;
}) {
  return (
    <button type="button" className="obs-btn obs-btn--ghost obs-btn--sm" onClick={onClick}>
      {count > 0
        ? `Request summary (${count} issues)`
        : "Request summary"}
    </button>
  );
}
