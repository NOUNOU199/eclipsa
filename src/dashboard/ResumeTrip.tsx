import { useRef } from "react";
import { Link } from "react-router-dom";
import { ArrowUpRight, MapPin, Moon, Sparkles } from "lucide-react";
import DashboardEmptyState from "./DashboardEmptyState";
import { useMoonAmbientMotion } from "../hooks/useMoonAmbientMotion";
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

function LunarArt() {
  return (
    <div className="dash-resume__visual" aria-hidden="true">
      <svg
        className="dash-resume__orbits"
        viewBox="0 0 360 320"
        fill="none"
      >
        <circle cx="216" cy="158" r="112" stroke="#9FB4FF" strokeOpacity="0.24" />
        <circle cx="216" cy="158" r="146" stroke="#9FB4FF" strokeOpacity="0.12" />
        <ellipse
          cx="216"
          cy="158"
          rx="172"
          ry="50"
          stroke="#9FB4FF"
          strokeOpacity="0.22"
          transform="rotate(-24 216 158)"
        />
        <circle cx="104" cy="74" r="2" fill="#FFFFFF" opacity="0.7" />
        <circle cx="84" cy="196" r="1.6" fill="#FFFFFF" opacity="0.55" />
        <circle cx="312" cy="86" r="1.5" fill="#FFFFFF" opacity="0.6" />
        <circle cx="326" cy="232" r="1.8" fill="#FFFFFF" opacity="0.5" />
      </svg>
      <div className="dash-resume__moon">
        <img src="/textures/moon_color_2k.webp" alt="" loading="lazy" />
      </div>
    </div>
  );
}

export default function ResumeTrip({ trip }: ResumeTripProps) {
  const cardRef = useRef<HTMLElement>(null);
  useMoonAmbientMotion(cardRef);

  if (!trip) {
    return (
      <section className="dash-card dash-resume" data-anim="resume" ref={cardRef}>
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
