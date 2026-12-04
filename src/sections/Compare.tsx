import { useRef } from "react";
import { useSectionReveal } from "../hooks/useSectionReveal";
import { useStaggerReveal } from "../hooks/useStaggerReveal";

type Risk = "low" | "medium" | "dew";

type Site = {
  name: string;
  departure: string;
  dark: string;
  targets: string;
  risk: string;
  riskLevel: Risk;
  best?: boolean;
};

const SITES: Site[] = [
  {
    name: "Tikjda",
    departure: "19:40",
    dark: "4.5 h dark",
    targets: "4 of 5 targets",
    risk: "Low risk",
    riskLevel: "low",
    best: true,
  },
  {
    name: "Chrea",
    departure: "20:10",
    dark: "3.8 h dark",
    targets: "4 of 5 targets",
    risk: "Medium risk",
    riskLevel: "medium",
  },
  {
    name: "Theniet El Had",
    departure: "19:55",
    dark: "3.2 h dark",
    targets: "3 of 5 targets",
    risk: "Dew risk",
    riskLevel: "dew",
  },
];

type CompareProps = {
  reducedMotion: boolean;
};

export default function Compare({ reducedMotion }: CompareProps) {
  const contentRef = useRef<HTMLDivElement>(null);
  const listRef = useRef<HTMLUListElement>(null);
  useSectionReveal(contentRef, reducedMotion);
  useStaggerReveal(listRef, reducedMotion, ".site-row", 0.1);

  return (
    <section
      id="compare"
      className="section section--tall section--compare"
      aria-labelledby="compare-title"
    >
      <div className="section__inner compare__inner" ref={contentRef}>
        <div className="compare__panel">
          <header className="compare__header">
            <p className="section-eyebrow">Compare</p>
            <h2 id="compare-title" className="section-heading">
              Compare real schedules, not just sky quality
            </h2>
            <p className="section-copy">
              Every site is tested with travel, setup, target height, local
              skyline, moonlight and weather before it is ranked.
            </p>
          </header>

          <ul className="compare__list" aria-label="Ranked sites" ref={listRef}>
            {SITES.map((site) => (
              <li
                className={`site-row${site.best ? " site-row--best" : ""}`}
                key={site.name}
              >
                <div className="site-identity">
                  <span className="site-name">
                    {site.name}
                    {site.best ? (
                      <span className="badge-best">Best fit</span>
                    ) : null}
                  </span>
                  <span className="site-meta">
                    <span
                      className={`risk-tag risk-tag--${site.riskLevel}`}
                    >
                      {site.risk}
                    </span>
                  </span>
                </div>

                <div className="site-metric">
                  <span className="metric-label">Depart</span>
                  <span className="metric-value">{site.departure}</span>
                </div>
                <div className="site-metric">
                  <span className="metric-label">Usable dark</span>
                  <span className="metric-value">{site.dark}</span>
                </div>
                <div className="site-metric">
                  <span className="metric-label">Targets</span>
                  <span className="metric-value">{site.targets}</span>
                </div>

                <div className="site-action">
                  <a
                    className="btn btn--ghost btn--sm"
                    href="/signup"
                    aria-label={`View the plan for ${site.name}`}
                  >
                    View plan
                  </a>
                </div>
              </li>
            ))}
          </ul>
        </div>
      </div>
    </section>
  );
}
