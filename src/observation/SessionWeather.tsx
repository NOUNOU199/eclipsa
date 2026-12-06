import { useEffect, useState } from "react";
import { LocateFixed } from "lucide-react";

type Coordinates = { lat: number; lng: number };
type Weather = {
  time: number;
  cloud_cover: number | null;
  temperature_2m: number | null;
  wind_speed_10m: number | null;
};

const REFRESH_MS = 5 * 60_000;

export function SessionWeather({
  location,
  locationLabel,
}: {
  location?: Coordinates;
  locationLabel?: string;
}) {
  const [gps, setGps] = useState<Coordinates>();
  const [locating, setLocating] = useState(false);
  const [locationError, setLocationError] = useState("");
  const [weather, setWeather] = useState<Weather>();
  const [failed, setFailed] = useState(false);
  const [retry, setRetry] = useState(0);
  const lat = gps?.lat ?? location?.lat;
  const lng = gps?.lng ?? location?.lng;

  useEffect(() => {
    if (lat === undefined || lng === undefined) return;
    const controller = new AbortController();
    const params = new URLSearchParams({
      latitude: lat.toFixed(3),
      longitude: lng.toFixed(3),
      current: "temperature_2m,cloud_cover,wind_speed_10m",
      timeformat: "unixtime",
    });

    async function refresh() {
      try {
        const response = await fetch(`https://api.open-meteo.com/v1/forecast?${params}`, { signal: controller.signal });
        if (!response.ok) throw new Error("Weather unavailable");
        const { current } = await response.json() as { current?: Weather };
        if (!current || !Number.isFinite(current.time)) throw new Error("Weather unavailable");
        if (!controller.signal.aborted) {
          setWeather(current);
          setFailed(false);
        }
      } catch {
        if (!controller.signal.aborted) setFailed(true);
      }
    }

    setWeather(undefined);
    setFailed(false);
    void refresh();
    const timer = window.setInterval(() => {
      if (!document.hidden) void refresh();
    }, REFRESH_MS);
    return () => {
      window.clearInterval(timer);
      controller.abort();
    };
  }, [lat, lng, retry]);

  function locate() {
    setLocationError("");
    setLocating(true);
    navigator.geolocation.getCurrentPosition(
      ({ coords }) => {
        setGps({ lat: coords.latitude, lng: coords.longitude });
        setLocating(false);
      },
      () => {
        setLocationError("Could not get your position. Check location permissions and try again.");
        setLocating(false);
      },
      { timeout: 10000 },
    );
  }

  const values = [
    ["Cloud cover", weather?.cloud_cover, "%"],
    ["Temperature", weather?.temperature_2m, "°C"],
    ["Wind", weather?.wind_speed_10m, " km/h"],
  ] as const;

  return (
    <section className="obs-session__panel" aria-labelledby="session-weather">
      <h2 id="session-weather">Current weather</h2>
      <p className="obs-session__muted">
        {gps ? "Near your current position" : locationLabel ?? "Use your position to get a local estimate."}
      </p>
      {weather ? (
        <>
          <dl className="obs-session__readings">
            {values.map(([label, value, unit]) => (
              <div key={label}><dt>{label}</dt><dd>{typeof value === "number" ? `${Math.round(value)}${unit}` : "—"}</dd></div>
            ))}
          </dl>
          <p className="obs-session__muted">
            {failed ? "Last available estimate" : "Model estimate"} from{" "}
            <a href="https://open-meteo.com/">Open-Meteo</a> ·{" "}
            <time dateTime={new Date(weather.time * 1000).toISOString()}>
              {new Date(weather.time * 1000).toLocaleTimeString(undefined, { hour: "2-digit", minute: "2-digit" })}
            </time>
            {" "}device time
          </p>
        </>
      ) : lat !== undefined && !failed ? <p role="status">Getting conditions…</p> : null}
      {failed ? (
        <p role="status">Weather is temporarily unavailable.{" "}
          <button type="button" className="obs-text-button" onClick={() => setRetry((value) => value + 1)}>Try again</button>
        </p>
      ) : null}
      {!gps && navigator.geolocation ? (
        <button type="button" className="obs-btn obs-btn--ghost obs-btn--sm" disabled={locating} onClick={locate}>
          <LocateFixed size={15} /> {locating ? "Finding your position…" : "Use my location"}
        </button>
      ) : null}
      {locationError ? <p role="status">{locationError}</p> : null}
    </section>
  );
}
