export type PlaceResult = {
  id: string;
  label: string;
  lat: number;
  lng: number;
  timeZone: string;
  source: "local" | "remote";
};

/**
 * Local fallback dataset so the page works fully offline and in QA.
 * TODO: replace with a real geocoder; the public Nominatim path below is a
 * key-free starting point with a rate-limit guard and no secrets.
 */
const LOCAL_PLACES: PlaceResult[] = [
  { id: "algiers", label: "Algiers, Algeria", lat: 36.7538, lng: 3.0588, timeZone: "Africa/Algiers", source: "local" },
  { id: "chrea", label: "Chréa, Blida, Algeria", lat: 36.4266, lng: 2.876, timeZone: "Africa/Algiers", source: "local" },
  { id: "blida", label: "Blida, Algeria", lat: 36.4703, lng: 2.8277, timeZone: "Africa/Algiers", source: "local" },
  { id: "tipaza", label: "Tipaza, Algeria", lat: 36.5892, lng: 2.4475, timeZone: "Africa/Algiers", source: "local" },
  { id: "atlas", label: "Atlas Mountains, Morocco", lat: 31.0602, lng: -7.9175, timeZone: "Africa/Casablanca", source: "local" },
  { id: "tunis", label: "Tunis, Tunisia", lat: 36.8065, lng: 10.1815, timeZone: "Africa/Tunis", source: "local" },
  { id: "cairo", label: "Cairo, Egypt", lat: 30.0444, lng: 31.2357, timeZone: "Africa/Cairo", source: "local" },
  { id: "nairobi", label: "Nairobi, Kenya", lat: -1.2921, lng: 36.8219, timeZone: "Africa/Nairobi", source: "local" },
  { id: "cape-town", label: "Cape Town, South Africa", lat: -33.9249, lng: 18.4241, timeZone: "Africa/Johannesburg", source: "local" },
  { id: "paris", label: "Paris, France", lat: 48.8566, lng: 2.3522, timeZone: "Europe/Paris", source: "local" },
  { id: "london", label: "London, United Kingdom", lat: 51.5072, lng: -0.1276, timeZone: "Europe/London", source: "local" },
  { id: "berlin", label: "Berlin, Germany", lat: 52.52, lng: 13.405, timeZone: "Europe/Berlin", source: "local" },
  { id: "madrid", label: "Madrid, Spain", lat: 40.4168, lng: -3.7038, timeZone: "Europe/Madrid", source: "local" },
  { id: "reykjavik", label: "Reykjavík, Iceland", lat: 64.1466, lng: -21.9426, timeZone: "Atlantic/Reykjavik", source: "local" },
  { id: "new-york", label: "New York, United States", lat: 40.7128, lng: -74.006, timeZone: "America/New_York", source: "local" },
  { id: "denver", label: "Denver, United States", lat: 39.7392, lng: -104.9903, timeZone: "America/Denver", source: "local" },
  { id: "los-angeles", label: "Los Angeles, United States", lat: 34.0522, lng: -118.2437, timeZone: "America/Los_Angeles", source: "local" },
  { id: "santiago", label: "Santiago, Chile", lat: -33.4489, lng: -70.6693, timeZone: "America/Santiago", source: "local" },
  { id: "atacama", label: "Atacama Desert, Chile", lat: -23.8634, lng: -69.1328, timeZone: "America/Santiago", source: "local" },
  { id: "sydney", label: "Sydney, Australia", lat: -33.8688, lng: 151.2093, timeZone: "Australia/Sydney", source: "local" },
  { id: "auckland", label: "Auckland, New Zealand", lat: -36.8509, lng: 174.7645, timeZone: "Pacific/Auckland", source: "local" },
  { id: "tokyo", label: "Tokyo, Japan", lat: 35.6762, lng: 139.6503, timeZone: "Asia/Tokyo", source: "local" },
];

let lastRemoteCall = 0;
const REMOTE_GAP_MS = 1100;

function formatCoords(lat: number, lng: number): string {
  return `${lat.toFixed(4)}, ${lng.toFixed(4)}`;
}

export function coordinateLabel(lat: number, lng: number): string {
  return `Point at ${formatCoords(lat, lng)}`;
}

/** Approximate IANA zone for a coordinate using the nearest known place. */
export function approximateTimeZone(lat: number, lng: number): string {
  let best: PlaceResult | null = null;
  let bestDistance = Number.POSITIVE_INFINITY;
  for (const place of LOCAL_PLACES) {
    const dLat = place.lat - lat;
    const dLng = (place.lng - lng) * Math.cos((lat * Math.PI) / 180);
    const distance = Math.hypot(dLat, dLng);
    if (distance < bestDistance) {
      bestDistance = distance;
      best = place;
    }
  }
  return best && bestDistance < 12 ? best.timeZone : "UTC";
}

function normalizePlace(value: string): string {
  return value
    .normalize("NFD")
    .replace(/[\u0300-\u036f]/g, "")
    .toLowerCase()
    .trim();
}

function searchLocal(query: string): PlaceResult[] {
  const q = normalizePlace(query);
  if (!q) return [];
  return LOCAL_PLACES.filter((place) =>
    normalizePlace(place.label).includes(q)
  ).slice(0, 6);
}

async function fetchJson(url: string, signal?: AbortSignal): Promise<unknown> {
  const response = await fetch(url, {
    signal,
    headers: { Accept: "application/json" },
  });
  if (!response.ok) throw new Error(`Geocoder error ${response.status}`);
  return response.json();
}

export type GeocodingService = {
  search(query: string, signal?: AbortSignal): Promise<PlaceResult[]>;
  reverse(lat: number, lng: number, signal?: AbortSignal): Promise<PlaceResult>;
};

/**
 * TODO: replace the public Nominatim endpoint with a production geocoder.
 * Attribution is rendered next to the search fields and map.
 */
export const geocodingService: GeocodingService = {
  async search(query, signal) {
    const local = searchLocal(query);
    if (signal?.aborted) throw new DOMException("Aborted", "AbortError");
    return local;
  },

  async reverse(lat, lng, signal) {
    const now = Date.now();
    if (now - lastRemoteCall > REMOTE_GAP_MS) {
      lastRemoteCall = now;
      try {
        const data = (await fetchJson(
          `https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=${lat}&lon=${lng}`,
          signal
        )) as { display_name?: string };
        if (data?.display_name) {
          return {
            id: `remote-${lat}-${lng}`,
            label: data.display_name,
            lat,
            lng,
            timeZone: approximateTimeZone(lat, lng),
            source: "remote",
          };
        }
      } catch {
        /* fall back to coordinates */
      }
    }
    return {
      id: `coords-${lat}-${lng}`,
      label: coordinateLabel(lat, lng),
      lat,
      lng,
      timeZone: approximateTimeZone(lat, lng),
      source: "local",
    };
  },
};

export const localPlaces = LOCAL_PLACES;
