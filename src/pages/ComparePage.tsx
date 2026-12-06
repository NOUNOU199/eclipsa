import { lazy, Suspense, useEffect, useState } from "react";
import { Link, useNavigate, useParams } from "react-router-dom";
import { ArrowLeft, ArrowRight, Bookmark, Check, MapPin } from "lucide-react";
import StarGlyph from "../components/StarGlyph";
import { ObservationBackdrop } from "../observation/ObservationBackdrop";
import { formatDateLong, formatMinutes, isPastDate } from "../observation/time";
import type { ObservationRequest } from "../observation/types";
import { mockComparison } from "../services/comparisonService";
import { draftService } from "../services/draftService";
import "../styles/observation.css";

const ObservingSession = lazy(() => import("../observation/ObservingSession"));

function ComparisonResults({ request }: { request: ObservationRequest }) {
  const navigate = useNavigate();
  const sites = mockComparison(request);
  const [siteId, setSiteId] = useState(request.comparison?.siteId ?? sites[0].id);
  const [started, setStarted] = useState(request.comparison?.state === "started");
  const [pending, setPending] = useState(false);
  const [error, setError] = useState("");
  const site = sites.find((item) => item.id === siteId) ?? sites[0];
  const date = [...request.dates].sort().find((day) => !isPastDate(day));

  const act = async (action: "cancel" | "save" | "start") => {
    setPending(true);
    setError("");
    try {
      const timestamp = new Date().toISOString();
      if (action === "cancel") {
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

      await draftService.save({
        ...request,
        updatedAt: timestamp,
        comparison: { siteId: site.id, state: action === "save" ? "saved" : "started" },
      });
      if (action === "save") {
        navigate("/plans");
      } else {
        setStarted(true);
        window.scrollTo(0, 0);
      }
    } catch {
      setError("The plan could not be saved on this device. Please try again.");
    } finally {
      setPending(false);
    }
  };

  if (started) {
    return (
      <Suspense fallback={<p role="status">Loading your trip…</p>}>
        <ObservingSession request={request} site={site} night={date} />
      </Suspense>
    );
  }

  return (
    <div className="obs-results__body">
      <header className="obs-results__heading">
        <h1>Site comparison</h1>
        <p>Choose where you want to observe. Scores and conditions are sample data.</p>
        <p className="obs-results__context">
          {request.start?.label ? <span><MapPin size={15} /> From {request.start.label}</span> : null}
          {date ? <span>{formatDateLong(date)}</span> : null}
          <span>{sites.length} {sites.length === 1 ? "site" : "sites"}</span>
        </p>
      </header>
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
                {index === 0 && sites.length > 1 ? <strong>Top score · </strong> : null}
                {candidate.note}
              </span>
            </div>
            <dl className="obs-site__metrics">
              <div><dt>Sky darkness</dt><dd>Bortle {candidate.bortle}</dd></div>
              <div><dt>Cloud cover</dt><dd>{candidate.cloud}%</dd></div>
              <div><dt>Moon</dt><dd>{candidate.moon}</dd></div>
              <div><dt>One-way travel</dt><dd>{formatMinutes(candidate.travelMinutes)}</dd></div>
            </dl>
            <span className="obs-site__score" aria-label={`Score ${candidate.score} out of 100`}>
              <strong>{candidate.score}</strong><small>/ 100</small>
            </span>
          </label>
        ))}
      </fieldset>
      {error ? <p className="obs-results__error" role="alert">{error}</p> : null}
      <footer className="obs-results__actions" aria-label="Comparison actions">
        <button type="button" className="obs-btn obs-btn--ghost" disabled={pending} onClick={() => void act("cancel")}>
          <ArrowLeft size={16} /> Cancel
        </button>
        <p><Check size={15} /> {site.name}</p>
        <button type="button" className="obs-btn obs-btn--ghost" disabled={pending} onClick={() => void act("save")}>
          <Bookmark size={16} /> Save for later
        </button>
        <button type="button" className="obs-btn obs-btn--light" disabled={pending} onClick={() => void act("start")}>
          Start now <ArrowRight size={16} />
        </button>
      </footer>
    </div>
  );
}

export default function ComparePage() {
  const { id } = useParams();
  const [loaded, setLoaded] = useState<{ id: string; request: ObservationRequest | null }>();
  useEffect(() => {
    document.title = "Site comparison — AstroGaze";
    if (!id) return;
    let current = true;
    void draftService.load(id).then((request) => {
      if (current) setLoaded({ id, request });
    });
    return () => { current = false; };
  }, [id]);

  return (
    <div className="obs-page">
      <ObservationBackdrop />
      <header className="obs-topbar">
        <div className="obs-topbar__left">
          <Link className="obs-brand" to="/" aria-label="AstroGaze home">
            <StarGlyph className="obs-brand__star" size={12} />
            AstroGaze
          </Link>
          <Link className="obs-topbar__back" to="/dashboard"><ArrowLeft size={15} /> Dashboard</Link>
        </div>
      </header>
      <main className="obs-results" id="main">
        {loaded?.id !== id ? (
          <p role="status">Loading the comparison…</p>
        ) : loaded?.request?.status === "frozen" ? (
          <ComparisonResults key={id} request={loaded.request} />
        ) : (
          <div className="obs-results__heading">
            <h1>Comparison unavailable</h1>
            <p>{loaded?.request ? "Finish reviewing your plan to compare sites." : "This plan could not be found on this device."}</p>
            <Link className="obs-btn obs-btn--ghost" to={loaded?.request ? `/plan/${id}/edit` : "/plans"}>
              {loaded?.request ? "Return to plan" : "Open saved plans"}
            </Link>
          </div>
        )}
      </main>
    </div>
  );
}
