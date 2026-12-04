import { useRef } from "react";
import { useSectionReveal } from "../hooks/useSectionReveal";
import { useStaggerReveal } from "../hooks/useStaggerReveal";
import { usePhoneFloat } from "../hooks/usePhoneFloat";

const LINES = [
  "Works offline with cached sky positions",
  "Dew and wind advice for your gear",
  "One tap to record what you saw",
];

type LiveFieldProps = {
  reducedMotion: boolean;
};

export default function LiveField({ reducedMotion }: LiveFieldProps) {
  const contentRef = useRef<HTMLDivElement>(null);
  const phoneRef = useRef<HTMLDivElement>(null);
  const linesRef = useRef<HTMLDivElement>(null);
  useSectionReveal(contentRef, reducedMotion);
  useStaggerReveal(linesRef, reducedMotion, ".live__line", 0.1);
  usePhoneFloat(phoneRef, reducedMotion);

  return (
    <section
      id="live"
      className="section section--tall section--live"
      aria-labelledby="live-title"
    >
      <div className="section__inner" ref={contentRef}>
        <div className="live__inner">
          <div className="phone" aria-label="Live field screen preview" ref={phoneRef}>
            <div className="phone__screen">
              <div className="phone__status">
                <span>Live field</span>
                <span>Offline</span>
              </div>

              <p className="phone__eyebrow">Now</p>
              <p className="phone__now">Andromeda Galaxy</p>
              <div className="phone__meta">
                <span>Altitude 62 deg</span>
                <span>25 min left</span>
              </div>
              <div className="phone__progress">
                <span />
              </div>

              <div className="phone__rule" />

              <p className="phone__next-label">Next</p>
              <p className="phone__next">Pleiades</p>

              <div className="phone__buttons">
                <span className="phone__btn">Done</span>
                <span className="phone__btn">Skip</span>
                <span className="phone__btn">Blocked</span>
                <span className="phone__btn">Pause</span>
              </div>
            </div>
          </div>

          <div className="live__copy">
            <p className="section-eyebrow">Live field</p>
            <h2 id="live-title" className="section-heading">
              Your plan, running in the field
            </h2>
            <div className="live__lines" ref={linesRef}>
              {LINES.map((line) => (
                <p className="live__line" key={line}>
                  {line}
                </p>
              ))}
            </div>
          </div>
        </div>
      </div>
    </section>
  );
}
