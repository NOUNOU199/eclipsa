import { NavLink } from "react-router-dom";
import {
  History,
  LayoutDashboard,
  NotebookPen,
  Plus,
  Telescope,
  Users,
} from "lucide-react";
import StarGlyph from "../components/StarGlyph";
import type { Observer } from "./types";

type DashboardSidebarProps = {
  observer: Observer;
};

const NAV_ITEMS = [
  { label: "Overview", to: "/dashboard", icon: LayoutDashboard, end: true },
  { label: "Saved plans", to: "/plans", icon: NotebookPen },
  { label: "Trip log", to: "/history", icon: History },
  { label: "Community", to: "/community", icon: Users },
];

function initials(name: string) {
  return name
    .split(" ")
    .map((part) => part[0])
    .slice(0, 2)
    .join("");
}

export default function DashboardSidebar({ observer }: DashboardSidebarProps) {
  return (
    <aside className="dash-sidebar" data-anim="sidebar">
      <div className="dash-brand">
        <span className="dash-brand__mark" aria-hidden="true">
          <StarGlyph size={14} />
        </span>
        <span className="dash-brand__copy">
          <span className="dash-brand__name">AstroGaze</span>
          <span className="dash-brand__tag">Observatory</span>
        </span>
      </div>

      <NavLink className="dash-sidebar__cta" to="/plan/new">
        <Plus size={16} strokeWidth={2} aria-hidden="true" />
        <span>New observing plan</span>
      </NavLink>

      <nav className="dash-sidebar__nav" aria-label="Primary">
        <p className="dash-sidebar__label">Workspace</p>
        {NAV_ITEMS.map((item) => {
          const Icon = item.icon;
          return (
            <NavLink
              key={item.to}
              to={item.to}
              end={item.end}
              className={({ isActive }) =>
                `dash-sidebar__link${isActive ? " is-active" : ""}`
              }
            >
              <Icon size={17} strokeWidth={1.6} aria-hidden="true" />
              <span>{item.label}</span>
            </NavLink>
          );
        })}
      </nav>

      <div className="dash-sidebar__aside">
        <span className="dash-sidebar__label">Tonight</span>
        <div className="dash-sidebar__sky">
          <Telescope size={16} strokeWidth={1.5} aria-hidden="true" />
          <span>Dark from 18:41 · Moon 62%</span>
        </div>
      </div>

      <NavLink
        className="dash-profile"
        to="/dashboard"
        aria-label={`${observer.displayName} profile`}
      >
        <span className="dash-profile__avatar" aria-hidden="true">
          {initials(observer.displayName)}
        </span>
        <span className="dash-profile__meta">
          <span className="dash-profile__name">{observer.displayName}</span>
          <span className="dash-profile__handle">{observer.handle}</span>
        </span>
      </NavLink>
    </aside>
  );
}
