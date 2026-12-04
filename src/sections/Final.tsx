import { useRef } from "react";
import StarGlyph from "../components/StarGlyph";
import { MilkyWayToggle } from "../components/MilkyWayCursor";
import { useSectionReveal } from "../hooks/useSectionReveal";
import { useStaggerReveal } from "../hooks/useStaggerReveal";
import { scrollToSection } from "../hooks/useLenis";

const LABELS = [
  "Dated light-pollution maps",
  "Hourly forecasts",
  "Dew and gust risk",
  "Moon and Sun position",
  "Your data stays private",
];

type FinalProps = {
  reducedMotion: boolean;
};

export default function Final({ reducedMotion }: FinalProps) {
  const contentRef = useRef<HTMLDivElement>(null);
  const labelsRef = useRef<HTMLUListElement>(null);
  useSectionReveal(contentRef, reducedMotion);
  useStaggerReveal(labelsRef, reducedMotion, ".final__label", 0.06);

  return (
    <section
      id="final"
      className="section section--final"
      aria-labelledby="final-title"
    >
      <div className="final__inner" ref={contentRef}>
        <ul className="final__labels" ref={labelsRef}>
          {LABELS.map((label) => (
            <li className="final__label" key={label}>
              {label}
            </li>
          ))}
        </ul>

        <h2 id="final-title" className="final__title">
          Stop guessing. Start observing.
        </h2>

        <div className="final__actions">
          <a className="btn btn--light btn--lg" href="/signup">
            Create your free account
          </a>
          <a className="text-link" href="/signin">
            Sign in
          </a>
        </div>
      </div>

      <footer className="final__footer">
        <a
          className="wordmark"
          href="#hero"
          aria-label="AstroGaze home"
          onClick={(event) => {
            event.preventDefault();
            scrollToSection("hero");
          }}
        >
          <StarGlyph className="wordmark__star" size={11} />
          <span>AstroGaze</span>
        </a>

        <nav className="footer__links" aria-label="Footer">
          <a href="#workflow">Product</a>
          <a href="#final">Resources</a>
          <a href="/privacy">Privacy</a>
          <a href="/terms">Terms</a>
        </nav>

        <MilkyWayToggle />

        <span className="footer__copy">© 2026 AstroGaze</span>
      </footer>
    </section>
  );
}
