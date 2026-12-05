import { useEffect, useRef } from "react";
import gsap from "gsap";
import { useReducedMotion } from "./useReducedMotion";

/**
 * One coordinated, short entrance timeline for dashboard routes. Structural
 * elements (sidebar/header) lead, the featured card follows, then secondary
 * widgets and feed rows stagger in. Only opacity/transform are animated and
 * inline transform is cleared afterwards so hover interactions stay clean.
 */
export function useDashboardEntrance(active: boolean) {
  const scope = useRef<HTMLDivElement>(null);
  const reducedMotion = useReducedMotion();

  useEffect(() => {
    if (!active) return;
    const element = scope.current;
    if (!element) return;

    if (reducedMotion) {
      gsap.set(
        "[data-anim='sidebar'], [data-anim='header'], [data-anim='resume'], [data-anim='reveal'], [data-anim='feed-row']",
        { clearProps: "all", autoAlpha: 1, x: 0, y: 0 }
      );
      return;
    }

    const context = gsap.context(() => {
      const timeline = gsap.timeline({
        defaults: { ease: "power2.out" },
      });

      timeline
        .fromTo(
          "[data-anim='sidebar']",
          { x: -18, autoAlpha: 0 },
          { x: 0, autoAlpha: 1, duration: 0.45 },
          0
        )
        .fromTo(
          "[data-anim='header']",
          { y: 10, autoAlpha: 0 },
          { y: 0, autoAlpha: 1, duration: 0.5 },
          0.05
        )
        .fromTo(
          "[data-anim='resume']",
          { y: 22, autoAlpha: 0 },
          { y: 0, autoAlpha: 1, duration: 0.7, clearProps: "transform" },
          0.08
        )
        .fromTo(
          "[data-anim='reveal']",
          { y: 16, autoAlpha: 0 },
          {
            y: 0,
            autoAlpha: 1,
            duration: 0.55,
            stagger: 0.07,
            clearProps: "transform",
          },
          0.16
        )
        .fromTo(
          "[data-anim='feed-row']",
          { y: 10, autoAlpha: 0 },
          {
            y: 0,
            autoAlpha: 1,
            duration: 0.45,
            stagger: 0.045,
            clearProps: "transform",
          },
          0.3
        );
    }, element);

    return () => context.revert();
  }, [active, reducedMotion]);

  return scope;
}
