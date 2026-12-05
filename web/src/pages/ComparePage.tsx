import { freezeRequest } from "../observation/freeze";
import { validateRequest } from "../observation/validation";
import { useEffect, useState } from "react";
import {
  Link,
  useNavigate,
  useParams,
  useSearchParams,
} from "react-router-dom";
import { ArrowLeft, ArrowRight, Bookmark, Check, MapPin } from "lucide-react";
import StarGlyph from "../components/StarGlyph";
import { ObservationBackdrop } from "../observation/ObservationBackdrop";
import {
  formatDateLong,
  formatDateTime,
  formatMinutes,
} from "../observation/time";
import type { ObservationRequest } from "../observation/types";
import {
  formatComparisonMessage,
  formatComparisonStatus,
  siteRationale,
} from "../services/comparisonPresentation";
import {
  comparisonFor,
  type ComparisonResult,
} from "../services/comparisonService";
import { draftService } from "../services/draftService";
import "../styles/observation.css";

import { api } from "../services/api";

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
  const site = sites.find((item) => item.id === siteId) ?? sites[0];
  const gear = request.gearSnapshot ?? request.equipment;
  const targetMinutes = request.targets.reduce(
    (total, target) => total + target.durationMin,
    0,
  );
  const rationale = site
    ? siteRationale(site.hardFailures, site.explanations)
    : null;

  const act = async (action: "cancel" | "save" | "start") => {
    setPending(true);
    setError("");
    try {
      const timestamp = new Date().toISOString();
      if (action === "cancel") {
        if (historical) {
          navigate("/history");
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

      const trip = await api<{ id: string }>(
        "/plans/" + request.id + "/trips",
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
      setError(e instanceof Error ? e.message : String(e));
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
      <section className="obs-results__plan" aria-labelledby="comparison-plan-title">
        <div>
          <h2 id="comparison-plan-title">Your plan at a glance</h2>
          <p>Key constraints used to evaluate the sites.</p>
        </div>
        <dl className="obs-results__plan-grid">
          <div>
            <dt>Targets</dt>
            <dd>{request.targets.length} · {formatMinutes(targetMinutes)} planned</dd>
          </div>
          <div>
            <dt>Equipment setup</dt>
            <dd>{formatMinutes(gear.setupTimeMin)}</dd>
          </div>
          <div>
            <dt>One-way travel limit</dt>
            <dd>
              {request.maxTravelMinutesOneWay === null
                ? "Not specified"
                : formatMinutes(request.maxTravelMinutesOneWay)}
            </dd>
          </div>
          <div>
            <dt>Trip window</dt>
            <dd>
              {request.earliestDeparture && request.latestReturnHome
                ? `${request.earliestDeparture}–${request.latestReturnHome}`
                : "Not specified"}
            </dd>
          </div>
        </dl>
      </section>
      <section className="obs-results__evidence" aria-labelledby="comparison-evidence-title">
        <div>
          <h2 id="comparison-evidence-title">Assessment and evidence</h2>
          <p>Model availability and missing evidence are shown separately from each site's score.</p>
        </div>
        <dl className="obs-results__status-grid">
          <div>
            <dt>Darkness model</dt>
            <dd>{formatComparisonStatus(result.status.model1)}</dd>
          </div>
          <div>
            <dt>Conditions assessment</dt>
            <dd>{formatComparisonStatus(result.status.model2Conditions)}</dd>
          </div>
          <div>
            <dt>LightGBM model</dt>
            <dd>{formatComparisonStatus(result.status.model2Lightgbm)}</dd>
          </div>
        </dl>
        {result.dataSources.length > 0 && (
          <div className="obs-results__evidence-list">
            <h3>Data sources</h3>
            <ul>
              {result.dataSources.map((source) => (
                <li key={source}>{formatComparisonMessage(source)}</li>
              ))}
            </ul>
          </div>
        )}
        {result.warnings.length > 0 && (
          <div className="obs-results__evidence-list">
            <h3>Warnings</h3>
            <ul>
              {result.warnings.map((warning, index) => (
                <li key={`${warning}-${index}`}>{formatComparisonMessage(warning)}</li>
              ))}
            </ul>
          </div>
        )}
        {result.confidenceLimitations.length > 0 && (
          <div className="obs-results__evidence-list">
            <h3>Limitations</h3>
            <ul>
              {result.confidenceLimitations.map((limitation, index) => (
                <li key={`${limitation}-${index}`}>
                  {formatComparisonMessage(limitation)}
                </li>
              ))}
            </ul>
          </div>
        )}
      </section>
      {!sites.some((s) => s.usable) && (
        <p>No feasible observing slot for these inputs.</p>
      )}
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
                {index === 0 && sites.length > 1 ? (
                  <strong>Top score · </strong>
                ) : null}
                {candidate.usable
                  ? formatMinutes(candidate.minutes) + " observing"
                  : "No feasible observing time"}
              </span>
            </div>
            <dl className="obs-site__metrics">
              <div>
                <dt>Sky darkness</dt>
                <dd>Bortle {candidate.bortle}</dd>
              </div>
              <div>
                <dt>Cloud cover</dt>
                <dd>
                  {candidate.cloud === null ? "Unknown" : candidate.cloud + "%"}
                </dd>
              </div>
              <div>
                <dt>Moon</dt>
                <dd>{candidate.moon}</dd>
              </div>
              <div>
                <dt>One-way travel</dt>
                <dd>
                  {candidate.travelMinutes === null
                    ? "Unknown"
                    : formatMinutes(candidate.travelMinutes)}
                </dd>
              </div>
            </dl>
            <span className="obs-site__score" aria-label={
              typeof candidate.score === "number"
                ? `Score ${candidate.score} out of 100`
                : "Score unavailable"
            }>
              <strong>{candidate.score}</strong>
              <small>/ 100</small>
            </span>
          </label>
        ))}
      </fieldset>
      {site && (
        <section className="obs-results__trip" aria-labelledby="selected-site-title">
          <header>
            <h2 id="selected-site-title">Why this site ranked here</h2>
            <p>{site.name} · {result.zone}</p>
          </header>
          <div className="obs-results__rationale-grid">
            <div>
              <h3>Hard constraints</h3>
              {rationale && rationale.hardConstraints.length > 0 ? (
                <ul>
                  {rationale.hardConstraints.map((constraint) => (
                    <li key={constraint.title}>
                      <strong>{constraint.title}</strong>
                      <p>{constraint.detail}</p>
                    </li>
                  ))}
                </ul>
              ) : (
                <p>No blocking constraint was reported for this option.</p>
              )}
            </div>
            <div>
              <h3>Ranking explanation</h3>
              {rationale && rationale.explanations.length > 0 ? (
                <ul>
                  {rationale.explanations.map((line, index) => (
                    <li key={`${line}-${index}`}>{line}</li>
                  ))}
                </ul>
              ) : (
                <p>The ranking engine returned no additional explanation for this option.</p>
              )}
            </div>
          </div>
          <div className="obs-results__schedule">
            <h3>Observing schedule</h3>
            {site.slots.length > 0 ? (
              <ol>
                {site.slots.map((slot) => (
                  <li key={slot.startsAt}>
                    <time dateTime={slot.startsAt}>
                      {formatDateTime(slot.startsAt, result.zone)}
                    </time>
                    {" – "}
                    <time dateTime={slot.endsAt}>
                      {formatDateTime(slot.endsAt, result.zone)}
                    </time>
                    {" · "}{slot.targetName ?? "Observing slot"}
                  </li>
                ))}
              </ol>
            ) : (
              <p>No observing slots were returned for this option.</p>
            )}
          </div>
        </section>
      )}
      {savedTrip && <Link to={"/trip/" + savedTrip}>Open saved trip</Link>}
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
          <ArrowLeft size={16} /> Cancel
        </button>
        <p>
          <Check size={15} /> {site?.name ?? "No selection"}
        </p>
        <button
          type="button"
          className="obs-btn obs-btn--ghost"
          disabled={pending || !!savedTrip || !site?.usable}
          onClick={() => void act("save")}
        >
          <Bookmark size={16} /> Save for later
        </button>
        <button
          type="button"
          className="obs-btn obs-btn--light"
          disabled={pending || !!savedTrip || !site?.usable}
          onClick={() => void act("start")}
        >
          Start now <ArrowRight size={16} />
        </button>
      </footer>
    </div>
  );
}

export default function ComparePage() {
  const { id } = useParams();
  const [params, setParams] = useSearchParams();
  const chosen = params.get("night");
  const run = params.get("run");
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
  }, [id, chosen, run]);

  return (
    <div className="obs-page">
      <ObservationBackdrop />
      <header className="obs-topbar">
        <div className="obs-topbar__left">
          <Link className="obs-brand" to="/" aria-label="AstroGaze home">
            <StarGlyph className="obs-brand__star" size={12} />
            AstroGaze
          </Link>
          <Link className="obs-topbar__back" to="/dashboard">
            <ArrowLeft size={15} /> Dashboard
          </Link>
        </div>
      </header>
      <main className="obs-results" id="main">
        {failure || (startError && draft?.status === "frozen") ? (
          <p role="alert">
            {failure || startError} ·{" "}
            <Link to={`/plan/${id}/edit`}>Open plan</Link>
          </p>
        ) : loaded?.id !== id ? (
          <p role="status">Loading the comparison…</p>
        ) : loaded?.request && (run || loaded.request.status === "frozen") ? (
          <>
            {!run && loaded.request.dates.length > 1 && (
              <label>
                Observing night{" "}
                <select
                  className="obs-input"
                  value={chosen ?? loaded.request.dates.slice().sort()[0]}
                  onChange={(e) => setParams({ night: e.target.value })}
                >
                  {loaded.request.dates
                    .slice()
                    .sort()
                    .map((d) => (
                      <option key={d}>{d}</option>
                    ))}
                </select>
              </label>
            )}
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
