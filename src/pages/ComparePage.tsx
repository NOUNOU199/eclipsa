import { Link, useParams } from "react-router-dom";
import "../styles/observation.css";

export default function ComparePage() {
  const { id } = useParams();
  return (
    <main className="obs-compare">
      <section className="obs-compare__card">
        <p className="obs-eyebrow">COMPARING OBSERVATION SITES</p>
        <h1>Comparing observation sites...</h1>
        <p>
          Your request is frozen and the equipment snapshot is saved. We are
          comparing realistic observation sites and building schedules. No
          final site or schedule has been selected yet.
        </p>
        <p className="obs-mono obs-compare__id">Request {id}</p>
        <Link className="obs-btn obs-btn--ghost" to="/dashboard">
          Back to dashboard
        </Link>
      </section>
    </main>
  );
}
