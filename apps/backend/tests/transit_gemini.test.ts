import { afterAll, beforeAll, describe, expect, test } from 'bun:test';
import { z } from 'zod';
import { createDbConnection } from '../src/db/client';
import { transitCorridors } from '../src/db/schema';
import { seedDatabase } from '../src/db/seed/run';
import { ResilientCache } from '../src/lib/cache';
import { GeminiClient } from '../src/lib/gemini';
import { CurrencyService } from '../src/modules/currency/service';
import { TransitService } from '../src/modules/transit/service';

const TEST_DB_URL = 'postgres://diazardian@localhost:5432/nitikara_test';

describe('GeminiClient & TransitService OSM fallback', () => {
  const { client, db } = createDbConnection(TEST_DB_URL);

  beforeAll(async () => {
    await db.delete(transitCorridors);
    await seedDatabase(db);
  });

  afterAll(async () => {
    await client.end();
  });

  test('GeminiClient validates structured JSON response and returns null on malformed output', async () => {
    const schema = z.object({ reply: z.string(), score: z.number() });

    const okClient = new GeminiClient('fake-key', 'gemini-2.5-flash', (async () =>
      new Response(
        JSON.stringify({
          candidates: [{ content: { parts: [{ text: JSON.stringify({ reply: 'Hi', score: 9 }) }] } }],
        }),
        { status: 200 },
      )) as unknown as typeof fetch);

    const parsed = await okClient.generateJson({
      systemInstruction: 'sys',
      userPrompt: 'usr',
      schema,
    });
    expect(parsed).toEqual({ reply: 'Hi', score: 9 });

    const badClient = new GeminiClient('fake-key', 'gemini-2.5-flash', (async () =>
      new Response(
        JSON.stringify({
          candidates: [{ content: { parts: [{ text: 'not json' }] } }],
        }),
        { status: 200 },
      )) as unknown as typeof fetch);

    const failed = await badClient.generateJson({
      systemInstruction: 'sys',
      userPrompt: 'usr',
      schema,
    });
    expect(failed).toBeNull();

    // Retries fallback model when preferred model hits 503 UNAVAILABLE
    const calledUrls: string[] = [];
    const fallbackClient = new GeminiClient('fake-key', 'gemini-3.5-flash', (async (
      input: RequestInfo | URL,
    ) => {
      const url = String(input);
      calledUrls.push(url);
      if (url.includes('gemini-3.5-flash')) {
        return new Response(JSON.stringify({ error: { code: 503 } }), { status: 503 });
      }
      return new Response(
        JSON.stringify({
          candidates: [
            { content: { parts: [{ text: JSON.stringify({ reply: 'Fallback OK', score: 10 }) }] } },
          ],
        }),
        { status: 200 },
      );
    }) as unknown as typeof fetch);

    const recovered = await fallbackClient.generateJson({
      systemInstruction: 'sys',
      userPrompt: 'usr',
      schema,
    });
    expect(recovered).toEqual({ reply: 'Fallback OK', score: 10 });
    expect(calledUrls.some((u) => u.includes('gemini-3.5-flash'))).toBe(true);
    expect(calledUrls.some((u) => u.includes('gemini-3.5-flash-lite'))).toBe(true);
  });

  test('TransitService builds OSM station guide when corridor is outside curated list', async () => {
    const cache = new ResilientCache();
    const mockFetch = (async (input: RequestInfo | URL) => {
      const url = String(input);
      if (url.includes('overpass-api')) {
        return new Response(
          JSON.stringify({
            elements: [
              { lat: 35.69, lon: 139.7, tags: { 'name:en': 'Shinjuku Station', operator: 'JR East' } },
            ],
          }),
          { status: 200 },
        );
      }
      return new Response(JSON.stringify({ rates: { IDR: 105 } }), { status: 200 });
    }) as unknown as typeof fetch;

    const currencySvc = new CurrencyService(db, cache, mockFetch);
    const transitSvc = new TransitService(
      db,
      cache,
      currencySvc,
      new GeminiClient('', 'gemini-2.5-flash', mockFetch),
      mockFetch,
    );

    const guide = await transitSvc.decodeTransitRoute({
      originLat: 35.6909,
      originLng: 139.7003,
      originName: 'Shinjuku Hotel',
      destLat: 35.6702,
      destLng: 139.7027,
      destName: 'Meiji Shrine',
      homeCurrency: 'IDR',
      preference: 'fewest_transfers',
    });

    expect(guide.decoderMode).toBe('osm_station_guide');
    expect(guide.steps.length).toBe(3);
    expect(guide.steps[1].lineName).toContain('Shinjuku Station');
  });
});
