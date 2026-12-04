import { useEffect, type RefObject } from "react";
import gsap from "gsap";
import { useReducedMotion } from "./useReducedMotion";

/**
 * Adds a restrained cursor parallax to the Resume Trip moon. The floating,
 * orbital and glow cycles are handled in CSS so they stay on the compositor and
 * automatically respect prefers-reduced-motion. Pointer tracking is disabled on
 * touch devices and when reduced motion is requested.
 */
export function useMoonAmbientMotion(
  cardRef: RefObject<HTMLElement | null>
): void {
  const reducedMotion = useReducedMotion();

  useEffect(() => {
    const card = cardRef.current;
    if (!card || reducedMotion) return;

    const visual = card.querySelector<HTMLElement>(".dash-resume__visual");
    if (!visual) return;

    const finePointer = window.matchMedia(
      "(hover: hover) and (pointer: fine)"
    ).matches;
    if (!finePointer) return;

    const xTo = gsap.quickTo(visual, "x", {
      duration: 0.6,
      ease: "power2.out",
    });
    const yTo = gsap.quickTo(visual, "y", {
      duration: 0.6,
      ease: "power2.out",
    });

    const onMove = (event: PointerEvent) => {
      const rect = card.getBoundingClientRect();
      const nx = (event.clientX - rect.left) / rect.width - 0.5;
      const ny = (event.clientY - rect.top) / rect.height - 0.5;
      xTo(nx * 9);
      yTo(ny * 6);
    };

    const onLeave = () => {
      xTo(0);
      yTo(0);
    };

    card.addEventListener("pointermove", onMove);
    card.addEventListener("pointerleave", onLeave);

    return () => {
      card.removeEventListener("pointermove", onMove);
      card.removeEventListener("pointerleave", onLeave);
      gsap.set(visual, { clearProps: "transform" });
    };
  }, [cardRef, reducedMotion]);
}
