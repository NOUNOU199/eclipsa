import { useRef } from "react";
import { Link } from "react-router-dom";
import { ArrowUpRight, MapPin, Moon, Sparkles } from "lucide-react";
import DashboardEmptyState from "./DashboardEmptyState";
import { useMoonAmbientMotion } from "../hooks/useMoonAmbientMotion";
import type { PlanSummary, Trip, TripState } from "./types";

type ResumeTripProps = {
  trip: Trip | null;
  draft?: PlanSummary;
};

const STATE_LABELS: Record<TripState, string> = {
  siteConfirmed: "Site confirmed",
  travelling: "Travelling",
  setUp: "Setting up",
  observing: "Observing",
  paused: "Observing · paused",
};

const STEPS: { key: TripState; label: string }[] = [
  { key: "siteConfirmed", label: "Site confirmed" },
  { key: "travelling", label: "Travelling" },
  { key: "setUp", label: "Set up" },
  { key: "observing", label: "Observing" },
];

function reachedCount(state: TripState): number {
  if (state === "travelling") return 2;
  if (state === "setUp") return 3;
  if (state === "observing" || state === "paused") return 4;
  return 1;
}

function LunarArt() {
  return (
    <div className="dash-resume__visual" aria-hidden="true">
      <svg className="dash-resume__orbits" viewBox="0 0 260 260" fill="none">
        <ellipse
          cx="130"
          cy="130"
          rx="118"
          ry="42"
          stroke="var(--d-blue)"
          strokeOpacity="0.16"
          transform="rotate(-24 130 130)"
        />
      </svg>
      <div className="dash-resume__moon">
        <img src="/textures/moon_color_2k.webp" alt="" loading="lazy" />
      </div>
    </div>
  );
}

export default function ResumeTrip({ trip, draft }: ResumeTripProps) {
  const cardRef = useRef<HTMLElement>(null);
  useMoonAmbientMotion(cardRef);

  if (!trip) {
    return (
      <section
        className="dash-card dash-resume dash-resume--empty"
        data-anim="resume"
        ref={cardRef}
      >
        <div className="dash-section__head">
          <div>
            <p className="dash-eyebrow">Continue your journey</p>
            <h2 className="dash-section__title">{draft ? "Continue planning" : "Plan an observing night"}</h2>
          </div>
        </div>
        <DashboardEmptyState
          icon={Sparkles}
          title={draft?.name ?? "Your first observing plan"}
          description={draft?.updatedAt
            ? `Last edited ${new Date(draft.updatedAt).toLocaleDateString(undefined, { month: "short", day: "numeric" })}`
            : "Choose targets and a night to start planning."}
          actionLabel={draft ? "Continue draft" : "New plan"}
          actionTo={draft ? `/plan/${draft.id}/edit` : "/plan/new"}
        />
      </section>
    );
  }

  const reached = reachedCount(trip.state);
  const isPaused = trip.state === "paused";

  return (
    <section
      className="dash-card dash-resume"
      data-anim="resume"
      ref={cardRef}
      aria-label={`Resume trip: ${trip.planName}`}
    >
      <div className="dash-resume__glow" aria-hidden="true" />
      <LunarArt />

      <div className="dash-resume__body">
        <p className="dash-eyebrow">
          <Moon size={13} strokeWidth={1.6} aria-hidden="true" />
          Continue your journey
        </p>

        <h2 className="dash-resume__title">{trip.planName}</h2>

        <p className="dash-resume__meta">
          {trip.siteName ? (
            <span>
              <MapPin size={14} strokeWidth={1.6} aria-hidden="true" />
              {trip.siteName}
            </span>
          ) : null}
          <span className="dash-resume__meta-time">{trip.startsAtLabel}</span>
        </p>

        <div className="dash-resume__tags">
          <span className={`dash-pill${isPaused ? " dash-pill--warning" : " dash-pill--live"}`}>
            <span className="dash-pill__dot" aria-hidden="true" />
            {STATE_LABELS[trip.state]}
          </span>
          <span className="dash-resume__plan">Plan · {trip.planName}</span>
        </div>

        <ol className="dash-steps" aria-label="Trip progress">
          {STEPS.map((step, index) => {
            const done = index < reached;
            const current = index === reached - 1;
            return (
              <li
                key={step.key}
                className={`dash-steps__item${done ? " is-done" : ""}${
                  current ? " is-current" : ""
                }`}
              >
                <span className="dash-steps__marker" aria-hidden="true" />
                <span className="dash-steps__label">{step.label}</span>
              </li>
            );
          })}
        </ol>

        <div className="dash-resume__actions">
          <Link className="dash-btn dash-btn--light" to={`/trip/${trip.id}`}>
            <span>Resume trip</span>
            <ArrowUpRight size={16} strokeWidth={2} aria-hidden="true" />
          </Link>
          <span className="dash-resume__hint">
            {reached} of {STEPS.length} stages reached
          </span>
        </div>
      </div>
    </section>
  );
}
