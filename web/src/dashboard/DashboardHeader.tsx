import { Link } from "react-router-dom";
import { ArrowUpRight, CalendarDays, Plus } from "lucide-react";
import type { Observer } from "./types";

type DashboardHeaderProps = {
  observer: Observer;
};

function greeting(name: string | undefined) {
  const hour = new Date().getHours();
  const part =
    hour < 5
      ? "Late night"
      : hour < 12
        ? "Good morning"
        : hour < 18
          ? "Good afternoon"
          : "Good evening";
  return name ? `${part}, ${name}` : part;
}

function initials(name: string) {
  return name
    .split(" ")
    .map((part) => part[0])
    .slice(0, 2)
    .join("");
}

export default function DashboardHeader({ observer }: DashboardHeaderProps) {
  const today = new Intl.DateTimeFormat("en-GB", {
    weekday: "long",
    day: "numeric",
    month: "long",
  }).format(new Date());

  return (
    <header className="dash-header" data-anim="header">
      <div className="dash-header__intro">
        <p className="dash-header__eyebrow">
          <CalendarDays size={14} strokeWidth={1.6} aria-hidden="true" />
          <span>{today}</span>
          <span className="dash-header__dot" aria-hidden="true" />
          <span>{greeting(observer.firstName)}</span>
        </p>
        <h1 className="dash-header__title">Your universe, in progress.</h1>
        <p className="dash-header__subtitle">
          Everything you need for your next night under the stars.
        </p>
      </div>

      <div className="dash-header__actions"><Link className="dash-btn" to="/darkness">Sky conditions</Link><Link className="dash-btn" to="/notifications">Inbox</Link>
        <Link className="dash-btn dash-btn--primary" to="/plan/new">
          <Plus size={16} strokeWidth={2} aria-hidden="true" />
          <span>New plan</span>
        </Link>
        <Link
          className="dash-header__avatar"
          to="/profile"
          aria-label={`${observer.displayName} profile`}
        >
          <span aria-hidden="true">{initials(observer.displayName)}</span>
          <span className="dash-header__avatar-link" aria-hidden="true">
            <ArrowUpRight size={12} strokeWidth={2} />
          </span>
        </Link>
      </div>
    </header>
  );
}
