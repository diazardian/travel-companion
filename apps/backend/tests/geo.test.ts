import { describe, expect, test } from 'bun:test';
import {
  currencyForCountry,
  haversineMeters,
  isOutsideHomeRegion,
  resolveKnownRegion,
} from '../src/lib/geo';

describe('Geo & Home Region helpers', () => {
  test('haversineMeters computes realistic distance between Kyoto and Tokyo', () => {
    const distance = haversineMeters(
      { lat: 35.0116, lng: 135.7681 },
      { lat: 35.6762, lng: 139.6503 },
    );
    expect(distance).toBeGreaterThan(350_000);
    expect(distance).toBeLessThan(400_000);
  });

  test('resolveKnownRegion identifies Kyoto and Jakarta accurately', () => {
    const kyoto = resolveKnownRegion({ lat: 35.0037, lng: 135.7756 });
    expect(kyoto?.countryCode).toBe('JP');
    expect(kyoto?.city).toBe('Kyoto');
    expect(kyoto?.currency).toBe('JPY');

    const jakarta = resolveKnownRegion({ lat: -6.21, lng: 106.84 });
    expect(jakarta?.countryCode).toBe('ID');
    expect(jakarta?.city).toBe('Jakarta');
  });

  test('isOutsideHomeRegion returns false inside Jakarta and true in Bali or Kyoto', () => {
    const insideHome = isOutsideHomeRegion({
      homeCountryCode: 'ID',
      homeCity: 'Jakarta',
      homeLat: -6.2088,
      homeLng: 106.8456,
      detectedCountryCode: 'ID',
      detectedCity: 'Jakarta',
      currentLat: -6.215,
      currentLng: 106.85,
    });
    expect(insideHome).toBe(false);

    const domesticTripBali = isOutsideHomeRegion({
      homeCountryCode: 'ID',
      homeCity: 'Jakarta',
      homeLat: -6.2088,
      homeLng: 106.8456,
      detectedCountryCode: 'ID',
      detectedCity: 'Bali',
      currentLat: -8.65,
      currentLng: 115.2167,
    });
    expect(domesticTripBali).toBe(true);

    const internationalKyoto = isOutsideHomeRegion({
      homeCountryCode: 'ID',
      homeCity: 'Jakarta',
      homeLat: -6.2088,
      homeLng: 106.8456,
      detectedCountryCode: 'JP',
      detectedCity: 'Kyoto',
      currentLat: 35.0116,
      currentLng: 135.7681,
    });
    expect(internationalKyoto).toBe(true);
  });

  test('currencyForCountry resolves major currencies', () => {
    expect(currencyForCountry('jp')).toBe('JPY');
    expect(currencyForCountry('SG')).toBe('SGD');
    expect(currencyForCountry('TH')).toBe('THB');
  });
});
