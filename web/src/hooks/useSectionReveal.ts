import { useEffect, type RefObject } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";

gsap.registerPlugin(ScrollTrigger);

/**
 * Scroll-linked fade/slide for section content. Animates only opacity and
 * transform, so it never changes layout.
 */
export function useSectionReveal(
  ref: RefObject<HTMLElement | null>,
  reducedMotion: boolean
): void {
  useEffect(() => {
    const element = ref.current;
    if (!element) return;

    if (reducedMotion) {
      gsap.set(element, { autoAlpha: 1, y: 0 });
      return;
    }

    const section = element.closest("section") ?? element;

    const context = gsap.context(() => {
      const timeline = gsap.timeline({
        scrollTrigger: {
          trigger: section,
          start: "top 94%",
          end: "bottom 6%",
          scrub: 0.8,
          invalidateOnRefresh: true,
        },
      });

      timeline
        .fromTo(
          element,
          { autoAlpha: 0, y: 24 },
          { autoAlpha: 1, y: 0, duration: 0.8, ease: "power1.out" }
        )
        .to(element, { y: 0, duration: 0.75 })
        .to(element, { autoAlpha: 0, y: -24, duration: 0.9, ease: "power1.in" });
    }, element);

    return () => context.revert();
  }, [ref, reducedMotion]);
}
