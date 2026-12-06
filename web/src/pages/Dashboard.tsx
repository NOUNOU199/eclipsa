import "../styles/dashboard.css";
import { useEffect } from "react";
import { useSearchParams } from "react-router-dom";
import DashboardHeader from "../dashboard/DashboardHeader";
import DashboardLayout from "../dashboard/DashboardLayout";
import DashboardSkeleton from "../dashboard/DashboardSkeleton";
import DashboardError from "../dashboard/DashboardError";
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
    return <DashboardError onRetry={reload} />;
  }

  if (status === "loading" || !data) {
    return <DashboardSkeleton />;
  }

  const newestDraft = data.savedPlans
    .filter(plan => plan.status === "draft")
    .sort((a, b) => (b.updatedAt ?? "").localeCompare(a.updatedAt ?? ""))[0];

  return (
    <DashboardLayout observer={data.observer}>
      <main className="dash-content" aria-label="Dashboard overview">
        <DashboardHeader observer={data.observer} />
        <div className="dash-grid">
          <ResumeTrip trip={data.resumeTrip} draft={newestDraft} />
          <LatestSession session={data.latestSession} />
          <SavedPlans plans={data.savedPlans} totalPlans={data.totalPlans} />
          <LatestTrip trip={data.latestTrip} />
          <FollowingFeed feed={data.feed} />
        </div>
      </main>
    </DashboardLayout>
  );
}
