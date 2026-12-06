import { CloudOff, RefreshCw } from "lucide-react";
import { NightVisionToggle } from "../observation/NightVision";
import DashStarfield from "./DashStarfield";

type DashboardErrorProps = {
  onRetry: () => void;
  title?: string;
  description?: string;
};

export default function DashboardError({
  onRetry,
  title = "The dashboard lost the sky",
  description = "We could not load your observatory data. Check your connection and try again.",
}: DashboardErrorProps) {
  return (
    <div className="dashboard">
      <DashStarfield />
      <div className="dash-fallback-tools"><NightVisionToggle /></div>
      <div className="dash-error" role="alert">
        <span className="dash-error__icon" aria-hidden="true">
          <CloudOff size={26} strokeWidth={1.5} />
        </span>
        <h1 className="dash-error__title">{title}</h1>
        <p className="dash-error__text">{description}</p>
        <button
          type="button"
          className="dash-btn dash-btn--primary"
          onClick={onRetry}
        >
          <RefreshCw size={16} strokeWidth={2} aria-hidden="true" />
          Retry
        </button>
      </div>
    </div>
  );
}
