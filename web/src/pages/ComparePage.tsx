import { freezeRequest } from "../observation/freeze";
import { validateRequest } from "../observation/validation";
import { useEffect, useState } from "react";
import {
  Link,
  useNavigate,
  useParams,
  useSearchParams,
} from "react-router-dom";
import { ArrowLeft, ArrowRight, Bookmark, CalendarDays, Check, Clock3, MapPin } from "lucide-react";
import { BrandLockup } from "../components/Brand";
import Disclosure from "../components/Disclosure";
import { ObservationBackdrop } from "../observation/ObservationBackdrop";
import {
  formatDateLong,
  formatDateTime,
  formatMinutes,
} from "../observation/time";
import type { ObservationRequest } from "../observation/types";
import {
  comparisonFor,
  type ComparisonResult,
} from "../services/comparisonService";
import { draftService } from "../services/draftService";
import "../styles/observation.css";
import { NightVisionToggle, useNightVision } from "../observation/NightVision";

import { api, ApiError } from "../services/api";

const reasons: Record<string, string> = {
  unknownAccessPoint: "The observing site's access point is unknown.",
  unknownWalkDuration: "Walking time from parking is unknown.",
  outboundRouteUnavailable: "No driving route to this site is available.",
  returnRouteUnavailable: "No return route is available.",
  travelBudgetExceeded: "Travel exceeds the limit in your plan.",
  noTimeAfterTravelAndSetup: "Travel and setup leave too little time to observe.",
  noRequestedBlockFits: "No requested target fits the observing window.",
  accessNeedsRequireConfirmation: "Check that the site meets your access needs.",
  demoScheduleNotValidated: "This demo schedule uses illustrative times.",
};

function explain(value: string) {
  return reasons[value] ?? value.replace(/([a-z])([A-Z])/g, "$1 $2").replaceAll("_", " ");
}

function ObservingSchedule({
  site,
  timeZone,
}: {
  site: ComparisonResult["sites"][number];
  timeZone: string;
}) {
  const time = new Intl.DateTimeFormat(undefined, { timeZone, hour: "2-digit", minute: "2-digit" });
  const day = new Intl.DateTimeFormat(undefined, { timeZone, weekday: "short", month: "short", day: "numeric" });

  function timeRange(start: string, end: string) {
    const from = new Date(start);
    const until = new Date(end);
    return time.format(from) + " – " + time.format(until) + (day.format(from) !== day.format(until) ? " · " + day.format(until) : "");
  }

  return (
    <section className="obs-schedule" aria-labelledby="selected-schedule">
      <div className="obs-schedule__heading">
        <div>
          <h2 id="selected-schedule">Observing schedule</h2>
          <p><MapPin size={14} aria-hidden="true" /> {site.name}</p>
        </div>
        <span className="obs-schedule__zone"><Clock3 size={14} aria-hidden="true" /> {timeZone}</span>
      </div>
      {(site.readyAt || site.finishBy) && (
        <dl className="obs-schedule__window">
          {site.readyAt && <div><dt>Ready to observe</dt><dd>{formatDateTime(site.readyAt, timeZone)}</dd></div>}
          {site.finishBy && <div><dt>Finish observing by</dt><dd>{formatDateTime(site.finishBy, timeZone)}</dd></div>}
        </dl>
      )}
      {site.slots.length ? (
        <ol className="obs-schedule__rows">
          {site.slots.map((slot, index) => {
            const date = day.format(new Date(slot.startsAt));
            const previous = site.slots[index - 1];
            const showDate = !previous || day.format(new Date(previous.startsAt)) !== date;
            return (
              <li className="obs-schedule__slot" key={slot.startsAt}>
                <div className="obs-schedule__time">
                  {showDate && <span>{date}</span>}
                  <strong>{timeRange(slot.startsAt, slot.endsAt)}</strong>
                </div>
                <span className="obs-schedule__target">{slot.targetName ?? "Observing slot"}</span>
              </li>
            );
          })}
        </ol>
      ) : (
        <div className="obs-schedule__empty">
          <CalendarDays size={17} aria-hidden="true" />
          <p>No observing slots fit this site and night.</p>
        </div>
      )}
      {!!site.explanations.length && (
        <Disclosure label="Why this site ranked here" className="obs-schedule__why">
          <ul>
            {[...new Set(site.explanations)].map(line => <li key={line}>{explain(line)}</li>)}
          </ul>
        </Disclosure>
      )}
    </section>
  );
}

function ComparisonResults({
  request,
  result,
  historical,
}: {
  request: ObservationRequest;
  result: ComparisonResult;
  historical: boolean;
}) {
  const navigate = useNavigate();
  const sites = result.sites;
  const [siteId, setSiteId] = useState(
    sites.find((s) => s.usable)?.id ?? sites[0]?.id,
  );

  const [savedTrip, setSavedTrip] = useState("");
  const [pending, setPending] = useState(false);
  const [error, setError] = useState("");
  const tripsPath = "/plans/" + encodeURIComponent(request.id) + "/trips";

  useEffect(() => {
    let current = true;
    api<{ id: string } | null>(tripsPath).then(trip => {
      if (current && trip) setSavedTrip(trip.id);
    }).catch(() => {});
    return () => { current = false; };
  }, [tripsPath]);

  const site = sites.find((item) => item.id === siteId) ?? sites[0];

  const act = async (action: "cancel" | "save" | "start" | "demo") => {
    if (pending || (action !== "cancel" && !site)) return;
    setPending(true);
    setError("");
    try {
      const timestamp = new Date().toISOString();
      if (action === "cancel") {
        if (historical) {
          navigate(`/plan/new?duplicate=${encodeURIComponent(request.id)}`);
          return;
        }
        await draftService.save({
          ...request,
          updatedAt: timestamp,
          status: "draft",
          frozenAt: undefined,
          gearSnapshot: undefined,
          gearSnapshotAt: undefined,
          comparison: undefined,
        });
        navigate(`/plan/${request.id}/edit`, { replace: true });
        return;
      }

      if (action === "demo") {
        const trip = await api<{ id: string }>(
          "/plans/" + request.id + "/demo-trips",
          {
            method: "POST",
            body: {
              comparisonId: result.comparisonId,
              optionId: site.id,
              expectedVersion: result.version,
            },
          },
        );
        navigate("/trip/" + trip.id);
        return;
      }

      const trip = await api<{ id: string }>(
        tripsPath,
        {
          method: "POST",
          body: {
            comparisonId: result.comparisonId,
            optionId: site.id,
            expectedVersion: result.version,
          },
        },
      );
      setSavedTrip(trip.id);
      if (action === "start")
        await api("/trips/" + trip.id + "/events", {
          method: "POST",
          body: {
            clientEventId: crypto.randomUUID(),
            kind: "depart",
            occurredAt: timestamp,
          },
        });
      navigate(action === "start" ? "/trip/" + trip.id : "/dashboard");
    } catch (e) {
      if (e instanceof ApiError && e.status === 409 && action !== "cancel") {
        const existing = await api<{ id: string } | null>(tripsPath).catch(() => null);
        if (existing) {
          setSavedTrip(existing.id);
          return;
        }
      }
      setError(e instanceof Error ? e.message : "The trip could not be started.");
    } finally {
      setPending(false);
    }
  };

  return (
    <div className="obs-results__body">
      <header className="obs-results__heading">
        <h1>Site comparison</h1>
        <p>Choose where you want to observe.</p>
        <p className="obs-results__context">
          {request.start?.label ? (
            <span>
              <MapPin size={15} /> From {request.start.label}
            </span>
          ) : null}
          {result.night ? <span>{formatDateLong(result.night)}</span> : null}
          <span>
            {sites.length} {sites.length === 1 ? "site" : "sites"}
          </span>
        </p>
      </header>
      {!sites.some(s => s.usable) && (
        <section className="obs-results__status">
          <h2>No usable observing window</h2>
          <p>Try another night, allow more travel time, or change the targets in your plan.</p>
          <button type="button" className="obs-btn obs-btn--ghost" disabled={pending} onClick={() => void act("cancel")}>
            {historical ? "Edit a copy of the plan" : "Edit dates or targets"}
          </button>
        </section>
      )}
      <Disclosure className="obs-results__details" label="Planning details">
        {result.source === "engine" ? (
          <p>Darkness model · {explain(result.status.model1)} · Conditions · {explain(result.status.model2Conditions)} · LightGBM · {explain(result.status.model2Lightgbm)}</p>
        ) : <p>Standard backend scheduler</p>}
        {result.warnings.map(warning => <p key={warning}>{explain(warning)}</p>)}
      </Disclosure>
      <fieldset className="obs-results__sites">
        <legend className="visually-hidden">Choose an observation site</legend>
        {sites.map((candidate, index) => (
          <label className="obs-site" key={candidate.id}>
            <input
              type="radio"
              name="comparison-site"
              aria-label={candidate.name}
              checked={site.id === candidate.id}
              disabled={pending}
              onChange={() => setSiteId(candidate.id)}
            />
            <div className="obs-site__main">
              <span className="obs-site__name">{candidate.name}</span>
              <span className="obs-site__note">
                {index === sites.findIndex(item => item.usable) && sites.length > 1 && <strong>Recommended · </strong>}
                {candidate.usable
                  ? formatMinutes(candidate.minutes) + " observing"
                  : "No feasible observing time"}
              </span>
            </div>
            <dl className="obs-site__metrics">
              <div>
                <dt>Sky darkness</dt>
                <dd>{candidate.bortle === "Unknown" ? "Unavailable" : `Bortle ${candidate.bortle}`}</dd>
              </div>
              <div>
                <dt>Cloud cover</dt>
                <dd>
                  {candidate.cloud === null ? "Unavailable" : candidate.cloud + "%"}
                </dd>
              </div>
              <div>
                <dt>Moon</dt>
                <dd>{candidate.moon}</dd>
              </div>
              <div>
                <dt>One-way travel</dt>
                <dd>{candidate.travelMinutes == null ? "Unavailable" : formatMinutes(candidate.travelMinutes)}</dd>
              </div>
            </dl>
            <span
              className="obs-site__score"
              aria-label={
                result.source === "engine"
                  ? `Score ${candidate.score} out of 100`
                  : `Backend scheduler rank ${candidate.rank}`
              }
            >
              <strong>
                {result.source === "engine"
                  ? candidate.score
                  : `#${candidate.rank}`}
              </strong>
              <small>{result.source === "engine" ? "/ 100" : "rank"}</small>
            </span>
          </label>
        ))}
      </fieldset>
      {site && <ObservingSchedule site={site} timeZone={result.zone} />}
      {result.source === "backend" && site && !savedTrip && (
        <Disclosure className="obs-results__details" label="Demo session">
          <p>Try the live screen with an illustrative observing schedule.</p>
          <button type="button" className="obs-btn obs-btn--ghost" disabled={pending} onClick={() => void act("demo")}>
            Try demo session <ArrowRight size={16} aria-hidden="true" />
          </button>
        </Disclosure>
      )}
      {error ? (
        <p className="obs-results__error" role="alert">
          {error}
        </p>
      ) : null}
      <footer className="obs-results__actions" aria-label="Comparison actions">
        <button
          type="button"
          className="obs-btn obs-btn--ghost"
          disabled={pending}
          onClick={() => void act("cancel")}
        >
          <ArrowLeft size={16} aria-hidden="true" /> {historical ? "Edit a copy" : "Back to plan"}
        </button>
        <p>
          <Check size={15} /> {site?.name ?? "No selection"}
        </p>
        {savedTrip ? (
          <Link className="obs-btn obs-btn--light" to={"/trip/" + savedTrip}>Resume trip <ArrowRight size={16} aria-hidden="true" /></Link>
        ) : (
          <>
            <button type="button" className="obs-btn obs-btn--ghost" disabled={pending || !site?.usable} onClick={() => void act("save")}>
              <Bookmark size={16} aria-hidden="true" /> Save for later
            </button>
            <button type="button" className="obs-btn obs-btn--light" disabled={pending || !site?.usable} onClick={() => void act("start")}>
              Start trip <ArrowRight size={16} aria-hidden="true" />
            </button>
          </>
        )}
      </footer>
    </div>
  );
}

export default function ComparePage() {
  const { id } = useParams();
  const { enabled: nightVision } = useNightVision();
  const [params, setParams] = useSearchParams();
  const chosen = params.get("night");
  const run = params.get("run");
  const scheduler = params.get("scheduler") === "engine" || (run && params.get("scheduler") !== "backend") ? "engine" : "backend";
  const [loaded, setLoaded] = useState<{
    id: string;
    request: ObservationRequest | null;
  }>();
  const [result, setResult] = useState<ComparisonResult>();
  const [failure, setFailure] = useState("");
  const [starting, setStarting] = useState(false);
  const [startError, setStartError] = useState("");
  const draft = loaded?.id === id ? loaded?.request : null;
  const draftIssue =
    !run && draft?.status === "draft"
      ? validateRequest(draft).find((issue) => issue.severity === "error")
      : undefined;

  const startComparison = async () => {
    if (!id || !draft || draftIssue || starting) return;
    setStarting(true);
    setStartError("");
    try {
      const request = freezeRequest(draft);
      await draftService.save(request);
      setLoaded({ id, request });
      setResult(
        await comparisonFor(
          id,
          chosen ?? request.dates.slice().sort()[0],
          null,
          scheduler,
        ),
      );
    } catch (error) {
      const message =
        error instanceof Error
          ? error.message
          : "Could not start the comparison.";
      setStartError(message);
    } finally {
      setStarting(false);
    }
  };

  const changeScheduler = (source: "backend" | "engine") => {
    setParams(
      (previous) => {
        const next = new URLSearchParams(previous);
        next.set("scheduler", source);
        next.delete("run");
        return next;
      },
      { replace: true },
    );
  };

  useEffect(() => {
    document.title = "Site comparison — AstroGaze";
    if (!id) return;
    let current = true;
    setFailure("");
    setStartError("");
    setResult(undefined);
    void draftService
      .load(id)
      .then(async (request) => {
        if (current) setLoaded({ id, request });
        if (run || request.status === "frozen") {
          const value = await comparisonFor(
            id,
            chosen ?? request.dates.slice().sort()[0],
            run,
            scheduler,
          );
          if (current) setResult(value);
        }
      })
      .catch((e) => {
        if (current) setFailure(e.message);
      });
    return () => {
      current = false;
    };
  }, [id, chosen, run, scheduler]);

  return (
    <div className={`obs-page${nightVision ? " is-night" : ""}`}>
      <ObservationBackdrop />
      <header className="obs-topbar">
        <div className="obs-topbar__left">
          <Link className="obs-brand" to="/" aria-label="AstroGaze home">
            <BrandLockup height={18} />
          </Link>
          <Link className="obs-topbar__back" to="/dashboard">
            <ArrowLeft size={15} /> Dashboard
          </Link>
        </div>
        <NightVisionToggle />
      </header>
      <main className="obs-results" id="main">
        {failure || (startError && draft?.status === "frozen") ? (
          <div className="obs-results__heading" role="alert">
            <p>
              {failure || startError} ·{" "}
              <Link className="obs-link-action" to={`/plan/${id}/edit`}>Open plan <ArrowRight size={15} aria-hidden="true" /></Link>
            </p>
            {scheduler === "engine" && draft?.status === "frozen" && (
              <button
                type="button"
                className="obs-btn obs-btn--light"
                disabled={starting}
                onClick={() => changeScheduler("backend")}
              >
                Continue with backend scheduler
              </button>
            )}
          </div>
        ) : loaded?.id !== id ? (
          <p role="status">Loading the comparison…</p>
        ) : loaded?.request && (run || loaded.request.status === "frozen") ? (
          <>
            {!run && <div className="obs-results__controls">
              {loaded.request.dates.length > 1 && <label>
                Observing night{" "}
                <select
                  className="obs-input"
                  value={chosen ?? loaded.request.dates.slice().sort()[0]}
                  onChange={(event) => {
                    const next = new URLSearchParams(params);
                    next.set("night", event.target.value);
                    next.delete("run");
                    setParams(next);
                  }}
                >
                  {loaded.request.dates
                    .slice()
                    .sort()
                    .map((d) => (
                      <option key={d}>{d}</option>
                    ))}
                </select>
              </label>}
              <button type="button" className="obs-btn obs-btn--ghost obs-btn--sm" onClick={() => changeScheduler(scheduler === "engine" ? "backend" : "engine")}>
                {scheduler === "engine" ? "Use standard scheduler" : "Try model comparison"}
              </button>
            </div>}
            {result ? (
              <ComparisonResults
                key={result.comparisonId}
                request={loaded.request}
                result={result}
                historical={!!run}
              />
            ) : (
              <p role="status">Computing your observing schedule…</p>
            )}
          </>
        ) : (
          <div className="obs-results__heading">
            <h1>
              {draft && !draftIssue
                ? "Compare observation sites"
                : "Comparison unavailable"}
            </h1>
            <p>
              {loaded?.request
                ? (draftIssue?.message ??
                  "Confirm your saved plan to run the comparison.")
                : "This plan could not be found on this account."}
            </p>
            {startError && <p role="alert">{startError}</p>}
            {draft && !draftIssue && (
              <button
                type="button"
                className="obs-btn obs-btn--light"
                disabled={starting}
                onClick={() => void startComparison()}
              >
                {starting ? "Saving plan…" : "Freeze and compare"}
              </button>
            )}
            <Link
              className="obs-btn obs-btn--ghost"
              to={loaded?.request ? `/plan/${id}/edit` : "/plans"}
            >
              {loaded?.request ? "Return to plan" : "Open saved plans"}
            </Link>
          </div>
        )}
      </main>
    </div>
  );
}
