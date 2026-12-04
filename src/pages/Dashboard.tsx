import "../styles/dashboard.css";
import { useEffect, useState } from "react";
import { NavLink, useSearchParams } from "react-router-dom";
import { CloudOff, History, LayoutDashboard, RefreshCw, Users } from "lucide-react";
import DashboardSidebar from "../dashboard/DashboardSidebar";
import DashboardHeader from "../dashboard/DashboardHeader";
import DashboardSkeleton from "../dashboard/DashboardSkeleton";
import DashStarfield from "../dashboard/DashStarfield";
import ResumeTrip from "../dashboard/ResumeTrip";
import LatestTrip from "../dashboard/LatestTrip";
import SavedPlans from "../dashboard/SavedPlans";
import LatestSession from "../dashboard/LatestSession";
import FollowingFeed from "../dashboard/FollowingFeed";
import { getDashboard } from "../dashboard/mock";
import type { DashboardData, Observer } from "../dashboard/types";
import { useDashboardEntrance } from "../hooks/useDashboardEntrance";

const FALLBACK_OBSERVER: Observer = {
  displayName: "Observer",
  handle: "@observer",
};

const MOBILE_TABS = [
  { label: "Overview", to: "/dashboard", icon: LayoutDashboard, end: true },
  { label: "Plans", to: "/plans", icon: LayoutDashboard },
  { label: "Trip log", to: "/history", icon: History },
  { label: "Community", to: "/community", icon: Users },
];

function MobileNav() {
  return (
    <nav className="dash-mobile-nav" aria-label="Dashboard sections">
      {MOBILE_TABS.map((tab) => {
        const Icon = tab.icon;
        return (
          <NavLink
            key={tab.to}
            to={tab.to}
            end={tab.end}
            className={({ isActive }) =>
              `dash-mobile-nav__item${isActive ? " is-active" : ""}`
            }
          >
            <Icon size={19} strokeWidth={1.7} aria-hidden="true" />
            <span>{tab.label}</span>
          </NavLink>
        );
      })}
    </nav>
  );
}

export default function Dashboard() {
  const [params] = useSearchParams();
  const empty = params.get("empty") === "1";
  const [data, setData] = useState<DashboardData | null>(null);
  const [status, setStatus] = useState<"loading" | "ready" | "error">(
    "loading"
  );
  const [reloadKey, setReloadKey] = useState(0);
  const scope = useDashboardEntrance(status === "ready");

  useEffect(() => {
    let active = true;

    getDashboard(empty)
      .then((result) => {
        if (!active) return;
        setData(result);
        setStatus("ready");
      })
      .catch(() => {
        if (!active) return;
        setStatus("error");
      });

    return () => {
      active = false;
    };
  }, [empty, reloadKey]);

  useEffect(() => {
    document.title = "Dashboard — AstroGaze";
  }, []);

  if (status === "loading") {
    return <DashboardSkeleton />;
  }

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
            onClick={() => {
              setStatus("loading");
              setReloadKey((key) => key + 1);
            }}
          >
            <RefreshCw size={16} strokeWidth={2} aria-hidden="true" />
            Retry
          </button>
        </div>
      </div>
    );
  }

  const observer = data?.observer ?? FALLBACK_OBSERVER;
  const dashboard = data as DashboardData;

  return (
    <div className="dashboard" ref={scope}>
      <DashStarfield />
      <div className="dash-shell">
        <DashboardSidebar observer={observer} />
        <div className="dash-main">
          <DashboardHeader observer={observer} />
          <main className="dash-content">
            <div className="dash-grid">
              <ResumeTrip trip={dashboard.resumeTrip} />
              <LatestSession session={dashboard.latestSession} />
              <SavedPlans
                plans={dashboard.savedPlans}
                totalPlans={dashboard.totalPlans}
              />
              <LatestTrip trip={dashboard.latestTrip} />
              <FollowingFeed feed={dashboard.feed} />
            </div>
          </main>
        </div>
      </div>
      <MobileNav />
    </div>
  );
}
