export type RouteEstimate = {
  durationMinutes: number | null;
  distanceKm: number | null;
  source: "real" | "unknown";
};

/**
 * TODO: replace with a real routing provider for candidate-site comparison.
 * The describe page deliberately does NOT pretend to know drive times: the
 * map's travel ring is an explicitly-labelled straight-line approximation.
 */
export const routingService = {
  async estimate(): Promise<RouteEstimate> {
    return { durationMinutes: null, distanceKm: null, source: "unknown" };
  },
};
