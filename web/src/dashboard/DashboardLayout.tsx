import type { ReactNode } from "react";
import { NavLink } from "react-router-dom";
import {
  History,
  LayoutDashboard,
  NotebookPen,
  UserRound,
  Users,
} from "lucide-react";
import DashboardSidebar from "./DashboardSidebar";
import DashStarfield from "./DashStarfield";
import { useDashboardEntrance } from "../hooks/useDashboardEntrance";
import { NightVisionToggle, useNightVision } from "../observation/NightVision";
import type { Observer } from "./types";

type DashboardLayoutProps = {
  observer: Observer;
  children: ReactNode;
  animate?: boolean;
};

const MOBILE_TABS = [
  { label: "Overview", to: "/dashboard", icon: LayoutDashboard, end: true },
  { label: "Plans", to: "/plans", icon: NotebookPen },
  { label: "Trip log", to: "/history", icon: History },
  { label: "Community", to: "/community", icon: Users },
  { label: "Profile", to: "/profile", icon: UserRound },
];

export function MobileNav() {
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
      <NightVisionToggle className="dash-mobile-nav__item dash-night-mobile" />
    </nav>
  );
}

export default function DashboardLayout({
  observer,
  children,
  animate = true,
}: DashboardLayoutProps) {
  const scope = useDashboardEntrance(animate);
  const { enabled } = useNightVision();

  return (
    <div className={`dashboard${enabled ? " is-night" : ""}`} ref={scope}>
      <DashStarfield />
      <div className="dash-shell">
        <DashboardSidebar observer={observer} />
        <div className="dash-main">{children}</div>
      </div>
      <MobileNav />
    </div>
  );
}
