import "../styles/dashboard.css";
import { useEffect } from "react";
import { Link } from "react-router-dom";
import {
  CalendarCheck,
  Compass,
  Sparkles,
  Telescope,
  Users,
} from "lucide-react";
import DashboardLayout from "../dashboard/DashboardLayout";
import DashboardPageHeader from "../dashboard/DashboardPageHeader";
import DashboardSkeleton from "../dashboard/DashboardSkeleton";
import DashboardError from "../dashboard/DashboardError";
import DashboardEmptyState from "../dashboard/DashboardEmptyState";
import { useDashboardData } from "../dashboard/useDashboardData";
import type { FeedItem, FeedItemKind } from "../dashboard/types";

const KIND_META: Record<
  FeedItemKind,
  { label: string; Icon: typeof Telescope }
> = {
  observation: { label: "Observation", Icon: Telescope },
  trip: { label: "Trip", Icon: Compass },
  plan: { label: "Plan", Icon: CalendarCheck },
  milestone: { label: "Milestone", Icon: Sparkles },
};

function initials(name: string) {
  return name
    .split(" ")
    .map((part) => part[0])
    .slice(0, 2)
    .join("");
}

function FeedRow({ item }: { item: FeedItem }) {
  const kind = KIND_META[item.kind ?? "observation"];
  const KindIcon = kind.Icon;
  const name = item.displayName ?? item.handle;

  return (
    <Link className="dash-feed__item dash-feed__item--page" to="/community" data-anim="feed-row">
      <span className="dash-feed__avatar" aria-hidden="true">
        {initials(name)}
      </span>
      <span className="dash-feed__content">
        <span className="dash-feed__top">
          <span className="dash-feed__name">{name}</span>
          <span className="dash-feed__handle">{item.handle}</span>
          {item.timeLabel ? (
            <span className="dash-feed__time">{item.timeLabel}</span>
          ) : null}
        </span>
        <span className="dash-feed__caption">{item.caption}</span>
        <span className="dash-feed__kind">
          <KindIcon size={12} strokeWidth={1.7} aria-hidden="true" />
          {kind.label}
        </span>
      </span>
      <span className="dash-feed__thumb" aria-hidden="true">
        <img src={item.thumbUrl} alt="" loading="lazy" />
      </span>
    </Link>
  );
}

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
        title="Community" actions={<a className="dash-btn" href="/community/discover">Discover observers</a>}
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
                <FeedRow item={item} key={item.id} />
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
