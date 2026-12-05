import { useEffect, useState } from "react";

export function useActiveSection(ids: readonly string[]): number {
  const [active, setActive] = useState(0);

  useEffect(() => {
    let frame = 0;

    const measure = () => {
      const marker = window.innerHeight * 0.42;
      let current = 0;

      for (let index = 0; index < ids.length; index += 1) {
        const element = document.getElementById(ids[index]);
        if (!element) continue;
        const rect = element.getBoundingClientRect();
        if (rect.top <= marker) {
          current = index;
        }
        if (rect.top <= marker && rect.bottom > marker) {
          current = index;
          break;
        }
      }

      setActive((previous) => (previous === current ? previous : current));
    };

    const onScroll = () => {
      cancelAnimationFrame(frame);
      frame = requestAnimationFrame(measure);
    };

    measure();
    window.addEventListener("scroll", onScroll, { passive: true });
    window.addEventListener("resize", onScroll);

    return () => {
      cancelAnimationFrame(frame);
      window.removeEventListener("scroll", onScroll);
      window.removeEventListener("resize", onScroll);
    };
  }, [ids]);

  return active;
}
