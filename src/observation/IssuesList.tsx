import type { ValidationIssue } from "./types";
import { S } from "./strings";
import { goToField } from "./focus";
import { ErrorIcon, InfoIcon, WarningIcon } from "./Icons";

const ICONS = {
  error: ErrorIcon,
  warning: WarningIcon,
  info: InfoIcon,
};

export function IssuesList({
  issues,
  id = "issues-list",
}: {
  issues: ValidationIssue[];
  id?: string;
}) {
  return (
    <div className="obs-issues" id={id} tabIndex={-1}>
      <div className="obs-issues__head">
        <h3 className="obs-subtitle">
          {S.review.issuesTitle}{" "}
          <span className="obs-tnum">({issues.length})</span>
        </h3>
        {issues.length > 0 &&
        !issues.some((issue) => issue.severity === "error") ? (
          <p className="obs-hint">{S.review.warningsOnly}</p>
        ) : null}
      </div>
      {issues.length === 0 ? (
        <p className="obs-issues__empty">
          <InfoIcon size={15} />
          {S.review.noIssues}
        </p>
      ) : (
        <ul className="obs-issues__list">
          {issues.map((issue) => {
            const Icon = ICONS[issue.severity];
            return (
              <li
                key={issue.id}
                className={`obs-issue obs-issue--${issue.severity}`}
              >
                <span className="obs-issue__icon" aria-hidden="true">
                  <Icon size={15} />
                </span>
                <span className="obs-issue__body">
                  <span className="obs-issue__severity">
                    {S.review.severity[issue.severity]}
                  </span>
                  <span>{issue.message}</span>
                </span>
                <button
                  type="button"
                  className="obs-btn obs-btn--ghost obs-btn--sm"
                  onClick={() => goToField(issue.fixAction, issue.fieldPath)}
                >
                  {S.review.fix}
                </button>
              </li>
            );
          })}
        </ul>
      )}
    </div>
  );
}
