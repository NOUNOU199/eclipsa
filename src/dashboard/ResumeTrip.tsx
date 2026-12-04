import { Link } from "react-router-dom";
import { ArrowUpRight, MapPin, Moon, Sparkles } from "lucide-react";
import DashboardEmptyState from "./DashboardEmptyState";
import type { Trip, TripState } from "./types";

type ResumeTripProps = {
  trip: Trip | null;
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

function CelestialArt() {
  return (
    <svg
      className="dash-resume__art"
      viewBox="0 0 360 320"
      fill="none"
      aria-hidden="true"
    >
      <defs>
        <radialGradient id="resume-orb" cx="50%" cy="45%" r="55%">
          <stop offset="0%" stopColor="#BFD4FF" stopOpacity="0.9" />
          <stop offset="55%" stopColor="#5B8DEF" stopOpacity="0.45" />
          <stop offset="100%" stopColor="#1E3A8A" stopOpacity="0" />
        </radialGradient>
      </defs>
      <circle cx="228" cy="150" r="120" fill="url(#resume-orb)" opacity="0.5" />
      <circle cx="228" cy="150" r="58" stroke="#C7D8FF" strokeOpacity="0.5" />
      <circle
        cx="228"
        cy="150"
        r="92"
        stroke="#C7D8FF"
        strokeOpacity="0.26"
      />
      <circle
        cx="228"
        cy="150"
        r="128"
        stroke="#C7D8FF"
        strokeOpacity="0.14"
      />
      <ellipse
        cx="228"
        cy="150"
        rx="150"
        ry="44"
        stroke="#C7D8FF"
        strokeOpacity="0.22"
        transform="rotate(-24 228 150)"
      />
      <circle cx="228" cy="150" r="36" fill="#0B1524" />
      <circle cx="228" cy="150" r="36" stroke="#BCD0FF" strokeOpacity="0.7" />
      <circle cx="214" cy="138" r="10" fill="#1E3A8A" opacity="0.7" />
      <circle cx="238" cy="162" r="6" fill="#1E3A8A" opacity="0.6" />
      <circle cx="120" cy="86" r="2.5" fill="#DCE7FF" />
      <circle cx="86" cy="150" r="1.8" fill="#DCE7FF" opacity="0.8" />
      <circle cx="300" cy="80" r="1.6" fill="#DCE7FF" opacity="0.7" />
      <circle cx="316" cy="228" r="2" fill="#DCE7FF" opacity="0.6" />
    </svg>
  );
}

export default function ResumeTrip({ trip }: ResumeTripProps) {
  if (!trip) {
    return (
      <section className="dash-card dash-resume" data-anim="reveal">
        <div className="dash-section__head">
          <div>
            <p className="dash-eyebrow">Continue your journey</p>
            <h2 className="dash-section__title">Resume trip</h2>
          </div>
        </div>
        <DashboardEmptyState
          icon={Sparkles}
          title="No trip in progress"
          description="There is no open observing trip right now. Start a plan when you are ready for the next clear night."
          actionLabel="Plan a night"
          actionTo="/plan/new"
        />
      </section>
    );
  }

  const reached = reachedCount(trip.state);
  const isPaused = trip.state === "paused";

  return (
    <section
      className="dash-card dash-resume"
      data-anim="reveal"
      aria-label={`Resume trip: ${trip.planName}`}
    >
      <div className="dash-resume__glow" aria-hidden="true" />
      <CelestialArt />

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
