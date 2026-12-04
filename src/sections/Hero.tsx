import { useRef } from "react";
import { useSectionReveal } from "../hooks/useSectionReveal";
import { scrollToSection } from "../hooks/useLenis";

type HeroProps = {
  reducedMotion: boolean;
};

export default function Hero({ reducedMotion }: HeroProps) {
  const contentRef = useRef<HTMLDivElement>(null);
  useSectionReveal(contentRef, reducedMotion);

  return (
    <section
      id="hero"
      className="section section--hero"
      aria-labelledby="hero-title"
    >
      <div className="section__inner" ref={contentRef}>
        <p className="hero__label">Stargazing trip planner</p>
        <h1 id="hero-title" className="hero__title">
          <span>The night is yours.</span>
          <span className="hero__title-muted">Plan every minute of it.</span>
        </h1>
        <p className="hero__sub">
          Describe your night, targets and gear. AstroGaze tests a complete
          observing schedule at every reachable dark-sky site, then guides you
          from the car to the eyepiece.
        </p>
        <div className="hero__actions">
          <a className="btn btn--light btn--lg" href="/signup">
            Get started
          </a>
          <a
            className="text-link"
            href="#compare"
            onClick={(event) => {
              event.preventDefault();
              scrollToSection("compare");
            }}
          >
            Check a site&apos;s darkness
            <span className="text-link__arrow" aria-hidden="true">
              →
            </span>
          </a>
        </div>
      </div>
      <div className="scroll-cue" aria-hidden="true">
        <span>Scroll</span>
        <span className="scroll-cue__line" />
      </div>
    </section>
  );
}
