import { useEffect, type RefObject } from "react";
import gsap from "gsap";

/**
 * Gentle idle float for the live-field phone. The timeline pauses while the
 * phone is off-screen so it costs nothing during the rest of the page.
 */
export function usePhoneFloat(
  ref: RefObject<HTMLElement | null>,
  reducedMotion: boolean
): void {
  useEffect(() => {
    const element = ref.current;
    if (!element) return;

    if (reducedMotion) {
      gsap.set(element, { clearProps: "transform" });
      return;
    }

    const timeline = gsap.timeline({
      repeat: -1,
      yoyo: true,
      defaults: { ease: "sine.inOut", duration: 5.2 },
    });

    timeline
      .to(element, { y: -7, rotationY: 2.4, rotationZ: 0.5 })
      .pause();

    const observer = new IntersectionObserver(
      ([entry]) => {
        if (entry.isIntersecting) {
          timeline.play();
        } else {
          timeline.pause();
        }
      },
      { threshold: 0.15 }
    );

    observer.observe(element);

    return () => {
      observer.disconnect();
      timeline.kill();
      gsap.set(element, { clearProps: "transform" });
    };
  }, [ref, reducedMotion]);
}
