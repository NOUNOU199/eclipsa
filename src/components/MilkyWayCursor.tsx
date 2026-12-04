import {
  useEffect,
  useMemo,
  useRef,
  useState,
  type CSSProperties,
} from "react";
import "./milkyway.css";
import {
  announce,
  getEnabled,
  setEnabled,
  useMilkyWayAnnouncement,
  useMilkyWayEnabled,
} from "../effects/milkyWayPreference";

const MAX_OPACITY = 0.38;
const ON_THRESHOLD = 0.3;
const OFF_THRESHOLD = 0.4;
const FADE_IN_MS = 1200;
const FADE_OUT_MS = 1500;
const FAST_FADE_OUT_MS = 400;
const ENTER_DELAY_MS = 250;
const MAX_PARALLAX_PX = 8;
const MAX_POINTER_SPEED = 3000;
const TWINKLE_MIN_SECONDS = 4;
const TOUCH_MAX_OPACITY = 0.15;
const TOUCH_DRIFT_SECONDS = 60;
const TOUCH_DRIFT_PX = 12;
const AUTO_OFF_FRAME_LIMIT_MS = 24;
const AUTO_OFF_SAMPLE_FRAMES = 60;
const SCROLL_SUPPRESS_MS = 350;
const FAST_SCROLL_PX_PER_S = 1800;

let autoOffForSession = false;

type Star = {
  id: number;
  x: number;
  y: number;
  size: number;
  cycle: number;
  delay: number;
};

function createStars(): Star[] {
  const random = (seed: number) => {
    let value = seed;
    return () => {
      value = (value * 16807) % 2147483647;
      return (value - 1) / 2147483646;
    };
  };
  const next = random(23);
  return Array.from({ length: 84 }, (_, index) => ({
    id: index,
    x: next() * 100,
    y: next() * 100,
    size: index % 13 === 0 ? 2 : index % 5 === 0 ? 1.5 : 1,
    cycle: TWINKLE_MIN_SECONDS + next() * 6,
    delay: next() * 10,
  }));
}

function safetyBlocked(): boolean {
  if (typeof window === "undefined") return true;
  if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return true;
  if (window.matchMedia("(prefers-contrast: more)").matches) return true;
  if (window.matchMedia("(forced-colors: active)").matches) return true;
  if (window.matchMedia("(prefers-reduced-data: reduce)").matches) return true;
  const connection = (
    navigator as Navigator & {
      connection?: { saveData?: boolean };
    }
  ).connection;
  return Boolean(connection?.saveData);
}

const INTERACTIVE_SELECTOR =
  "a, button, input, textarea, select, label, header, nav, [role='button'], [role='dialog'], .navbar, .milkyway-toggle";

function isInteractiveTarget(target: EventTarget | null): boolean {
  return (
    target instanceof Element &&
    Boolean(target.closest(INTERACTIVE_SELECTOR))
  );
}

export function MilkyWayCursor() {
  const enabled = useMilkyWayEnabled();
  const [blocked, setBlocked] = useState(safetyBlocked);
  const [autoOff, setAutoOff] = useState(autoOffForSession);
  const stars = useMemo(() => createStars(), []);
  const layerRef = useRef<HTMLDivElement>(null);
  const bandRef = useRef<HTMLDivElement>(null);
  const scrimRef = useRef<HTMLDivElement>(null);
  const visibleRef = useRef(false);

  useEffect(() => {
    if (typeof window === "undefined") return;
    const queries = [
      window.matchMedia("(prefers-reduced-motion: reduce)"),
      window.matchMedia("(prefers-contrast: more)"),
      window.matchMedia("(forced-colors: active)"),
      window.matchMedia("(prefers-reduced-data: reduce)"),
    ];
    const onChange = () => setBlocked(safetyBlocked());
    queries.forEach((query) => query.addEventListener("change", onChange));
    const connection = (
      navigator as Navigator & {
        connection?: {
          addEventListener?: (type: string, listener: () => void) => void;
          removeEventListener?: (type: string, listener: () => void) => void;
        };
      }
    ).connection;
    connection?.addEventListener?.("change", onChange);
    return () => {
      queries.forEach((query) => query.removeEventListener("change", onChange));
      connection?.removeEventListener?.("change", onChange);
    };
  }, []);

  useEffect(() => {
    if (!enabled || blocked || autoOff) return;
    const layer = layerRef.current;
    const band = bandRef.current;
    const scrim = scrimRef.current;
    if (!layer || !band || !scrim) return;

    const touch = window.matchMedia("(pointer: coarse)").matches;
    const reduceMotion = window.matchMedia(
      "(prefers-reduced-motion: reduce)"
    ).matches;
    if (reduceMotion) return;

    let frame = 0;
    let running = true;
    let paused = false;
    let zoneOn = false;
    let enterTimer = 0;
    let suppressUntil = 0;
    let interactive = false;
    let current = 0;
    let lastFrame = performance.now();
    let lastPointerTime = lastFrame;
    let lastPointerX = 0;
    let lastPointerY = 0;
    let pointerX = 0.5;
    let pointerY = 0.5;
    let lastScrollY = window.scrollY;
    let lastScrollTime = lastFrame;
    let sampleFrames = 0;
    let sampleTotal = 0;
    let lastOpacity = -1;
    let autoOffTimer = 0;
    let lastX = 0;
    let lastY = 0;

    const maxOpacity = touch ? TOUCH_MAX_OPACITY : MAX_OPACITY;

    const setVisible = (next: boolean) => {
      visibleRef.current = next;
      layer.style.display = next ? "block" : "none";
    };

    setVisible(true);

    const scheduleStopAfterFade = () => {
      autoOffForSession = true;
      setAutoOff(true);
    };

    const draw = (now: number) => {
      if (!running || paused) return;
      const dt = now - lastFrame;
      lastFrame = now;

      if (dt > 0) {
        sampleFrames += 1;
        sampleTotal += dt;
        if (sampleFrames >= AUTO_OFF_SAMPLE_FRAMES) {
          const average = sampleTotal / sampleFrames;
          sampleFrames = 0;
          sampleTotal = 0;
          if (average > AUTO_OFF_FRAME_LIMIT_MS) {
            band.style.transition = "opacity 400ms linear";
            band.style.opacity = "0";
            scrim.style.transition = "opacity 400ms linear";
            scrim.style.opacity = "0";
            running = false;
            autoOffTimer = window.setTimeout(scheduleStopAfterFade, 420);
            return;
          }
        }
      }

      const suppressed =
        interactive || now < suppressUntil || document.hidden;
      const target = suppressed ? 0 : zoneOn ? maxOpacity : 0;
      const transitionMs =
        target > current
          ? FADE_IN_MS
          : suppressed
            ? FAST_FADE_OUT_MS
            : FADE_OUT_MS;
      const eased = 1 - Math.exp(-Math.max(dt, 1) / (transitionMs / 3));
      current += (target - current) * eased;
      if (Math.abs(target - current) < 0.002) current = target;

      if (Math.abs(current - lastOpacity) > 0.004) {
        lastOpacity = current;
        band.style.opacity = current.toFixed(3);
        scrim.style.opacity = Math.min(
          1,
          current / Math.max(maxOpacity, 0.001)
        ).toFixed(3);
      }

      if (!touch) {
        const parallaxX = (0.5 - pointerX) * MAX_PARALLAX_PX * 0.6;
        const parallaxY = (pointerY - 0.5) * MAX_PARALLAX_PX;
        const magnitude = Math.hypot(parallaxX, parallaxY);
        const scale =
          magnitude > MAX_PARALLAX_PX ? MAX_PARALLAX_PX / magnitude : 1;
        const x = parallaxX * scale;
        const y = parallaxY * scale;
        if (Math.abs(x - lastX) > 0.05 || Math.abs(y - lastY) > 0.05) {
          lastX = x;
          lastY = y;
          band.style.transform = `translate3d(${x.toFixed(2)}px, ${y.toFixed(
            2
          )}px, 0)`;
        }
      } else {
        const angle = ((now / 1000) % TOUCH_DRIFT_SECONDS) / TOUCH_DRIFT_SECONDS;
        const radius = (Math.PI * 2 * angle) % (Math.PI * 2);
        const x = Math.cos(radius) * TOUCH_DRIFT_PX;
        const y = Math.sin(radius) * TOUCH_DRIFT_PX * 0.5;
        if (Math.abs(x - lastX) > 0.05 || Math.abs(y - lastY) > 0.05) {
          lastX = x;
          lastY = y;
          band.style.transform = `translate3d(${x.toFixed(2)}px, ${y.toFixed(
            2
          )}px, 0)`;
        }
      }
      frame = window.requestAnimationFrame(draw);
    };

    const onPointerMove = (event: PointerEvent) => {
      if (touch) return;
      const now = performance.now();
      const elapsed = Math.max(1, now - lastPointerTime) / 1000;
      const dx = event.clientX - lastPointerX;
      const dy = event.clientY - lastPointerY;
      const speed = Math.hypot(dx, dy) / elapsed;
      lastPointerTime = now;
      lastPointerX = event.clientX;
      lastPointerY = event.clientY;
      if (speed > MAX_POINTER_SPEED) return;

      interactive = isInteractiveTarget(event.target);
      pointerX = event.clientX / Math.max(1, window.innerWidth);
      pointerY = event.clientY / Math.max(1, window.innerHeight);

      if (pointerX < ON_THRESHOLD) {
        if (!zoneOn && !enterTimer) {
          enterTimer = window.setTimeout(() => {
            enterTimer = 0;
            zoneOn = true;
          }, ENTER_DELAY_MS);
        }
      } else if (pointerX > OFF_THRESHOLD) {
        zoneOn = false;
        if (enterTimer) {
          window.clearTimeout(enterTimer);
          enterTimer = 0;
        }
      }
    };

    const onScroll = () => {
      const now = performance.now();
      const distance = Math.abs(window.scrollY - lastScrollY);
      const elapsed = Math.max(1, now - lastScrollTime) / 1000;
      if (distance / elapsed > FAST_SCROLL_PX_PER_S) {
        suppressUntil = now + SCROLL_SUPPRESS_MS;
      }
      lastScrollY = window.scrollY;
      lastScrollTime = now;
    };

    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key !== "Escape" || !visibleRef.current) return;
      if (!getEnabled()) return;
      setEnabled(false);
      announce("Visual effects off");
    };

    const pause = () => {
      if (paused) return;
      paused = true;
      window.cancelAnimationFrame(frame);
      current = 0;
      band.style.opacity = "0";
      scrim.style.opacity = "0";
      setVisible(false);
    };

    const resume = () => {
      if (!paused) return;
      if (document.hidden || !document.hasFocus()) return;
      paused = false;
      lastFrame = performance.now();
      sampleFrames = 0;
      sampleTotal = 0;
      setVisible(true);
      frame = window.requestAnimationFrame(draw);
    };

    const onVisibility = () => {
      if (document.hidden) pause();
      else resume();
    };
    const onFocus = () => resume();
    const onBlur = () => pause();

    window.addEventListener("pointermove", onPointerMove, { passive: true });
    window.addEventListener("scroll", onScroll, { passive: true });
    window.addEventListener("keydown", onKeyDown);
    document.addEventListener("visibilitychange", onVisibility);
    window.addEventListener("focus", onFocus);
    window.addEventListener("blur", onBlur);

    frame = window.requestAnimationFrame(draw);

    return () => {
      running = false;
      window.cancelAnimationFrame(frame);
      if (enterTimer) window.clearTimeout(enterTimer);
      if (autoOffTimer) window.clearTimeout(autoOffTimer);
      window.removeEventListener("pointermove", onPointerMove);
      window.removeEventListener("scroll", onScroll);
      window.removeEventListener("keydown", onKeyDown);
      document.removeEventListener("visibilitychange", onVisibility);
      window.removeEventListener("focus", onFocus);
      window.removeEventListener("blur", onBlur);
    };
  }, [enabled, blocked, autoOff]);

  if (!enabled || blocked || autoOff) return null;

  const starStyle = (star: Star): CSSProperties => ({
    left: `${star.x}%`,
    top: `${star.y}%`,
    width: `${star.size}px`,
    height: `${star.size}px`,
    animationDuration: `${star.cycle}s`,
    animationDelay: `-${star.delay}s`,
  });

  return (
    <div
      className="milkyway-layer"
      ref={layerRef}
      aria-hidden="true"
    >
      <div className="milkyway-band" ref={bandRef}>
        <div className="milkyway-band__nebula" />
        <div className="milkyway-band__sparkle">
          {stars.map((star) => (
            <span key={star.id} className="milkyway-star" style={starStyle(star)} />
          ))}
        </div>
      </div>
      <div className="milkyway-scrim" ref={scrimRef} />
    </div>
  );
}

export function MilkyWayToggle({ className = "" }: { className?: string }) {
  const enabled = useMilkyWayEnabled();

  const handleClick = () => {
    const next = !enabled;
    setEnabled(next);
    announce(next ? "Visual effects on" : "Visual effects off");
  };

  return (
    <button
      type="button"
      className={`milkyway-toggle ${className}`.trim()}
      aria-pressed={enabled}
      onClick={handleClick}
    >
      <span className="milkyway-toggle__dot" aria-hidden="true" />
      Effects: {enabled ? "On" : "Off"}
    </button>
  );
}

export function MilkyWayAnnouncer() {
  const message = useMilkyWayAnnouncement();
  return (
    <div className="visually-hidden" aria-live="polite">
      {message}
    </div>
  );
}
