import "../styles/dashboard.css";
import { useEffect } from "react";
import { useSearchParams } from "react-router-dom";
import { CloudOff, RefreshCw } from "lucide-react";
import DashboardHeader from "../dashboard/DashboardHeader";
import DashboardLayout from "../dashboard/DashboardLayout";
import DashboardSkeleton from "../dashboard/DashboardSkeleton";
import DashStarfield from "../dashboard/DashStarfield";
import ResumeTrip from "../dashboard/ResumeTrip";
import LatestTrip from "../dashboard/LatestTrip";
import SavedPlans from "../dashboard/SavedPlans";
import LatestSession from "../dashboard/LatestSession";
import FollowingFeed from "../dashboard/FollowingFeed";
import { useDashboardData } from "../dashboard/useDashboardData";

export default function Dashboard() {
  const [params] = useSearchParams();
  const empty = params.get("empty") === "1";
  const { status, data, reload } = useDashboardData(empty);

  useEffect(() => {
    document.title = "Dashboard — AstroGaze";
  }, []);

  if (status === "error") {
    return (
      <div className="dashboard">
        <DashStarfield />
        <div className="dash-error" role="alert">
          <span className="dash-error__icon" aria-hidden="true">
            <CloudOff size={26} strokeWidth={1.5} />
          </span>
          <h1 className="dash-error__title">The dashboard lost the sky</h1>
          <p className="dash-error__text">
            We could not load your observatory data. Check your connection and
            try again.
          </p>
          <button
            type="button"
            className="dash-btn dash-btn--primary"
            onClick={reload}
          >
            <RefreshCw size={16} strokeWidth={2} aria-hidden="true" />
            Retry
          </button>
        </div>
      </div>
    );
  }

  if (status === "loading" || !data) {
    return <DashboardSkeleton />;
  }

  return (
    <DashboardLayout observer={data.observer}>
      <main className="dash-content" aria-label="Dashboard overview">
        <DashboardHeader observer={data.observer} />
        <div className="dash-grid">
          <ResumeTrip trip={data.resumeTrip} />
          <LatestSession session={data.latestSession} />
          <SavedPlans plans={data.savedPlans} totalPlans={data.totalPlans} />
          <LatestTrip trip={data.latestTrip} />
          <FollowingFeed feed={data.feed} />
        </div>
      </main>
    </DashboardLayout>
  );
}
