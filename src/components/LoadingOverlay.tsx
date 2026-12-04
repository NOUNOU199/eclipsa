// oxlint-disable react/set-state-in-effect
import { useEffect, useState } from "react";
import { useProgress } from "@react-three/drei";
import StarGlyph from "./StarGlyph";
import { useWebGLSupport } from "../hooks/useWebGLSupport";

type LoadingOverlayProps = {
  reducedMotion: boolean;
};

export default function LoadingOverlay({ reducedMotion }: LoadingOverlayProps) {
  const { active, progress } = useProgress();
  const webgl = useWebGLSupport();
  const [ready, setReady] = useState(false);
  const [hidden, setHidden] = useState(false);

  useEffect(() => {
    if (!webgl) setReady(true);
  }, [webgl]);

  useEffect(() => {
    if (!active && progress >= 100) {
      setReady(true);
    }
  }, [active, progress]);

  useEffect(() => {
    const timer = window.setTimeout(
      () => setReady(true),
      reducedMotion ? 600 : 3000
    );
    return () => window.clearTimeout(timer);
  }, [reducedMotion]);

  useEffect(() => {
    if (!ready) return;
    const timer = window.setTimeout(() => setHidden(true), 900);
    return () => window.clearTimeout(timer);
  }, [ready]);

  return (
    <div
      className={`loading${ready ? " is-done" : ""}${hidden ? " is-hidden" : ""}`}
      aria-hidden="true"
    >
      <div className="loading__inner">
        <span className="loading__wordmark">
          <StarGlyph size={12} />
          AstroGaze
        </span>
        <div className="loading__track">
          <span
            className="loading__fill"
            style={{ width: `${Math.max(progress, 4)}%` }}
          />
        </div>
      </div>
    </div>
  );
}
