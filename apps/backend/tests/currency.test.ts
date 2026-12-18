import { afterAll, beforeAll, describe, expect, test } from 'bun:test';
import { createDbConnection } from '../src/db/client';
import { exchangeRates } from '../src/db/schema';
import { ResilientCache } from '../src/lib/cache';
import { CurrencyService } from '../src/modules/currency/service';

const TEST_DB_URL = 'postgres://diazardian@localhost:5432/nitikara_test';

describe('CurrencyService live & offline fallback', () => {
  const { client, db } = createDbConnection(TEST_DB_URL);

  beforeAll(async () => {
    await db.delete(exchangeRates);
  });

  afterAll(async () => {
    await client.end();
  });

  test('fetches from provider, caches result, and falls back to DB when offline', async () => {
    const cache = new ResilientCache(); // memory-only in test mode
    let fetchCalls = 0;

    const mockFetch = (async () => {
      fetchCalls += 1;
      return new Response(JSON.stringify({ rates: { IDR: 106.42 } }), { status: 200 });
    }) as unknown as typeof fetch;

    const svc = new CurrencyService(db, cache, mockFetch);
    const first = await svc.getLiveRate('JPY', 'IDR');
    expect(first.rate).toBeCloseTo(106.42, 2);
    expect(first.isCached).toBe(false);
    expect(first.provider).toBe('frankfurter_ecb');
    expect(fetchCalls).toBe(1);

    const second = await svc.getLiveRate('JPY', 'IDR');
    expect(second.isCached).toBe(true);
    expect(fetchCalls).toBe(1);

    // Cold cache + network failure -> falls back to persisted DB rate
    const offlineCache = new ResilientCache();
    const failingFetch = (async () => {
      throw new Error('offline');
    }) as unknown as typeof fetch;

    const offlineSvc = new CurrencyService(db, offlineCache, failingFetch);
    const fallback = await offlineSvc.getLiveRate('JPY', 'IDR');
    expect(fallback.rate).toBeCloseTo(106.42, 2);
    expect(fallback.isStaleFallback).toBe(true);
  });
});
