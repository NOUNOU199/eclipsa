import { useMemo, type CSSProperties } from "react";

function seeded(seed: number) {
  let value = seed;
  return () => {
    value = (value * 16807) % 2147483647;
    return (value - 1) / 2147483646;
  };
}

export function ObservationBackdrop() {
  const stars = useMemo(() => {
    const random = seeded(42);
    return Array.from({ length: 110 }, (_, index) => {
      const size = index % 17 === 0 ? 2.4 : index % 5 === 0 ? 1.6 : 1;
      return {
        id: index,
        x: random() * 100,
        y: random() * 100,
        size,
        opacity: 0.18 + random() * 0.22,
        delay: random() * 12,
      };
    });
  }, []);

  return (
    <div className="obs-backdrop" aria-hidden="true">
      <div className="obs-backdrop__glow" />
      <div className="obs-backdrop__stars obs-backdrop__stars--slow">
        {stars.slice(0, 60).map((star) => (
          <span
            key={star.id}
            style={
              {
                left: `${star.x}%`,
                top: `${star.y}%`,
                width: `${star.size}px`,
                height: `${star.size}px`,
                opacity: star.opacity,
                animationDelay: `${star.delay}s`,
              } as CSSProperties
            }
          />
        ))}
      </div>
      <div className="obs-backdrop__stars obs-backdrop__stars--slower">
        {stars.slice(60).map((star) => (
          <span
            key={star.id}
            style={
              {
                left: `${star.x}%`,
                top: `${star.y}%`,
                width: `${star.size}px`,
                height: `${star.size}px`,
                opacity: star.opacity * 0.8,
                animationDelay: `${star.delay}s`,
              } as CSSProperties
            }
          />
        ))}
      </div>
      <div className="obs-backdrop__moon" aria-hidden="true">
        <img src="/textures/moon_color_2k.webp" alt="" loading="lazy" />
      </div>
    </div>
  );
}
