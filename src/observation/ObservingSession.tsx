import { useEffect, useMemo, useRef, useState, type CSSProperties } from "react";
import { ArrowDownToLine, Check, Clock3, MapPin, Telescope } from "lucide-react";
import { draftService } from "../services/draftService";
import type { ObservationRequest } from "./types";
import { crossesMidnight, formatDateLong, formatMinutes } from "./time";
import { buildObservingAgenda, gearAdvice, MINUTE, type AgendaBlock } from "./observingAgenda";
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

function LiveAgenda({
  request,
  session,
  siteId,
  saving,
  onToggle,
}: {
  request: ObservationRequest;
  session: Session;
  siteId: string;
  saving: boolean;
  onToggle: (id: string) => void;
}) {
  const [now, setNow] = useState(Date.now);
  const nowRef = useRef<HTMLDivElement>(null);
  const arrived = Date.parse(session.arrivedAt);
  const gear = request.gearSnapshot ?? request.equipment;
  const timeZone = request.start?.timeZone;
  const isFixed = request.searchMode === "fixed_site";
  const weatherLocation = isFixed
    ? request.fixedSite ?? undefined
    : request.areas.find((area) => area.id === siteId);
  const weatherLabel = weatherLocation
    ? isFixed ? "At the planned site" : "Near the selected observing area"
    : undefined;
  const clock = useMemo(() => clockFormat(timeZone), [timeZone]);
  const liveClock = useMemo(() => clockFormat(timeZone, true), [timeZone]);
  const { blocks, unscheduled } = useMemo(
    () => buildObservingAgenda(request.targets, arrived, gear.setupTimeMin, timeZone),
    [request.targets, arrived, gear.setupTimeMin, timeZone],
  );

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
  const next = blocks.find((block) => block.target && block.end > now && !observed.has(block.id));
  const advice = gearAdvice(gear, next?.target);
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
      <section className="obs-session__stats" aria-label="Live session statistics">
        <div>
          <span className="obs-session__stat-label"><Clock3 size={14} /> {timeZone ?? "Device time"}</span>
          <time className="obs-session__stat-value" dateTime={new Date(now).toISOString()}>{liveClock.format(now)}</time>
        </div>
        <div>
          <span className="obs-session__stat-label">Time on site</span>
          <strong>{formatMinutes(Math.floor(Math.max(0, now - arrived) / MINUTE))}</strong>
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
              <p className="obs-session__muted">Built from your target durations and event windows.</p>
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
                    key={block.id}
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
                      {block.target && block.start <= now ? (
                        <button
                          type="button"
                          className="obs-btn obs-btn--ghost obs-btn--sm"
                          aria-label={done ? `Undo observed for ${block.label}` : `Mark ${block.label} observed`}
                          aria-pressed={done}
                          disabled={saving}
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
            {next?.target ? <p className="obs-session__muted">For {next.label}</p> : null}
            {next || active?.id === "setup" ? (
              <>
                <h3>{advice.title}</h3>
                <p>{advice.detail}</p>
              </>
            ) : <p>No remaining target is scheduled.</p>}
          </section>
          <SessionWeather location={weatherLocation} locationLabel={weatherLabel} />
        </aside>
      </div>
    </>
  );
}

export default function ObservingSession({
  request,
  site,
  night,
}: {
  request: ObservationRequest;
  site: { id: string; name: string };
  night?: string;
}) {
  const [session, setSession] = useState(request.comparison?.session);
  const [saving, setSaving] = useState(false);
  const [error, setError] = useState("");
  const heading = useRef<HTMLHeadingElement>(null);

  async function persist(change: (previous?: Session) => Session, focus = false) {
    setSaving(true);
    setError("");
    try {
      const latest = await draftService.load(request.id);
      if (!latest || latest.comparison?.state !== "started" || latest.comparison.siteId !== site.id) {
        throw new Error("Trip unavailable");
      }
      const next = change(latest.comparison.session);
      await draftService.save({
        ...latest,
        updatedAt: new Date().toISOString(),
        comparison: { ...latest.comparison, session: next },
      });
      setSession(next);
      if (focus) {
        requestAnimationFrame(() => {
          heading.current?.focus();
          window.scrollTo(0, 0);
        });
      }
    } catch {
      setError("Could not save this session change. Try again.");
    } finally {
      setSaving(false);
    }
  }

  return (
    <div className="obs-results__body obs-session">
      <header className="obs-results__heading">
        <h1 ref={heading} tabIndex={-1}>{session ? "Observing session" : "Trip started"}</h1>
        <p className="obs-session__place"><MapPin size={16} /> {site.name}</p>
        {!session ? <p>Confirm when you reach the site to start the observing agenda.</p> : null}
      </header>
      {error ? <p className="obs-results__error" role="alert">{error}</p> : null}
      {session ? (
        <LiveAgenda
          request={request}
          session={session}
          siteId={site.id}
          saving={saving}
          onToggle={(id) => void persist((previous = session) => ({
            ...previous,
            observedTargetIds: previous.observedTargetIds.includes(id)
              ? previous.observedTargetIds.filter((value) => value !== id)
              : [...previous.observedTargetIds, id],
          }))}
        />
      ) : (
        <section className="obs-session__panel obs-session__arrival" aria-labelledby="trip-itinerary">
          <h2 id="trip-itinerary">Your itinerary</h2>
          <dl className="obs-session__readings">
            <div><dt>Observation night</dt><dd>{night ? formatDateLong(night) : "Unscheduled"}</dd></div>
            <div><dt>Earliest departure</dt><dd>{request.earliestDeparture ?? "—"}</dd></div>
            <div><dt>Latest return home</dt><dd>{request.latestReturnHome ?? "—"}{crossesMidnight(request.earliestDeparture, request.latestReturnHome) ? " · next day" : ""}</dd></div>
          </dl>
          <button
            type="button"
            className="obs-btn obs-btn--light"
            disabled={saving}
            onClick={() => void persist((previous) => previous ?? { arrivedAt: new Date().toISOString(), observedTargetIds: [] }, true)}
          >
            <Check size={16} /> I’ve arrived
          </button>
        </section>
      )}
    </div>
  );
}
