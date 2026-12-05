/**
 * Scope switches for the Describe-the-Observation page.
 * Extensions from specification section 10 live behind flags so scope can be
 * reduced without refactoring. The interactive map is CORE and is not flagged.
 */
export const FEATURE_CATALOGUE_AUTOCOMPLETE = true;
export const FEATURE_CATEGORY_FILTERS = true;
export const FEATURE_BEGINNER_GOALS = true;
export const FEATURE_MULTI_AREAS = true;
export const FEATURE_SUMMARY_PANEL = true;
export const FEATURE_DETAILED_TRANSPORT = true;

export const MIN_QUERY_LENGTH = 2;
export const SEARCH_DEBOUNCE_MS = 250;
export const AUTOCOMPLETE_LIMIT = 7;
export const BROWSE_PAGE_SIZE = 8;
export const MAX_PREFERRED_AREAS = 8;
export const AUTOSAVE_DEBOUNCE_MS = 800;
export const MAP_CAMERA_IDLE_MS = 4000;

export const UNKNOWN = "Unknown";

export const GEOCODER_ATTRIBUTION = "Geocoding © OpenStreetMap contributors";
export const MAP_ATTRIBUTION =
  '© <a href="https://openfreemap.org" target="_blank" rel="noreferrer">OpenFreeMap</a> © <a href="https://www.openstreetmap.org/copyright" target="_blank" rel="noreferrer">OpenStreetMap</a>';

export const MAP_STYLE_URL =
  "https://basemaps.cartocdn.com/gl/dark-matter-gl-style/style.json";

/** Approximate straight-line speed per mode, used only for the labelled travel ring. */
export const APPROX_AVERAGE_SPEED_KMH = {
  car: 70,
  walking: 4.5,
  other: 50,
} as const;
