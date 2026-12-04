import { useEffect, useRef } from "react";
import gsap from "gsap";

/**
 * Coordinated hero entrance. Runs once on mount, after the loading overlay has
 * begun to clear, and only animates transform/opacity. Reduced motion shows the
 * final state immediately.
 */
export function useHeroAnimation(reducedMotion: boolean) {
  const scope = useRef<HTMLDivElement>(null);

  useEffect(() => {
    const root = scope.current;
    if (!root) return;

    const context = gsap.context(() => {
      if (reducedMotion) {
        gsap.set(
          "[data-hero='label'], [data-hero='line'], [data-hero='sub'], [data-hero='cta']",
          { clearProps: "all", autoAlpha: 1, x: 0, y: 0 }
        );
        return;
      }

      const timeline = gsap.timeline({
        delay: 0.55,
        defaults: { ease: "power3.out" },
      });

      timeline
        .from("[data-hero='label']", {
          y: 14,
          autoAlpha: 0,
          duration: 0.6,
        })
        .from(
          "[data-hero='line']",
          {
            y: 28,
            autoAlpha: 0,
            duration: 0.9,
            stagger: 0.12,
            ease: "expo.out",
          },
          0.12
        )
        .from(
          "[data-hero='sub']",
          { y: 18, autoAlpha: 0, duration: 0.7 },
          0.5
        )
        .from(
          "[data-hero='cta']",
          { y: 14, autoAlpha: 0, duration: 0.6, stagger: 0.1 },
          0.68
        );
    }, root);

    return () => context.revert();
  }, [reducedMotion]);

  return scope;
}
