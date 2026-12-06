import "../styles/dashboard.css";
import { useEffect } from "react";
import { useNavigate } from "react-router-dom";
import {
  AtSign,
  CalendarDays,
  LogOut,
  Mail,
  NotebookPen,
  Route,
  Target,
  Users,
} from "lucide-react";
import DashboardLayout from "../dashboard/DashboardLayout";
import DashboardPageHeader from "../dashboard/DashboardPageHeader";
import DashboardSkeleton from "../dashboard/DashboardSkeleton";
import DashboardError from "../dashboard/DashboardError";
import DashboardEmptyState from "../dashboard/DashboardEmptyState";
import { useDashboardData } from "../dashboard/useDashboardData";
import { clearSession, getSession } from "../auth/session";
import { useEquipmentProfiles } from "../services/equipmentProfileService";

function initials(name: string) {
  return name
    .split(" ")
    .map((part) => part[0])
    .slice(0, 2)
    .join("");
}

const dateFormatter = new Intl.DateTimeFormat("en-GB", {
  day: "numeric",
  month: "long",
  year: "numeric",
});

export default function ProfilePage() {
  const { status, data, reload } = useDashboardData();
  const navigate = useNavigate();
  const session = getSession();

  useEffect(() => {
    document.title = "Profile — AstroGaze";
  }, []);

  const {profiles,error:gearError} = useEquipmentProfiles();

  if (status === "error") {
    return <DashboardError onRetry={reload} />;
  }

  if (status === "loading" || !data) {
    return <DashboardSkeleton />;
  }

  const displayName = data.observer.displayName || session?.name || "Observer";
  const handle =
    data.observer.handle ||
    (session ? `@${session.email.split("@")[0]}` : "");
  const joined = session?.joinedAt
    ? dateFormatter.format(new Date(session.joinedAt))
    : "Local session";

  const trips = data.tripHistory ?? [];
  const targetsObserved = trips.reduce((sum, trip) => sum + trip.targetsDone, 0);

  const handleLogout = () => {
    clearSession();
    navigate("/");
  };

  return (
    <DashboardLayout observer={data.observer}>
      {gearError && <p role="alert">{gearError}</p>}
      <DashboardPageHeader
        eyebrow="Observer profile"
        title={displayName}
        description="Your identity across AstroGaze, your observing record, and the equipment you bring to the field."
        actions={
          <button
            type="button"
            className="dash-btn dash-btn--ghost"
            onClick={handleLogout}
          >
            <LogOut size={15} strokeWidth={1.7} aria-hidden="true" />
            Log out
          </button>
        }
      />

      <main className="dash-content"><a className="dash-btn" href="/profile/edit">Edit observer profile</a>
        <div className="dash-profile-grid">
          <section className="dash-card dash-profile-hero" data-anim="reveal">
            <span className="dash-profile-hero__avatar" aria-hidden="true">
              {initials(displayName)}
            </span>
            <div className="dash-profile-hero__body">
              <p className="dash-eyebrow">Observer profile</p>
              <h2 className="dash-profile-hero__name">{displayName}</h2>
              <p className="dash-profile-hero__handle">{handle}</p>
              <div className="dash-profile-hero__meta">
                <span>
                  <Mail size={13} strokeWidth={1.6} aria-hidden="true" />
                  {session?.email ?? "Not available"}
                </span>
                <span>
                  <CalendarDays size={13} strokeWidth={1.6} aria-hidden="true" />
                  Joined {joined}
                </span>
              </div>
            </div>
          </section>

          <section className="dash-summary dash-summary--profile" data-anim="reveal">
            <div className="dash-summary__item">
              <NotebookPen size={16} strokeWidth={1.6} aria-hidden="true" />
              <span className="dash-summary__value">{data.savedPlans.length}</span>
              <span className="dash-summary__label">Saved plans</span>
            </div>
            <div className="dash-summary__item">
              <Route size={16} strokeWidth={1.6} aria-hidden="true" />
              <span className="dash-summary__value">{trips.length}</span>
              <span className="dash-summary__label">Trips logged</span>
            </div>
            <div className="dash-summary__item">
              <Target size={16} strokeWidth={1.6} aria-hidden="true" />
              <span className="dash-summary__value">{targetsObserved}</span>
              <span className="dash-summary__label">Targets observed</span>
            </div>
            <div className="dash-summary__item">
              <Users size={16} strokeWidth={1.6} aria-hidden="true" />
              <span className="dash-summary__value">{data.followingCount ?? 0}</span>
              <span className="dash-summary__label">Following</span>
            </div>
          </section>

          <section className="dash-panel" data-anim="reveal" aria-label="Account details">
            <div className="dash-toolbar">
              <div>
                <p className="dash-eyebrow">Account</p>
                <h2 className="dash-section__title">Session details</h2>
              </div>
            </div>
            <dl className="dash-detail-list">
              <div className="dash-detail-row">
                <dt>
                  <AtSign size={14} strokeWidth={1.6} aria-hidden="true" />
                  Handle
                </dt>
                <dd>{handle}</dd>
              </div>
              <div className="dash-detail-row">
                <dt>
                  <Mail size={14} strokeWidth={1.6} aria-hidden="true" />
                  Email
                </dt>
                <dd>{session?.email ?? "Not available"}</dd>
              </div>
              <div className="dash-detail-row">
                <dt>
                  <CalendarDays size={14} strokeWidth={1.6} aria-hidden="true" />
                  Member since
                </dt>
                <dd>{joined}</dd>
              </div>
            </dl>
            <button
              type="button"
              className="dash-btn dash-btn--ghost dash-detail-logout"
              onClick={handleLogout}
            >
              <LogOut size={15} strokeWidth={1.7} aria-hidden="true" />
              Log out of this device
            </button>
          </section>

          <section className="dash-panel" data-anim="reveal" aria-label="Equipment profiles">
            <div className="dash-toolbar">
              <div>
                <p className="dash-eyebrow">Field kit</p>
                <h2 className="dash-section__title">Equipment profiles</h2>
              </div>
              <span className="dash-count">
                {profiles.length}
                <span className="dash-count__muted"> saved</span>
              </span>
            </div>

            {profiles.length ? (
              <ul className="dash-detail-list">
                {profiles.slice(0, 4).map((profile) => (
                  <li className="dash-detail-row" key={profile.id}>
                    <span className="dash-detail-row__name">
                      {profile.name}
                    </span>
                    <span className="dash-detail-row__meta">
                      {profile.equipment.type?.replace(/_/g, " ") ?? "mixed kit"}
                      {" · "}
                      Saved equipment
                    </span>
                  </li>
                ))}
              </ul>
            ) : (
              <DashboardEmptyState
                icon={Target}
                title="No equipment profiles yet"
                description="Save a telescope, binocular, or camera setup in the plan builder to reuse it on future nights."
                actionLabel="Open plan builder"
                actionTo="/plan/new"
                compact
              />
            )}
          </section>
        </div>
      </main>
    </DashboardLayout>
  );
}
