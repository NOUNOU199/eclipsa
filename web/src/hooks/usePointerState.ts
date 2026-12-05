import { useEffect } from "react";
import { moonState } from "../scene/sceneState";

/**
 * Window-level pointer tracking. The canvas itself is pointer-events: none, so
 * all interaction is routed through this listener. Values are target values;
 * the render loop lerps them for smooth parallax and hover easing.
 */
export function usePointerState(reducedMotion: boolean): void {
  useEffect(() => {
    const reset = () => {
      moonState.hoverTarget = 0;
      moonState.pointerX = 0;
      moonState.pointerY = 0;
    };

    if (reducedMotion) {
      reset();
      return;
    }

    const onPointerMove = (event: PointerEvent) => {
      const x = (event.clientX / window.innerWidth) * 2 - 1;
      const y = -((event.clientY / window.innerHeight) * 2 - 1);
      moonState.pointerX = Math.max(-1, Math.min(1, x));
      moonState.pointerY = Math.max(-1, Math.min(1, y));
      moonState.hoverTarget = 1;
    };

    window.addEventListener("pointermove", onPointerMove, { passive: true });
    document.addEventListener("mouseleave", reset);
    window.addEventListener("blur", reset);

    return () => {
      window.removeEventListener("pointermove", onPointerMove);
      document.removeEventListener("mouseleave", reset);
      window.removeEventListener("blur", reset);
    };
  }, [reducedMotion]);
}
