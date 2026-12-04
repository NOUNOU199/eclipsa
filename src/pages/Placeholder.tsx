import "@fontsource/space-mono";
import "../styles/placeholder.css";
import { Link } from "react-router-dom";

type PlaceholderProps = {
  name: string;
};

export default function Placeholder({ name }: PlaceholderProps) {
  return (
    <main className="placeholder">
      <Link className="placeholder__back" to="/dashboard">
        ← BACK TO DASHBOARD
      </Link>
      <section className="placeholder__tile" aria-label={`${name} placeholder`}>
        <p className="placeholder__label">ROUTE PLACEHOLDER</p>
        <h1 className="placeholder__title">{name}</h1>
        <Link className="placeholder__link" to="/">
          BACK TO ASTROGAZE →
        </Link>
      </section>
    </main>
  );
}
