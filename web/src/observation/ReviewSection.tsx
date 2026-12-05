import { SectionCard } from "./ui";
import { RequestSummary } from "./RequestSummary";
import { IssuesList } from "./IssuesList";
import { S } from "./strings";
import type { ValidationIssue } from "./types";

export function ReviewSection({ issues }: { issues: ValidationIssue[] }) {
  return (
    <SectionCard
      id="review"
      number={S.review.number}
      title={S.review.title}
      helper={S.review.helper}
    >
      <div className="obs-review">
        <RequestSummary />
        <IssuesList issues={issues} />
        <div className="visually-hidden" aria-live="polite">
          {issues.length} issues
        </div>
      </div>
    </SectionCard>
  );
}
