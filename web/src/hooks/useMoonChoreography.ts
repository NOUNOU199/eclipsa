import { useEffect, type RefObject } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";
import { SECTION_IDS } from "../components/sectionIds";
import {
  PLANET_KEYFRAMES,
  PLANET_KEYFRAME_OVERRIDES,
} from "../scene/choreography";
import { moonState } from "../scene/sceneState";

gsap.registerPlugin(ScrollTrigger);

function clamp(value: number, min: number, max: number): number {
  return Math.min(max, Math.max(min, value));
}

/**
 * One continuous scroll timeline for the page. Keyframe positions are derived
 * from the real section centres, so the planet stays aligned across desktop,
 * tablet, mobile and any content height changes.
 */
export function useMoonChoreography(
  rootRef: RefObject<HTMLElement | null>,
  overlayRef: RefObject<HTMLElement | null>,
  dimRef: RefObject<HTMLElement | null>,
  reducedMotion: boolean,
  compact: boolean
): void {
  useEffect(() => {
    const root = rootRef.current;
    if (!root) return;

    const overlay = overlayRef.current;
    const dim = dimRef.current;
    const frames = compact ? PLANET_KEYFRAMES.mobile : PLANET_KEYFRAMES.desktop;

    const syncVisuals = () => {
      if (overlay) overlay.style.opacity = String(moonState.redOverlay);
      if (dim) {
        dim.style.opacity = String(moonState.shadeOpacity);
        dim.style.setProperty("--dim-x", String(moonState.shadeX));
        dim.style.setProperty("--dim-y", String(moonState.shadeY));
      }
    };

    if (reducedMotion) {
      Object.assign(moonState, frames.hero);
      moonState.intro = 1;
      syncVisuals();
      return;
    }

    Object.assign(moonState, frames.hero);
    moonState.intro = 0;

    let context: gsap.Context | null = null;
    let resizeTimer = 0;
    let disposed = false;

    const build = () => {
      context?.revert();

      const maxScroll = Math.max(
        1,
        document.documentElement.scrollHeight - window.innerHeight
      );

      const positions = SECTION_IDS.map((id) => {
        const element = document.getElementById(id);
        if (!element) return 0;
        const rect = element.getBoundingClientRect();
        const sectionTop = rect.top + window.scrollY;
        const sectionCentre = sectionTop + rect.height * 0.5;
        return clamp(
          (sectionCentre - window.innerHeight * 0.5) / maxScroll,
          0,
          1
        );
      });

      positions[0] = 0;
      for (let index = 1; index < positions.length; index += 1) {
        if (positions[index] <= positions[index - 1]) {
          positions[index] = Math.min(1, positions[index - 1] + 0.04);
        }
      }
      SECTION_IDS.forEach((id, index) => {
        const override = PLANET_KEYFRAME_OVERRIDES[id];
        if (override !== undefined) positions[index] = override;
      });

      context = gsap.context(() => {
        const timeline = gsap.timeline({
          defaults: { ease: "none" },
          scrollTrigger: {
            trigger: root,
            start: "top top",
            end: "bottom bottom",
            scrub: 0.8,
            invalidateOnRefresh: false,
            onRefresh: syncVisuals,
          },
        });

        let previous = 0;
        for (let index = 1; index < SECTION_IDS.length; index += 1) {
          const target = positions[index];
          const duration = Math.max(0.04, target - previous);
          timeline.to(
            moonState,
            {
              ...frames[SECTION_IDS[index]],
              duration,
              ease: "power2.inOut",
              onUpdate: syncVisuals,
            },
            previous
          );
          previous = target;
        }

        if (previous < 1) {
          timeline.to(
            moonState,
            { ...frames.final, duration: 1 - previous },
            previous
          );
        }

        timeline.eventCallback("onUpdate", syncVisuals);
      }, root);
    };

    build();
    syncVisuals();

    const refreshId = window.setTimeout(() => {
      if (disposed) return;
      build();
      ScrollTrigger.refresh();
    }, 220);

    const onResize = () => {
      window.clearTimeout(resizeTimer);
      resizeTimer = window.setTimeout(() => {
        if (disposed) return;
        build();
        ScrollTrigger.refresh();
      }, 180);
    };

    window.addEventListener("resize", onResize);

    return () => {
      disposed = true;
      window.clearTimeout(refreshId);
      window.clearTimeout(resizeTimer);
      window.removeEventListener("resize", onResize);
      context?.revert();
    };
  }, [rootRef, overlayRef, dimRef, reducedMotion, compact]);
}
