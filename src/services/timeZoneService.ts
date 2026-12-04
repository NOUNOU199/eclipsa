import { approximateTimeZone } from "./geocodingService";

/**
 * TODO: replace with a proper offline time-zone polygon lookup (e.g. a
 * tz-lookup library or the geocoder's IANA zone when available).
 * Current implementation is an honest best-effort nearest-place estimate.
 */
export const timeZoneService = {
  lookup(lat: number, lng: number): string {
    return approximateTimeZone(lat, lng);
  },
  forPlace(place: { timeZone?: string; lat: number; lng: number }): string {
    return place.timeZone ?? approximateTimeZone(place.lat, place.lng);
  },
};
