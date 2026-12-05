import { useEffect, useRef, type RefObject } from "react";
import MoonCanvas from "../scene/MoonCanvas";
import { planetQa } from "../scene/sceneState";
import Rockets from "./Rockets";

type SceneStageProps = {
  reducedMotion: boolean;
  overlayRef: RefObject<HTMLDivElement | null>;
  dimRef: RefObject<HTMLDivElement | null>;
};

function QaPlanetProbe() {
  const probe = useRef<HTMLDivElement>(null);

  useEffect(() => {
    let frame = 0;

    const tick = () => {
      const node = probe.current;
      if (node) {
        node.style.width = `${planetQa.width}px`;
        node.style.height = `${planetQa.height}px`;
        node.style.transform = `translate3d(${planetQa.x}px, ${planetQa.y}px, 0)`;
        node.dataset.diameterVmin = planetQa.diameterVmin.toFixed(4);
      }
      frame = requestAnimationFrame(tick);
    };

    tick();
    return () => cancelAnimationFrame(frame);
  }, []);

  return <div className="qa-planet-probe" data-qa-planet ref={probe} />;
}

export default function SceneStage({
  reducedMotion,
  overlayRef,
  dimRef,
}: SceneStageProps) {
  const qaMode =
    typeof window !== "undefined" &&
    new URLSearchParams(window.location.search).has("qa");

  return (
    <div className="scene-layer" aria-hidden="true">
      <MoonCanvas />
      <div className="scene-vignette" />
      <div className="planet-dim" ref={dimRef} />
      <Rockets reducedMotion={reducedMotion} />
      <div className="red-overlay" ref={overlayRef} />
      {qaMode ? <QaPlanetProbe /> : null}
    </div>
  );
}
