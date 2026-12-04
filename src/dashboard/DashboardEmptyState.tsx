import type { LucideIcon } from "lucide-react";
import { Link } from "react-router-dom";

type DashboardEmptyStateProps = {
  icon: LucideIcon;
  title: string;
  description: string;
  actionLabel?: string;
  actionTo?: string;
  compact?: boolean;
};

export default function DashboardEmptyState({
  icon: Icon,
  title,
  description,
  actionLabel,
  actionTo,
  compact = false,
}: DashboardEmptyStateProps) {
  return (
    <div className={`dash-empty${compact ? " dash-empty--compact" : ""}`}>
      <span className="dash-empty__icon" aria-hidden="true">
        <Icon size={22} strokeWidth={1.4} />
      </span>
      <div className="dash-empty__copy">
        <p className="dash-empty__title">{title}</p>
        <p className="dash-empty__text">{description}</p>
      </div>
      {actionLabel && actionTo ? (
        <Link className="dash-btn dash-btn--ghost" to={actionTo}>
          {actionLabel}
        </Link>
      ) : null}
    </div>
  );
}
