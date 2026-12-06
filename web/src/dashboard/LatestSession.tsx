import { useEffect, useRef } from "react";
import {
  Activity,
  CalendarDays,
  CheckCircle2,
  MinusCircle,
  Target,
} from "lucide-react";
import gsap from "gsap";
import DashboardEmptyState from "./DashboardEmptyState";
import CountUp from "./CountUp";
import { useReducedMotion } from "../hooks/useReducedMotion";
import type { SessionSummary } from "./types";

type LatestSessionProps = {
  session: SessionSummary | null;
};

function formatDuration(minutes: number): string {
  const hours = Math.floor(minutes / 60);
  const rest = minutes % 60;
  if (!hours) return `${rest}m`;
  return `${hours}h ${rest}m`;
}

function SessionContent({ session }: { session: SessionSummary }) {
  const reducedMotion = useReducedMotion();
  const ringRef = useRef<SVGCircleElement>(null);
  const barsRef = useRef<HTMLDivElement>(null);

  const skipped = Math.max(
    0,
    session.skippedTargets ?? session.targetsTotal - session.targetsDone
  );
  const ratio = session.targetsTotal
    ? Math.min(1, session.targetsDone / session.targetsTotal)
    : 0;
  const radius = 52;
  const circumference = 2 * Math.PI * radius;
  const offset = circumference * (1 - ratio);
  const maxMinutes = Math.max(
    1,
    ...session.recentMinutes.map((bar) => bar.minutes)
  );

  useEffect(() => {
    if (reducedMotion) {
      gsap.set(ringRef.current, { strokeDashoffset: offset });
      return;
    }

    const ringTween = gsap.fromTo(
      ringRef.current,
      { strokeDashoffset: circumference },
      {
        strokeDashoffset: offset,
        duration: 1.1,
        ease: "power2.out",
        delay: 0.15,
      }
    );

    const bars = barsRef.current?.querySelectorAll(".dash-session__bar");
    const barsTween = bars
      ? gsap.fromTo(
          bars,
          { scaleY: 0, autoAlpha: 0, transformOrigin: "bottom center" },
          {
            scaleY: 1,
            autoAlpha: 1,
            duration: 0.5,
            stagger: 0.035,
            ease: "power2.out",
            delay: 0.2,
          }
        )
      : null;

    return () => {
      ringTween.kill();
      barsTween?.kill();
    };
  }, [reducedMotion, offset, circumference]);

  return (
    <>
      <div className="dash-session__body">
        <div className="dash-session__ring">
          <svg viewBox="0 0 128 128" aria-hidden="true">
            <circle
              cx="64"
              cy="64"
              r={radius}
              fill="none"
              stroke="var(--d-glow-soft)"
              strokeWidth="7"
            />
            <circle
              ref={ringRef}
              className="dash-session__ring-progress"
              cx="64"
              cy="64"
              r={radius}
              fill="none"
              stroke="url(#session-ring)"
              strokeWidth="7"
              strokeLinecap="round"
              strokeDasharray={circumference}
              strokeDashoffset={offset}
              transform="rotate(-90 64 64)"
            />
            <defs>
              <linearGradient id="session-ring" x1="0" y1="0" x2="1" y2="1">
                <stop offset="0%" stopColor="var(--d-blue)" />
                <stop offset="100%" stopColor="var(--d-blue-deep)" />
              </linearGradient>
            </defs>
          </svg>
          <span className="dash-session__ring-center">
            <span className="dash-session__time">
              <CountUp value={session.activeMinutes} format={formatDuration} />
            </span>
            <span className="dash-session__time-label">active time</span>
          </span>
        </div>

        <div className="dash-session__stats">
          <div className="dash-stat dash-stat--success">
            <span className="dash-stat__icon" aria-hidden="true">
              <CheckCircle2 size={15} strokeWidth={1.7} />
            </span>
            <span className="dash-stat__value">
              <CountUp value={session.targetsDone} />
            </span>
            <span className="dash-stat__label">Completed</span>
          </div>
          <div className="dash-stat dash-stat--muted">
            <span className="dash-stat__icon" aria-hidden="true">
              <MinusCircle size={15} strokeWidth={1.7} />
            </span>
            <span className="dash-stat__value">
              <CountUp value={skipped} />
            </span>
            <span className="dash-stat__label">Skipped</span>
          </div>
          <div className="dash-stat dash-stat--accent">
            <span className="dash-stat__icon" aria-hidden="true">
              <Target size={15} strokeWidth={1.7} />
            </span>
            <span className="dash-stat__value">
              <CountUp value={session.targetsTotal} />
            </span>
            <span className="dash-stat__label">Planned</span>
          </div>
        </div>
      </div>

      <div
        className="dash-session__bars"
        ref={barsRef}
        aria-label="Minutes observed per interval"
      >
        {session.recentMinutes.map((bar) => (
          <span
            key={`${bar.label}-${bar.minutes}`}
            className="dash-session__bar"
            style={{ height: `${Math.max(10, (bar.minutes / maxMinutes) * 100)}%` }}
            title={`${bar.minutes} min at ${bar.label}`}
          />
        ))}
      </div>

      <p className="dash-session__note">
        {session.skippedNote ??
          "Session targets recorded from your last completed observing run."}
      </p>
    </>
  );
}

export default function LatestSession({ session }: LatestSessionProps) {
  return (
    <section className="dash-card dash-session" data-anim="reveal">
      <div className="dash-section__head">
        <div>
          <p className="dash-eyebrow">Field record</p>
          <h2 className="dash-section__title">Latest session</h2>
        </div>
        {session ? (
          <span className="dash-chip dash-chip--muted">
            <CalendarDays size={12} strokeWidth={1.6} aria-hidden="true" />
            {session.dateLabel}
          </span>
        ) : null}
      </div>

      {session ? (
        <SessionContent session={session} />
      ) : (
        <DashboardEmptyState
          icon={Activity}
          title="No completed session yet"
          description="Once you finish an observing night, your active time and target results will be recorded here."
          actionLabel="Open trip log"
          actionTo="/history"
          compact
        />
      )}
    </section>
  );
}
