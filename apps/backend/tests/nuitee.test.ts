import { expect, test } from 'bun:test';
import type { Database } from '../src/db/client';
import { ResilientCache } from '../src/lib/cache';
import { signAuthToken } from '../src/lib/jwt';
import type { CurrencyService } from '../src/modules/currency/service';
import { NuiteeClient } from '../src/modules/discovery/nuitee';
import { createDiscoveryRoutes } from '../src/modules/discovery/routes';
import { createStaysRoutes } from '../src/modules/stays/routes';
import { StaysService } from '../src/modules/stays/service';

test('hotel discovery searches from the anchor and calculates nightly rates for the selected stay', async () => {
  const mockFetch = (async (input: URL, init?: RequestInit) => {
    const url = new URL(input);
    if (url.pathname.endsWith('/data/hotels')) {
      expect(url.searchParams.get('latitude')).toBe('48.85');
      expect(url.searchParams.get('longitude')).toBe('2.29');
      expect(url.searchParams.get('radius')).toBe('5000');
      return Response.json({ data: [
        { id: 'near', name: 'Near', latitude: 48.86, longitude: 2.30, country: 'fr', currency: 'EUR' },
        { id: 'far', name: 'Far', latitude: 49.85, longitude: 2.29, country: 'fr', currency: 'EUR' },
      ] });
    }
    expect(url.pathname).toBe('/v3.0/hotels/rates');
    expect(JSON.parse(String(init?.body))).toMatchObject({
      hotelIds: ['near'], occupancies: [{ adults: 2 }], currency: 'EUR', guestNationality: 'ID',
    });
    return Response.json({ data: [{ hotelId: 'near', roomTypes: [{
      rates: [{ retailRate: { total: [{ amount: 210, currency: 'EUR' }] } }],
    }] }] });
  }) as typeof fetch;
  const token = await signAuthToken({ sub: 'traveler', email: 'traveler@example.com' });
  const currency = { getLiveRate: async () => ({ rate: 16000 }) } as unknown as CurrencyService;
  const stays = new StaysService({} as Database, new ResilientCache(), currency, mockFetch,
    new NuiteeClient('test-key', mockFetch));
  const response = await createStaysRoutes(stays).request(
    '/budget?lat=0&lng=0&anchorLat=48.85&anchorLng=2.29&radius=5000&checkin=2030-01-01&checkout=2030-01-04&adults=2&guestNationality=ID',
    { headers: { Authorization: `Bearer ${token}` } },
  );
  expect(response.status).toBe(200);
  expect(await response.json()).toMatchObject({ count: 1, stays: [{
    id: 'nuitee-near', source: 'nuitee', nightlyPriceLocal: 70, nightlyPriceHome: 1120000, rating: null,
  }] });
});

test('discovery isolates Experiences access errors and sorts airport suggestions by distance', async () => {
  const mockFetch = (async (input: URL) => {
    const url = new URL(input);
    if (url.pathname.endsWith('/experiences/tours')) return new Response(null, { status: 403 });
    expect(url.pathname).toBe('/v3.0/data/flights/airports/');
    return Response.json({ data: [{ airports: [
      { iata: 'CDG', name: 'Charles de Gaulle', lat: 49.01, lon: 2.55 },
      { iata: 'ORY', name: 'Orly', lat: 48.72, lon: 2.37 },
    ] }] });
  }) as typeof fetch;
  const provider = new NuiteeClient('test-key', mockFetch);
  const app = createDiscoveryRoutes(provider, true);
  const disabledApp = createDiscoveryRoutes(provider);
  const token = await signAuthToken({ sub: 'traveler', email: 'traveler@example.com' });
  const auth = { headers: { Authorization: `Bearer ${token}` } };
  expect((await app.request('/airports?q=Paris')).status).toBe(401);
  expect((await disabledApp.request('/activities?lat=48.85&lng=2.29&currency=EUR', auth)).status).toBe(404);
  expect((await app.request('/activities?lat=48.85&lng=2.29&currency=EUR', auth)).status).toBe(503);
  const response = await app.request('/airports?q=Paris&lat=48.85&lng=2.29', auth);
  expect(await response.json()).toMatchObject({ airports: [{ code: 'ORY' }, { code: 'CDG' }] });
});

test('flight search reads journeys with fares and segment details', async () => {
  const mockFetch = (async (_input: URL, init?: RequestInit) => {
    expect(JSON.parse(String(init?.body))).toEqual({
      legs: [{ origin: 'CGK', destination: 'HND', date: '2030-01-01' }], adults: 2, currency: 'USD',
    });
    return Response.json({ data: [{ journeys: [{
      totalDuration: { minutes: 420 },
      segments: [{ originCode: 'CGK', destinationCode: 'HND', carrier: { marketingName: 'Airline' } }],
      offers: [{ pricing: { display: { total: 200, currency: 'USD' } } }],
    }] }] });
  }) as typeof fetch;
  const flights = await new NuiteeClient('test-key', mockFetch).flights({
    origin: 'CGK', destination: 'HND', date: '2030-01-01', adults: 2, currency: 'USD',
  });
  expect(flights).toMatchObject([{ price: 200, durationMinutes: 420, stops: 0 }]);
});
