import { afterAll, beforeAll, describe, expect, test } from 'bun:test';
import { eq } from 'drizzle-orm';
import { createApp } from '../src/app';
import { createDbConnection } from '../src/db/client';
import { users } from '../src/db/schema';
import { ResilientCache } from '../src/lib/cache';

const TEST_DB_URL = 'postgres://diazardian@localhost:5432/nitikara_test';

describe('Nitikara Revamp Features (Itinerary, Bookings, Multi-FX, Transit Polyline, TTS, Koinu)', () => {
  const { client, db } = createDbConnection(TEST_DB_URL);
  const cache = new ResilientCache();
  const mockFetch = (async (input: RequestInfo | URL) => {
    const url = String(input);
    if (url.includes('open.er-api.com')) {
      return new Response(
        JSON.stringify({
          rates: { IDR: 16200, USD: 1, SGD: 1.34, MYR: 4.45, JPY: 153.5, EUR: 0.93, THB: 34.5 },
        }),
        { status: 200 },
      );
    }
    if (url.includes('router.project-osrm.org')) {
      return new Response(
        JSON.stringify({
          routes: [
            {
              geometry: {
                coordinates: [
                  [103.8198, 1.3521],
                  [103.835, 1.32],
                  [103.8519, 1.2897],
                ],
              },
            },
          ],
        }),
        { status: 200 },
      );
    }
    return new Response(JSON.stringify({ elements: [] }), { status: 200 });
  }) as unknown as typeof fetch;

  const app = createApp({ db, cache, fetchImpl: mockFetch, geminiApiKey: '' });
  const email = `revamp-${Date.now()}@nitikara.test`;
  let token = '';
  let tripId = '';

  beforeAll(async () => {
    const res = await app.request('/api/v1/auth/register', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        email,
        password: 'password123',
        fullName: 'Revamp Tester',
        homeCountryCode: 'ID',
        homeCity: 'Jakarta',
        homeCurrency: 'IDR',
        preferredLang: 'en',
      }),
    });
    expect(res.status).toBe(201);
    const body = (await res.json()) as { token: string };
    token = body.token;

    const tripRes = await app.request('/api/v1/trips', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
      body: JSON.stringify({
        title: 'Singapore Weekend',
        destinationCountryCode: 'SG',
        destinationCity: 'Singapore',
        localCurrency: 'SGD',
        startDate: '2026-12-20T00:00:00.000Z',
        endDate: '2026-12-23T00:00:00.000Z',
        totalBudgetHome: 8000000,
        mode: 'planning',
      }),
    });
    expect(tripRes.status).toBe(201);
    tripId = ((await tripRes.json()) as { trip: { id: string } }).trip.id;
  });

  afterAll(async () => {
    await db.delete(users).where(eq(users.email, email));
    await client.end();
  });

  test('imports CSV itinerary, switches to travel mode, and uploads hotel booking as anchor', async () => {
    const tplRes = await app.request('/api/v1/trips/itinerary-template', {
      headers: { Authorization: `Bearer ${token}` },
    });
    expect(tplRes.status).toBe(200);

    const importRes = await app.request(`/api/v1/trips/${tripId}/itinerary/import`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
      body: JSON.stringify({
        format: 'csv',
        content: 'day,time,category,title,location,cost,notes\n1,10:00,flight,Arrive Changi,SIN,0,Terminal 1\n1,14:00,food,Hawker Lunch,Maxwell,8,Try Hainanese chicken rice',
      }),
    });
    expect(importRes.status).toBe(201);
    const imported = (await importRes.json()) as { importedCount: number };
    expect(imported.importedCount).toBe(2);

    const patchRes = await app.request(`/api/v1/trips/${tripId}`, {
      method: 'PATCH',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
      body: JSON.stringify({ mode: 'travel' }),
    });
    expect(patchRes.status).toBe(200);
    expect(((await patchRes.json()) as { trip: { mode: string } }).trip.mode).toBe('travel');

    const bookingRes = await app.request(`/api/v1/trips/${tripId}/bookings`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
      body: JSON.stringify({
        bookingType: 'hotel',
        title: 'Bugis Cozy Capsule',
        confirmationCode: 'BG8899',
        checkInDate: '2026-12-20',
        checkOutDate: '2026-12-23',
        address: 'Bugis Street, Singapore',
        lat: 1.3008,
        lng: 103.8559,
        priceLocal: 95,
        currencyLocal: 'SGD',
        isAnchor: true,
      }),
    });
    expect(bookingRes.status).toBe(201);
    const bJson = (await bookingRes.json()) as { primaryStay: { name: string } | null };
    expect(bJson.primaryStay?.name).toBe('Bugis Cozy Capsule');
  });

  test('returns multi-currency rates without JPY lock-in and transit OSRM routePoints', async () => {
    const ratesRes = await app.request('/api/v1/currency/rates?base=USD');
    expect(ratesRes.status).toBe(200);
    const ratesBody = (await ratesRes.json()) as { base: string; rates: Record<string, number> };
    expect(ratesBody.base).toBe('USD');
    expect(ratesBody.rates.IDR).toBe(16200);
    expect(ratesBody.rates.SGD).toBe(1.34);

    const transitRes = await app.request('/api/v1/transit/decode', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        originLat: 1.3521,
        originLng: 103.8198,
        originName: 'Bugis',
        destLat: 1.2897,
        destLng: 103.8519,
        destName: 'Marina Bay',
        homeCurrency: 'IDR',
        lang: 'en',
      }),
    });
    expect(transitRes.status).toBe(200);
    const tBody = (await transitRes.json()) as {
      guide: { routePoints: Array<{ lat: number; lng: number }>; waypoints: unknown[] };
    };
    expect(tBody.guide.routePoints.length).toBeGreaterThanOrEqual(2);
    expect(tBody.guide.waypoints.length).toBeGreaterThanOrEqual(2);
  });

  test('returns device_tts fallback and Koinu ledger status/preview', async () => {
    const ttsRes = await app.request('/api/v1/companion/tts', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${token}` },
      body: JSON.stringify({ text: 'Halo traveler!', lang: 'id' }),
    });
    expect(ttsRes.status).toBe(200);
    expect(((await ttsRes.json()) as { mode: string }).mode).toBe('device_tts');

    const koinuRes = await app.request('/api/v1/finance/koinu/status', {
      headers: { Authorization: `Bearer ${token}` },
    });
    expect(koinuRes.status).toBe(200);
    const kJson = (await koinuRes.json()) as { provider: string; connected: boolean };
    expect(kJson.provider).toBe('Koinu');
    expect(kJson.connected).toBe(false);
  });
});
