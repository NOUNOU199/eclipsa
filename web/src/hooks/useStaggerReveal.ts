import { useEffect, type RefObject } from "react";
import gsap from "gsap";
import { ScrollTrigger } from "gsap/ScrollTrigger";

gsap.registerPlugin(ScrollTrigger);

/**
 * Staggered reveal for a group of children inside a container. Fires once when
 * the group enters the viewport and only animates opacity/transform.
 */
export function useStaggerReveal(
  ref: RefObject<HTMLElement | null>,
  reducedMotion: boolean,
  selector: string,
  stagger = 0.08
): void {
  useEffect(() => {
    const root = ref.current;
    if (!root) return;

    const items = root.querySelectorAll<HTMLElement>(selector);
    if (!items.length) return;

    if (reducedMotion) {
      gsap.set(items, { clearProps: "all", autoAlpha: 1, y: 0 });
      return;
    }

    const context = gsap.context(() => {
      // fromTo with explicit end values: gsap.from() reads the current style
      // as its end value, which is "hidden" if an earlier run (StrictMode
      // double-effect, refresh) left the items at their start state.
      gsap.fromTo(
        items,
        { autoAlpha: 0, y: 18 },
        {
          autoAlpha: 1,
          y: 0,
          duration: 0.6,
          ease: "power2.out",
          stagger,
          scrollTrigger: {
            trigger: root,
            start: "top 86%",
            once: true,
          },
        }
      );
    }, root);

    return () => context.revert();
  }, [ref, reducedMotion, selector, stagger]);
}
