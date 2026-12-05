import { useMemo, type CSSProperties } from "react";

function seeded(seed: number) {
  let value = seed;
  return () => {
    value = (value * 16807) % 2147483647;
    return (value - 1) / 2147483646;
  };
}

export default function DashStarfield() {
  const stars = useMemo(() => {
    const random = seeded(17);
    return Array.from({ length: 90 }, (_, index) => ({
      id: index,
      x: random() * 100,
      y: random() * 100,
      size: index % 19 === 0 ? 2.2 : index % 6 === 0 ? 1.5 : 1,
      opacity: 0.16 + random() * 0.22,
      delay: random() * 10,
    }));
  }, []);

  return (
    <div className="dash-starfield" aria-hidden="true">
      <div className="dash-starfield__glow" />
      {stars.map((star) => (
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
  );
}
