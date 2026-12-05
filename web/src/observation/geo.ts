import type { Feature, FeatureCollection, Polygon } from "geojson";

const EARTH_RADIUS_KM = 6371.0088;
const toRad = (degrees: number) => (degrees * Math.PI) / 180;
const toDeg = (radians: number) => (radians * 180) / Math.PI;

export type LngLatPoint = { lng: number; lat: number };

/** Geodesic destination from a start point along a bearing. */
export function destinationPoint(
  center: LngLatPoint,
  distanceKm: number,
  bearingDeg: number
): LngLatPoint {
  const angular = distanceKm / EARTH_RADIUS_KM;
  const bearing = toRad(bearingDeg);
  const lat1 = toRad(center.lat);
  const lng1 = toRad(center.lng);
  const lat2 = Math.asin(
    Math.sin(lat1) * Math.cos(angular) +
      Math.cos(lat1) * Math.sin(angular) * Math.cos(bearing)
  );
  const lng2 =
    lng1 +
    Math.atan2(
      Math.sin(bearing) * Math.sin(angular) * Math.cos(lat1),
      Math.cos(angular) - Math.sin(lat1) * Math.sin(lat2)
    );
  return {
    lat: toDeg(lat2),
    lng: ((toDeg(lng2) + 540) % 360) - 180,
  };
}

/** Haversine distance in kilometres. */
export function distanceKm(a: LngLatPoint, b: LngLatPoint): number {
  const dLat = toRad(b.lat - a.lat);
  const dLng = toRad(b.lng - a.lng);
  const lat1 = toRad(a.lat);
  const lat2 = toRad(b.lat);
  const h =
    Math.sin(dLat / 2) ** 2 +
    Math.cos(lat1) * Math.cos(lat2) * Math.sin(dLng / 2) ** 2;
  return 2 * EARTH_RADIUS_KM * Math.asin(Math.sqrt(h));
}

export function bearingDeg(a: LngLatPoint, b: LngLatPoint): number {
  const lat1 = toRad(a.lat);
  const lat2 = toRad(b.lat);
  const dLng = toRad(b.lng - a.lng);
  const y = Math.sin(dLng) * Math.cos(lat2);
  const x =
    Math.cos(lat1) * Math.sin(lat2) -
    Math.sin(lat1) * Math.cos(lat2) * Math.cos(dLng);
  return (toDeg(Math.atan2(y, x)) + 360) % 360;
}

/** Closed geodesic polygon approximating a circle of `radiusKm`. */
export function circleCoordinates(
  center: LngLatPoint,
  radiusKm: number,
  points = 128
): [number, number][] {
  const ring: [number, number][] = [];
  for (let index = 0; index <= points; index += 1) {
    const bearing = (index / points) * 360;
    const point = destinationPoint(center, radiusKm, bearing);
    ring.push([point.lng, point.lat]);
  }
  return ring;
}

export function circleFeature(
  center: LngLatPoint,
  radiusKm: number,
  properties: Record<string, string | number>
): Feature<Polygon> {
  return {
    type: "Feature",
    properties,
    geometry: {
      type: "Polygon",
      coordinates: [circleCoordinates(center, radiusKm)],
    },
  };
}

export function circleCollection(
  features: Feature<Polygon>[]
): FeatureCollection<Polygon> {
  return { type: "FeatureCollection", features };
}

export function formatCoords(lng: number, lat: number): string {
  return `${lat.toFixed(4)}, ${lng.toFixed(4)}`;
}
