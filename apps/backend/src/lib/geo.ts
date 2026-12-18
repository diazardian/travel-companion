const EARTH_RADIUS_METERS = 6_371_000;

export interface GeoPoint {
  lat: number;
  lng: number;
}

export interface RegionReference {
  countryCode: string;
  city: string;
  currency: string;
  lat: number;
  lng: number;
  radiusMeters: number;
}

/**
 * Curated country/city anchors used as deterministic fallback when offline
 * or when OSM Nominatim reverse-geocoding is unavailable.
 */
export const KNOWN_TRAVEL_REGIONS: RegionReference[] = [
  { countryCode: 'ID', city: 'Jakarta', currency: 'IDR', lat: -6.2088, lng: 106.8456, radiusMeters: 60000 },
  { countryCode: 'ID', city: 'Bali', currency: 'IDR', lat: -8.65, lng: 115.2167, radiusMeters: 90000 },
  { countryCode: 'JP', city: 'Tokyo', currency: 'JPY', lat: 35.6762, lng: 139.6503, radiusMeters: 65000 },
  { countryCode: 'JP', city: 'Kyoto', currency: 'JPY', lat: 35.0116, lng: 135.7681, radiusMeters: 45000 },
  { countryCode: 'JP', city: 'Osaka', currency: 'JPY', lat: 34.6937, lng: 135.5023, radiusMeters: 45000 },
  { countryCode: 'SG', city: 'Singapore', currency: 'SGD', lat: 1.3521, lng: 103.8198, radiusMeters: 35000 },
  { countryCode: 'TH', city: 'Bangkok', currency: 'THB', lat: 13.7563, lng: 100.5018, radiusMeters: 55000 },
  { countryCode: 'KR', city: 'Seoul', currency: 'KRW', lat: 37.5665, lng: 126.978, radiusMeters: 50000 },
  { countryCode: 'MY', city: 'Kuala Lumpur', currency: 'MYR', lat: 3.139, lng: 101.6869, radiusMeters: 45000 },
];

export function toRadians(degrees: number): number {
  return (degrees * Math.PI) / 180;
}

/**
 * Computes great-circle distance in meters using the Haversine formula.
 */
export function haversineMeters(a: GeoPoint, b: GeoPoint): number {
  const dLat = toRadians(b.lat - a.lat);
  const dLng = toRadians(b.lng - a.lng);
  const lat1 = toRadians(a.lat);
  const lat2 = toRadians(b.lat);

  const sinLat = Math.sin(dLat / 2);
  const sinLng = Math.sin(dLng / 2);
  const h = sinLat * sinLat + Math.cos(lat1) * Math.cos(lat2) * sinLng * sinLng;
  return 2 * EARTH_RADIUS_METERS * Math.asin(Math.min(1, Math.sqrt(h)));
}

export function currencyForCountry(countryCode: string): string {
  const normalized = countryCode.toUpperCase();
  const match = KNOWN_TRAVEL_REGIONS.find((r) => r.countryCode === normalized);
  if (match) return match.currency;
  const fallbackMap: Record<string, string> = {
    US: 'USD',
    GB: 'GBP',
    EU: 'EUR',
    FR: 'EUR',
    DE: 'EUR',
    IT: 'EUR',
    GR: 'EUR',
    AU: 'AUD',
    VN: 'VND',
  };
  return fallbackMap[normalized] ?? 'USD';
}

export function resolveKnownRegion(point: GeoPoint): RegionReference | null {
  let bestMatch: { region: RegionReference; distance: number } | null = null;
  for (const region of KNOWN_TRAVEL_REGIONS) {
    const distance = haversineMeters(point, region);
    if (distance <= region.radiusMeters) {
      if (!bestMatch || distance < bestMatch.distance) {
        bestMatch = { region, distance };
      }
    }
  }
  return bestMatch?.region ?? null;
}

/**
 * Checks whether a traveler is currently outside their registered home region.
 * Uses country mismatch first, then distance > 45 km from home city coordinates.
 */
export function isOutsideHomeRegion(params: {
  homeCountryCode: string;
  homeCity: string;
  homeLat: number;
  homeLng: number;
  detectedCountryCode: string;
  detectedCity: string;
  currentLat: number;
  currentLng: number;
}): boolean {
  if (params.homeCountryCode.toUpperCase() !== params.detectedCountryCode.toUpperCase()) {
    return true;
  }
  const sameCity =
    params.homeCity.trim().toLowerCase() === params.detectedCity.trim().toLowerCase();
  if (sameCity) {
    return false;
  }
  const distanceFromHome = haversineMeters(
    { lat: params.homeLat, lng: params.homeLng },
    { lat: params.currentLat, lng: params.currentLng },
  );
  return distanceFromHome > 45_000;
}
