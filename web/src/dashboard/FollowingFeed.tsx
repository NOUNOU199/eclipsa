import { Link } from "react-router-dom";
import {
  ArrowUpRight,
  CalendarCheck,
  Compass,
  Sparkles,
  Telescope,
  Users,
} from "lucide-react";
import DashboardEmptyState from "./DashboardEmptyState";
import type { FeedItem, FeedItemKind } from "./types";

type FollowingFeedProps = {
  feed: FeedItem[];
};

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

export function FeedRow({ item, page = false }: { item: FeedItem; page?: boolean }) {
  const kind = KIND_META[item.kind ?? "observation"];
  const KindIcon = kind.Icon;
  const name = item.displayName ?? item.handle;

  return (
    <Link className={`dash-feed__item${page ? " dash-feed__item--page" : ""}`} to={`/community/activity/${encodeURIComponent(item.id)}`} data-anim="feed-row">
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

      {item.thumbUrl ? <span className="dash-feed__thumb" aria-hidden="true">
        <img src={item.thumbUrl} alt="" loading="lazy" />
      </span> : <ArrowUpRight size={16} aria-hidden="true" />}
    </Link>
  );
}

export default function FollowingFeed({ feed }: FollowingFeedProps) {
  const visible = feed.slice(0, 10);

  return (
    <section className="dash-card dash-feed" data-anim="reveal">
      <div className="dash-section__head">
        <div>
          <p className="dash-eyebrow">From observers you follow</p>
          <h2 className="dash-section__title">Following</h2>
        </div>
        <Link className="dash-link" to="/community">
          <Users size={14} strokeWidth={1.6} aria-hidden="true" />
          Community
          <ArrowUpRight size={14} strokeWidth={2} aria-hidden="true" />
        </Link>
      </div>

      {visible.length ? (
        <div className="dash-feed__list">
          {visible.map((item) => (
            <FeedRow item={item} key={item.id} />
          ))}
        </div>
      ) : (
        <DashboardEmptyState
          icon={Users}
          title="Your feed is quiet"
          description="Follow other observers to see their latest sessions, trips, and plans in this space."
          actionLabel="Find observers"
          actionTo="/community/discover"
          compact
        />
      )}
    </section>
  );
}
