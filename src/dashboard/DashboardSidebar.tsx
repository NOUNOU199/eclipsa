import { useLayoutEffect, useRef } from "react";
import { NavLink, useLocation, useNavigate } from "react-router-dom";
import gsap from "gsap";
import {
  History,
  LayoutDashboard,
  LogOut,
  NotebookPen,
  Plus,
  Telescope,
  UserRound,
  Users,
} from "lucide-react";
import StarGlyph from "../components/StarGlyph";
import { clearSession } from "../auth/session";
import { useReducedMotion } from "../hooks/useReducedMotion";
import type { Observer } from "./types";

type DashboardSidebarProps = {
  observer: Observer;
};

let lastIndicatorY: number | null = null;

const NAV_ITEMS = [
  { label: "Overview", to: "/dashboard", icon: LayoutDashboard, end: true },
  { label: "Saved plans", to: "/plans", icon: NotebookPen },
  { label: "Trip log", to: "/history", icon: History },
  { label: "Community", to: "/community", icon: Users },
  { label: "Profile", to: "/profile", icon: UserRound },
];

function initials(name: string) {
  return name
    .split(" ")
    .map((part) => part[0])
    .slice(0, 2)
    .join("");
}

export default function DashboardSidebar({ observer }: DashboardSidebarProps) {
  const navigate = useNavigate();
  const location = useLocation();
  const reducedMotion = useReducedMotion();
  const navRef = useRef<HTMLElement>(null);
  const indicatorRef = useRef<HTMLSpanElement>(null);

  useLayoutEffect(() => {
    const nav = navRef.current;
    const indicator = indicatorRef.current;
    if (!nav || !indicator) return;

    const measure = () => {
      const active = nav.querySelector<HTMLElement>(
        ".dash-sidebar__link.is-active"
      );
      if (!active) {
        gsap.set(indicator, { autoAlpha: 0 });
        return;
      }
      const top = active.offsetTop;
      const height = active.offsetHeight;
      const from = lastIndicatorY;

      if (reducedMotion || from === null) {
        gsap.set(indicator, { y: top, height, autoAlpha: 1 });
      } else {
        gsap.fromTo(
          indicator,
          { y: from, height, autoAlpha: 1 },
          { y: top, duration: 0.35, ease: "power2.out" }
        );
      }
      lastIndicatorY = top;
    };

    measure();
    window.addEventListener("resize", measure);
    return () => window.removeEventListener("resize", measure);
  }, [location.pathname, reducedMotion]);

  const handleLogout = () => {
    clearSession();
    navigate("/");
  };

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

      <nav className="dash-sidebar__nav" aria-label="Primary" ref={navRef}>
        <span
          className="dash-sidebar__indicator"
          ref={indicatorRef}
          aria-hidden="true"
        />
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

      <div className="dash-profile-row">
        <NavLink
          className="dash-profile"
          to="/profile"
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
        <button
          type="button"
          className="dash-logout"
          onClick={handleLogout}
          aria-label="Log out"
          title="Log out"
        >
          <LogOut size={16} strokeWidth={1.7} aria-hidden="true" />
        </button>
      </div>
    </aside>
  );
}
