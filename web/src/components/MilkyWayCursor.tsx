import { useEffect, useRef, useState } from "react";
import "./milkyway.css";
import {
  announce,
  setEnabled,
  useMilkyWayAnnouncement,
  useMilkyWayEnabled,
} from "../effects/milkyWayPreference";

const TRAIL_SPACING_PX = 15;
const MAX_STREAKS = 12;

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
  const layerRef = useRef<HTMLDivElement>(null);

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
    const layer = layerRef.current;
    if (!enabled || blocked || !layer) return;

    let previous: { x: number; y: number } | undefined;
    let leftwardDistance = 0;

    const resetPointer = () => {
      previous = undefined;
      leftwardDistance = 0;
    };

    const onPointerMove = (event: PointerEvent) => {
      if (
        event.pointerType === "touch" ||
        document.hidden ||
        isInteractiveTarget(event.target)
      ) {
        resetPointer();
        return;
      }

      const point = { x: event.clientX, y: event.clientY };
      const from = previous;
      previous = point;
      if (!from || point.x >= from.x) {
        leftwardDistance = 0;
        return;
      }

      const dx = from.x - point.x;
      const dy = from.y - point.y;
      leftwardDistance += dx;
      if (leftwardDistance < TRAIL_SPACING_PX) return;
      leftwardDistance %= TRAIL_SPACING_PX;

      const streak = document.createElement("span");
      const angle = Math.atan2(dy, dx);
      streak.className = "milkyway-streak";
      streak.style.transform = `translate3d(${point.x}px, ${point.y}px, 0) rotate(${angle}rad) translate(5px, -50%)`;
      streak.addEventListener("animationend", () => streak.remove(), { once: true });

      if (layer.childElementCount >= MAX_STREAKS) {
        layer.firstElementChild?.remove();
      }
      layer.append(streak);
    };

    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key !== "Escape" || !layer.firstElementChild) return;
      setEnabled(false);
      announce("Visual effects off");
    };

    window.addEventListener("pointermove", onPointerMove, { passive: true });
    window.addEventListener("blur", resetPointer);
    document.documentElement.addEventListener("pointerleave", resetPointer);
    window.addEventListener("keydown", onKeyDown);

    return () => {
      window.removeEventListener("pointermove", onPointerMove);
      window.removeEventListener("blur", resetPointer);
      document.documentElement.removeEventListener("pointerleave", resetPointer);
      window.removeEventListener("keydown", onKeyDown);
      layer.replaceChildren();
    };
  }, [enabled, blocked]);

  if (!enabled || blocked) return null;

  return <div className="milkyway-layer" ref={layerRef} aria-hidden="true" />;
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
