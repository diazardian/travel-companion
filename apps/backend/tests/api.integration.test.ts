import { afterAll, beforeAll, describe, expect, test } from 'bun:test';
import { createApp } from '../src/app';
import { createDbConnection } from '../src/db/client';
import {
  aiMessages,
  budgetStays,
  exchangeRates,
  expenses,
  localRules,
  stayAnchors,
  transitCorridors,
  trips,
  users,
} from '../src/db/schema';
import { seedDatabase } from '../src/db/seed/run';
import { ResilientCache } from '../src/lib/cache';

const TEST_DB_URL = 'postgres://diazardian@localhost:5432/nitikara_test';

describe('Nitikara API Integration Flow', () => {
  const { client, db } = createDbConnection(TEST_DB_URL);
  const cache = new ResilientCache();

  const mockFetch = (async (input: RequestInfo | URL) => {
    const url = String(input);
    if (url.includes('frankfurter') || url.includes('open.er-api')) {
      return new Response(JSON.stringify({ rates: { IDR: 105.5, JPY: 0.00947 } }), {
        status: 200,
      });
    }
    return new Response(JSON.stringify({ elements: [] }), { status: 200 });
  }) as unknown as typeof fetch;

  const app = createApp({
    db,
    cache,
    fetchImpl: mockFetch,
    geminiApiKey: '',
    verifyGoogleToken: async (idToken: string) => {
      if (idToken !== 'valid-google-token') {
        throw new Error('Invalid token');
      }
      return {
        sub: 'google-sub-12345',
        email: 'google.traveler@gmail.com',
        emailVerified: true,
        name: 'Google Traveler',
        picture: 'https://example.com/avatar.jpg',
      };
    },
  });

  beforeAll(async () => {
    await db.delete(aiMessages);
    await db.delete(expenses);
    await db.delete(stayAnchors);
    await db.delete(trips);
    await db.delete(users);
    await db.delete(exchangeRates);
    await db.delete(localRules);
    await db.delete(budgetStays);
    await db.delete(transitCorridors);
    await seedDatabase(db);
  });

  afterAll(async () => {
    await cache.close();
    await client.end();
  });

  test('complete traveler journey: auth -> geo rules -> stay anchor -> budget stays -> transit -> finance -> AI companion', async () => {
    // 1. Register traveler from Jakarta (IDR)
    const regRes = await app.request('/api/v1/auth/register', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        email: 'diaz@nitikara.dev',
        password: 'password123',
        fullName: 'Diaz Traveler',
        homeCountryCode: 'ID',
        homeCity: 'Jakarta',
        homeLat: -6.2088,
        homeLng: 106.8456,
        homeCurrency: 'IDR',
        preferredLang: 'id',
      }),
    });
    expect(regRes.status).toBe(201);
    const { token } = (await regRes.json()) as { token: string };
    expect(token).toBeString();

    // 2. Geo-check while inside home city (Jakarta) -> should suppress foreign alerts
    const homeRulesRes = await app.request('/api/v1/rules/check?lat=-6.2088&lng=106.8456', {
      headers: { Authorization: `Bearer ${token}` },
    });
    expect(homeRulesRes.status).toBe(200);
    const homeRulesBody = (await homeRulesRes.json()) as {
      isOutsideHome: boolean;
      rules: unknown[];
    };
    expect(homeRulesBody.isOutsideHome).toBe(false);
    expect(homeRulesBody.rules.length).toBe(0);

    // 3. Geo-check upon arriving in Kyoto -> triggers verified rules with URLs
    const kyotoRulesRes = await app.request('/api/v1/rules/check?lat=35.0037&lng=135.7756', {
      headers: { Authorization: `Bearer ${token}` },
    });
    expect(kyotoRulesRes.status).toBe(200);
    const kyotoRulesBody = (await kyotoRulesRes.json()) as {
      isOutsideHome: boolean;
      detected: { countryCode: string; city: string };
      rules: Array<{ title: string; sources: Array<{ url: string }> }>;
    };
    expect(kyotoRulesBody.isOutsideHome).toBe(true);
    expect(kyotoRulesBody.detected.countryCode).toBe('JP');
    expect(kyotoRulesBody.rules.length).toBeGreaterThanOrEqual(2);
    expect(kyotoRulesBody.rules[0].sources[0].url).toContain('https://');

    // 4. Create active Kyoto trip with Homestay Anchor
    const tripRes = await app.request('/api/v1/trips', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${token}`,
      },
      body: JSON.stringify({
        title: 'Autumn in Kansai',
        destinationCountryCode: 'JP',
        destinationCity: 'Kyoto',
        localCurrency: 'JPY',
        startDate: new Date().toISOString(),
        endDate: new Date(Date.now() + 6 * 86_400_000).toISOString(),
        totalBudgetHome: 12_000_000,
        stayAnchor: {
          name: 'Kamo River Pocket Homestay',
          stayType: 'homestay',
          nightlyPriceLocal: 5400,
          lat: 34.9965,
          lng: 135.7689,
        },
      }),
    });
    expect(tripRes.status).toBe(201);
    const { trip } = (await tripRes.json()) as { trip: { id: string } };

    // 5. Search budget stays near Kyoto Stay Anchor
    const staysRes = await app.request(
      '/api/v1/stays/budget?countryCode=JP&anchorLat=34.9965&anchorLng=135.7689&homeCurrency=IDR',
    );
    expect(staysRes.status).toBe(200);
    const staysBody = (await staysRes.json()) as {
      stays: Array<{ name: string; nightlyPriceHome: number; distanceFromAnchorMeters: number }>;
    };
    expect(staysBody.stays.length).toBeGreaterThanOrEqual(3);
    expect(staysBody.stays[0].name).toBe('Kamo River Pocket Homestay');
    expect(staysBody.stays[0].distanceFromAnchorMeters).toBe(0);
    expect(staysBody.stays[0].nightlyPriceHome).toBeGreaterThan(500_000);

    // 6. Decode JR Kyoto -> Fushimi Inari route
    const transitRes = await app.request('/api/v1/transit/decode', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        originLat: 34.9858,
        originLng: 135.7588,
        originName: 'Kyoto Station',
        destLat: 34.9671,
        destLng: 135.7727,
        destName: 'Inari Station',
        homeCurrency: 'IDR',
      }),
    });
    expect(transitRes.status).toBe(200);
    const transitBody = (await transitRes.json()) as {
      guide: { decoderMode: string; steps: Array<{ trainTypeWarning?: string }> };
    };
    expect(transitBody.guide.decoderMode).toBe('curated_corridor');
    expect(transitBody.guide.steps[0].trainTypeWarning).toContain('Miyakoji Rapid');

    // 7. Log expense & inspect financial summary
    const expRes = await app.request('/api/v1/finance/expenses', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${token}`,
      },
      body: JSON.stringify({
        tripId: trip.id,
        category: 'food',
        title: 'Ramen Nishiki Market',
        amountLocal: 1200,
      }),
    });
    expect(expRes.status).toBe(201);

    const summaryRes = await app.request(`/api/v1/finance/summary/${trip.id}`, {
      headers: { Authorization: `Bearer ${token}` },
    });
    expect(summaryRes.status).toBe(200);
    const summaryBody = (await summaryRes.json()) as {
      summary: { totalSpentLocal: number; safeDailyBudgetLocal: number };
    };
    expect(summaryBody.summary.totalSpentLocal).toBe(1200);
    expect(summaryBody.summary.safeDailyBudgetLocal).toBeGreaterThan(10_000);

    // 8. Chat with Nitikara AI Companion (grounded with Stay Anchor & rules)
    const aiRes = await app.request('/api/v1/companion/chat', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${token}`,
      },
      body: JSON.stringify({
        message: 'Cari makan malam hemat dekat homestay saya',
        lat: 34.9965,
        lng: 135.7689,
        tripId: trip.id,
      }),
    });
    expect(aiRes.status).toBe(200);
    const aiBody = (await aiRes.json()) as {
      message: { content: string; actionCards: unknown[] };
    };
    expect(aiBody.message.content).toContain('Kamo River Pocket Homestay');
    expect(aiBody.message.actionCards.length).toBeGreaterThanOrEqual(2);
  });

  test('Google OAuth sign-in creates user, links sub, and rejects forged tokens', async () => {
    const badRes = await app.request('/api/v1/auth/google', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ idToken: 'forged-token-12345' }),
    });
    expect(badRes.status).toBe(401);

    const okRes = await app.request('/api/v1/auth/google', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        idToken: 'valid-google-token',
        homeCountryCode: 'ID',
        homeCity: 'Bandung',
        homeCurrency: 'IDR',
      }),
    });
    expect(okRes.status).toBe(201);
    const created = (await okRes.json()) as {
      token: string;
      user: { email: string; authProvider: string; homeCity: string };
    };
    expect(created.token).toBeString();
    expect(created.user.email).toBe('google.traveler@gmail.com');
    expect(created.user.authProvider).toBe('google');
    expect(created.user.homeCity).toBe('Bandung');

    const secondRes = await app.request('/api/v1/auth/google', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ idToken: 'valid-google-token' }),
    });
    expect(secondRes.status).toBe(200);
  });
});
