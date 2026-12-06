import { useEffect, useMemo, useRef, useState, type CSSProperties } from "react";
import { ArrowDownToLine, Check, Clock3, Telescope } from "lucide-react";

import Disclosure from "../components/Disclosure";
import type { ObservationRequest } from "./types";
import { formatMinutes } from "./time";
import { gearAdvice, MINUTE, type AgendaBlock } from "./observingAgenda";
import { SessionWeather } from "./SessionWeather";
import "../styles/observing-session.css";

type Session = NonNullable<NonNullable<ObservationRequest["comparison"]>["session"]>;

function clockFormat(timeZone?: string, seconds = false) {
  const options: Intl.DateTimeFormatOptions = {
    hour: "2-digit",
    minute: "2-digit",
    second: seconds ? "2-digit" : undefined,
  };
  try {
    return new Intl.DateTimeFormat(undefined, { ...options, timeZone });
  } catch {
    return new Intl.DateTimeFormat(undefined, options);
  }
}

export default function ObservingSession({
  request,
  session,
  saving,
  onToggle, blocks, equipmentActions, activeSince, recordedSeconds, liveTarget,
}: {
  activeSince: string | null;
  recordedSeconds: number;
  liveTarget?: { current: string | null; next: string | null; pointing: { altitudeDeg: number; azimuthDeg: number } | null };
  blocks: AgendaBlock[];
  equipmentActions: string[];
  request: ObservationRequest;
  session: Session;
  saving: boolean;
  onToggle: (id: string) => void;
}) {
  const [now, setNow] = useState(Date.now);
  const nowRef = useRef<HTMLDivElement>(null);
  const arrived = Date.parse(session.arrivedAt);
  const gear = request.gearSnapshot ?? request.equipment;
  const timeZone = request.start?.timeZone;
  const clock = useMemo(() => clockFormat(timeZone), [timeZone]);
  const liveClock = useMemo(() => clockFormat(timeZone, true), [timeZone]);
  const scheduled = new Set(blocks.map(block => block.target?.id));
  const unscheduled = request.targets.filter(target => !scheduled.has(target.id));

  useEffect(() => {
    const tick = () => setNow(Date.now());
    const timer = window.setInterval(tick, 1000);
    document.addEventListener("visibilitychange", tick);
    return () => {
      window.clearInterval(timer);
      document.removeEventListener("visibilitychange", tick);
    };
  }, []);

  const active = blocks.find((block) => now >= block.start && now < block.end);
  const observed = new Set(session.observedTargetIds);
  const currentTarget = liveTarget
    ? blocks.find((block) => block.target?.id === liveTarget.current && block.end > now)
    : active?.target ? active : undefined;
  const upcoming = liveTarget
    ? blocks.find((block) => block.target?.id === liveTarget.next && block.end > now)
    : blocks.find((block) => block.target && block.start > now && !observed.has(block.id));
  const recommended = currentTarget ?? upcoming;
  const advice = gearAdvice(gear, recommended?.target);
  const count = request.targets.filter((target) => observed.has(target.id)).length;
  const rows = blocks.flatMap((block, index): AgendaBlock[] => {
    const previous = blocks[index - 1];
    return previous && previous.end < block.start ? [
      { id: `gap-${block.id}`, label: "Open time", start: previous.end, end: block.start },
      block,
    ] : [block];
  });
  if (rows[0]?.start > arrived) {
    rows.unshift({ id: "opening-gap", label: "Open time", start: arrived, end: rows[0].start });
  }

  return (
    <>
      {currentTarget && (
        <section className="obs-session__panel obs-session__current" aria-label="Current target">
          <div>
            <p className="obs-session__muted">Current target · {Math.max(0, Math.ceil((currentTarget.end - now) / MINUTE))} min left</p>
            <h2>{currentTarget.label}</h2>
            <p>{advice.title}{liveTarget?.pointing ? ` · Altitude ${liveTarget.pointing.altitudeDeg.toFixed(1)}° · Azimuth ${liveTarget.pointing.azimuthDeg.toFixed(1)}°` : ""}</p>
          </div>
          <button type="button" className="obs-btn obs-btn--light" disabled={saving || observed.has(currentTarget.id)} onClick={() => onToggle(currentTarget.id)}>
            {observed.has(currentTarget.id) ? "Observed" : "Mark observed"}
          </button>
        </section>
      )}
      <section className="obs-session__stats" aria-label="Live session statistics">
        <div>
          <span className="obs-session__stat-label"><Clock3 size={14} /> {timeZone ?? "Device time"}</span>
          <time className="obs-session__stat-value" dateTime={new Date(now).toISOString()}>{liveClock.format(now)}</time>
        </div>
        <div>
          <span className="obs-session__stat-label">Active observing time</span>
          <strong>{formatMinutes(Math.floor((recordedSeconds * 1000 + (activeSince ? Math.max(0, now - Date.parse(activeSince)) : 0)) / MINUTE))}</strong>
        </div>
        <div>
          <span className="obs-session__stat-label">Targets observed</span>
          <strong>{count} / {request.targets.length}</strong>
        </div>
        <div>
          <span className="obs-session__stat-label">Current slot</span>
          <strong>{active ? `${Math.ceil((active.end - now) / MINUTE)} min left` : "—"}</strong>
        </div>
      </section>

      <div className="obs-session__workspace">
        <section className="obs-session__panel obs-session__agenda" aria-labelledby="session-agenda">
          <header className="obs-session__panel-head">
            <div>
              <h2 id="session-agenda">Observing agenda</h2>
              <p className="obs-session__muted">Accepted observing schedule.</p>
            </div>
            {rows.length > 0 ? (
              <button
                type="button"
                className="obs-btn obs-btn--ghost obs-btn--sm"
                onClick={() => nowRef.current?.scrollIntoView({ block: "center" })}
              >
                <ArrowDownToLine size={14} /> Jump to now
              </button>
            ) : null}
          </header>

          {rows.length > 0 ? (
            <ol className="obs-session__timeline">
              {rows.map((block) => {
                const done = observed.has(block.id);
                const current = now >= block.start && now < block.end;
                const open = block.id === "opening-gap" || block.id.startsWith("gap-");
                const status = done ? "Observed" : current ? "Now" : now >= block.end ? "Time passed" : "Upcoming";
                const height = Math.max(82, Math.min(178, (block.end - block.start) / MINUTE * 3));
                return (
                  <li
                    key={block.id + block.start}
                    className={`obs-session__slot${current ? " is-current" : ""}${open ? " is-open" : ""}`}
                    style={{ "--slot-height": `${height}px` } as CSSProperties}
                  >
                    <div className="obs-session__slot-time">
                      <time dateTime={new Date(block.start).toISOString()}>{clock.format(block.start)}</time>
                      <time dateTime={new Date(block.end).toISOString()}>{clock.format(block.end)}</time>
                    </div>
                    <div className="obs-session__slot-body">
                      <div>
                        <h3>{block.label}</h3>
                        <p>{formatMinutes((block.end - block.start) / MINUTE)} · {status}</p>
                      </div>
                      {block.target && block.id !== currentTarget?.id && block.start <= now ? (
                        <button
                          type="button"
                          className="obs-btn obs-btn--ghost obs-btn--sm"
                          aria-label={done ? `Observed ${block.label}` : `Mark ${block.label} observed`}
                          aria-pressed={done}
                          disabled={saving || done}
                          onClick={() => onToggle(block.id)}
                        >
                          {done ? <><Check size={14} /> Observed</> : "Mark observed"}
                        </button>
                      ) : null}
                    </div>
                    {current ? (
                      <div
                        className="obs-session__now"
                        aria-hidden="true"
                        ref={nowRef}
                        style={{ top: `${(now - block.start) / (block.end - block.start) * 100}%` }}
                      />
                    ) : null}
                  </li>
                );
              })}
            </ol>
          ) : <p className="obs-session__muted">No targets are scheduled for this session.</p>}
          {rows.length > 0 && now >= rows[rows.length - 1].end ? (
            <div className="obs-session__finished" ref={nowRef}>All scheduled time slots have ended.</div>
          ) : null}
          {unscheduled.length > 0 ? (
            <div className="obs-session__unscheduled">
              <h3>Outside the event window</h3>
              <p>{unscheduled.map((target) => target.name).join(", ")}</p>
            </div>
          ) : null}
        </section>

        <aside className="obs-session__side" aria-label="Observing guidance">
          <section className="obs-session__panel" aria-labelledby="session-equipment">
            <h2 id="session-equipment"><Telescope size={17} /> Equipment recommendation</h2>
            {recommended?.target ? <p className="obs-session__muted">For {recommended.label}</p> : null}
            {upcoming && <p>Next up · {upcoming.label}</p>}
            {recommended || active?.id === "setup" ? (
              <>
                <h3>{advice.title}</h3>
                <p>{advice.detail}</p>
              </>
            ) : <p>No remaining target is scheduled.</p>}
          </section>
          {equipmentActions.map(action => <p className="obs-session__muted" key={action}>{action}</p>)}
          <Disclosure label="Device-location weather">
            <SessionWeather locationLabel="Use your position for a separate local estimate." />
          </Disclosure>
        </aside>
      </div>
    </>
  );
}
