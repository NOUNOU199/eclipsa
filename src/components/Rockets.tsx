import { useEffect, useRef } from "react";
import { useDocumentVisibility } from "../hooks/useDocumentVisibility";

type RocketsProps = {
  reducedMotion: boolean;
};

type RocketSpec = {
  node: HTMLSpanElement;
  x: number;
  y: number;
  vx: number;
  vy: number;
  crossSeconds: number;
  direction: 1 | -1;
  depth: number;
  phase: number;
  wander: number;
};

const ROCKET_COUNT = 4;

export default function Rockets({ reducedMotion }: RocketsProps) {
  const container = useRef<HTMLDivElement>(null);
  const specs = useRef<RocketSpec[]>([]);
  const hidden = useDocumentVisibility();

  useEffect(() => {
    if (hidden) return;
    const layer = container.current;
    if (!layer) return;

    const nodes = Array.from(
      layer.querySelectorAll<HTMLSpanElement>("[data-rocket]")
    );

    if (specs.current.length !== nodes.length) {
      specs.current = nodes.map((node, index) => {
        const direction = Math.random() > 0.42 ? 1 : -1;
        const size = 4 + Math.random() * 4;
        node.style.setProperty("--rocket-size", `${size}px`);
        node.style.setProperty("--rocket-opacity", `${0.35 + Math.random() * 0.4}`);
        node.style.setProperty("--rocket-tail", `${42 + Math.random() * 64}px`);
        return {
          node,
          x:
            direction === 1
              ? -180 - Math.random() * window.innerWidth * 0.5
              : window.innerWidth + 180 + Math.random() * window.innerWidth * 0.5,
          y: window.innerHeight * (0.08 + Math.random() * 0.76),
          vx: 0,
          vy: 0,
          crossSeconds: 34 + index * 13 + Math.random() * 18,
          direction,
          depth: 0.45 + Math.random() * 0.65,
          phase: Math.random() * Math.PI * 2,
          wander: 4 + Math.random() * 8,
        };
      });
    }

    let frame = 0;
    let previous = performance.now();
    let previousScroll = window.scrollY;
    const speedFactor = reducedMotion ? 0.2 : 1;

    const tick = (now: number) => {
      const dt = Math.min(0.05, (now - previous) / 1000);
      previous = now;
      const width = window.innerWidth;
      const height = window.innerHeight;
      const scroll = window.scrollY;
      const scrollDelta = Math.max(-80, Math.min(80, scroll - previousScroll));
      previousScroll = scroll;

      for (const rocket of specs.current) {
        const speed =
          ((width + 360) / rocket.crossSeconds) * rocket.direction * speedFactor;
        rocket.vx = speed;
        rocket.vy = Math.sin(now * 0.00008 + rocket.phase) * 6 * speedFactor;

        rocket.x += rocket.vx * dt;
        rocket.y +=
          rocket.vy * dt +
          Math.sin(now * 0.00028 + rocket.phase) *
            rocket.wander *
            dt *
            speedFactor +
          scrollDelta * 0.05 * rocket.depth;

        if (rocket.direction === 1 && rocket.x > width + 220) {
          rocket.x = -220;
          rocket.y = height * (0.08 + Math.random() * 0.76);
        } else if (rocket.direction === -1 && rocket.x < -220) {
          rocket.x = width + 220;
          rocket.y = height * (0.08 + Math.random() * 0.76);
        }

        if (rocket.y < -220) rocket.y = height + 220;
        if (rocket.y > height + 220) rocket.y = -220;

        const angle = (Math.atan2(rocket.vy, rocket.vx) * 180) / Math.PI;
        rocket.node.style.transform = `translate3d(${rocket.x}px, ${rocket.y}px, 0) rotate(${angle}deg)`;
      }

      frame = requestAnimationFrame(tick);
    };

    frame = requestAnimationFrame(tick);

    return () => cancelAnimationFrame(frame);
  }, [hidden, reducedMotion]);

  return (
    <div className="rocket-layer" ref={container} aria-hidden="true">
      {Array.from({ length: ROCKET_COUNT }, (_, index) => (
        <span className="rocket" data-rocket key={index}>
          <span className="rocket__tail" />
          <span className="rocket__core" />
        </span>
      ))}
    </div>
  );
}
