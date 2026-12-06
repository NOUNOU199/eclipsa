import "../styles/dashboard.css";
import { useEffect } from "react";
import { Link } from "react-router-dom";
import { Users } from "lucide-react";
import { FeedRow } from "../dashboard/FollowingFeed";
import DashboardLayout from "../dashboard/DashboardLayout";
import DashboardPageHeader from "../dashboard/DashboardPageHeader";
import DashboardSkeleton from "../dashboard/DashboardSkeleton";
import DashboardError from "../dashboard/DashboardError";
import DashboardEmptyState from "../dashboard/DashboardEmptyState";
import { useDashboardData } from "../dashboard/useDashboardData";
export default function CommunityPage() {
  const { status, data, reload } = useDashboardData();

  useEffect(() => {
    document.title = "Community — AstroGaze";
  }, []);

  if (status === "error") {
    return <DashboardError onRetry={reload} />;
  }

  if (status === "loading" || !data) {
    return <DashboardSkeleton />;
  }

  const feed = data.feed.slice(0, 10);

  return (
    <DashboardLayout observer={data.observer}>
      <DashboardPageHeader
        eyebrow="Observer network"
        title="Community" actions={<Link className="dash-btn" to="/community/discover">Discover observers</Link>}
        description="Recent observing activity from the people you follow, in one quiet timeline."
      />

      <main className="dash-content">
        <section className="dash-panel" data-anim="reveal" aria-label="Following feed">
          <div className="dash-toolbar">
            <div>
              <p className="dash-eyebrow">Following</p>
              <h2 className="dash-section__title">Recent activity</h2>
            </div>
            <span className="dash-count">
              {feed.length}
              <span className="dash-count__muted"> activities</span>
            </span>
          </div>

          {feed.length ? (
            <div className="dash-feed__list dash-feed__list--page">
              {feed.map((item) => (
                <FeedRow page item={item} key={item.id} />
              ))}
            </div>
          ) : (
            <DashboardEmptyState
              icon={Users}
              title="Your feed is quiet"
              description="Follow other observers to see their latest sessions, trips, and plans in this space."
            />
          )}
        </section>
      </main>
    </DashboardLayout>
  );
}
