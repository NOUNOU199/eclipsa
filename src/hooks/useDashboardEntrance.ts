import { useEffect, useRef } from "react";
import gsap from "gsap";
import { useReducedMotion } from "./useReducedMotion";

export function useDashboardEntrance(active: boolean) {
  const scope = useRef<HTMLDivElement>(null);
  const reducedMotion = useReducedMotion();

  useEffect(() => {
    if (!active || reducedMotion) return;
    const element = scope.current;
    if (!element) return;

    const context = gsap.context(() => {
      gsap.fromTo(
        "[data-anim='sidebar']",
        { x: -22, opacity: 0 },
        { x: 0, opacity: 1, duration: 0.55, ease: "power2.out" }
      );
      gsap.fromTo(
        "[data-anim='header']",
        { y: 10, opacity: 0 },
        { y: 0, opacity: 1, duration: 0.5, delay: 0.05, ease: "power2.out" }
      );
      gsap.fromTo(
        "[data-anim='reveal']",
        { y: 18, opacity: 0 },
        {
          y: 0,
          opacity: 1,
          duration: 0.55,
          stagger: 0.07,
          delay: 0.12,
          ease: "power2.out",
          clearProps: "transform",
        }
      );
    }, element);

    return () => context.revert();
  }, [active, reducedMotion]);

  return scope;
}
