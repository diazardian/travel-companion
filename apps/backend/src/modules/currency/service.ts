import { and, eq } from 'drizzle-orm';
import type { Database } from '../../db/client';
import { exchangeRates } from '../../db/schema';
import { env } from '../../env';
import type { CacheClient } from '../../lib/cache';

export interface LiveRateResult {
  base: string;
  target: string;
  rate: number;
  provider: string;
  fetchedAt: string;
  isCached: boolean;
  isStaleFallback: boolean;
}

export interface MultiRatesResult {
  base: string;
  rates: Record<string, number>;
  provider: string;
  fetchedAt: string;
  isCached: boolean;
  isStaleFallback: boolean;
}

export const SUPPORTED_CURRENCIES = [
  'IDR', 'USD', 'SGD', 'MYR', 'JPY', 'THB', 'KRW', 'EUR',
  'GBP', 'AUD', 'VND', 'PHP', 'CNY', 'HKD', 'TWD', 'CHF',
  'CAD', 'NZD', 'AED', 'SAR', 'INR', 'TRY',
] as const;

/**
 * Last-resort offline baseline relative to 1 USD used ONLY when live internet
 * providers, Redis cache, and PostgreSQL persisted rates are all unavailable.
 */
const USD_BASELINE_RATES: Record<string, number> = {
  USD: 1,
  IDR: 16200,
  JPY: 153.5,
  SGD: 1.34,
  THB: 34.5,
  KRW: 1390,
  MYR: 4.45,
  EUR: 0.93,
  GBP: 0.79,
  AUD: 1.54,
  VND: 25400,
  PHP: 58.2,
  CNY: 7.25,
  HKD: 7.78,
  TWD: 32.4,
  CHF: 0.88,
  CAD: 1.40,
  NZD: 1.69,
  AED: 3.67,
  SAR: 3.75,
  INR: 84.5,
  TRY: 34.8,
};

export function computeBaselineRate(base: string, target: string): number | null {
  const b = USD_BASELINE_RATES[base.toUpperCase()];
  const t = USD_BASELINE_RATES[target.toUpperCase()];
  if (!b || !t) return null;
  return Number((t / b).toFixed(6));
}

export class CurrencyService {
  constructor(
    private readonly db: Database,
    private readonly cache: CacheClient,
    private readonly fetchImpl: typeof fetch = fetch,
  ) {}

  async getLiveRate(
    rawBase: string,
    rawTarget: string,
    options?: { forceRefresh?: boolean },
  ): Promise<LiveRateResult> {
    const base = rawBase.trim().toUpperCase();
    const target = rawTarget.trim().toUpperCase();

    if (base === target) {
      return {
        base,
        target,
        rate: 1,
        provider: 'identity',
        fetchedAt: new Date().toISOString(),
        isCached: false,
        isStaleFallback: false,
      };
    }

    const cacheKey = `fx:${base}:${target}`;
    if (!options?.forceRefresh) {
      const cached = await this.cache.getJson<LiveRateResult>(cacheKey);
      if (cached) {
        return { ...cached, isCached: true };
      }
    }

    const live = await this.fetchFromProviders(base, target);
    if (live) {
      await this.persistRate(base, target, live.rate, live.provider);
      await this.cache.setJson(cacheKey, live, 1800);
      return live;
    }

    const persisted = await this.db.query.exchangeRates.findFirst({
      where: and(
        eq(exchangeRates.baseCurrency, base),
        eq(exchangeRates.targetCurrency, target),
      ),
    });

    if (persisted) {
      return {
        base,
        target,
        rate: Number(persisted.rate),
        provider: persisted.provider,
        fetchedAt: persisted.fetchedAt.toISOString(),
        isCached: true,
        isStaleFallback: true,
      };
    }

    const baseline = computeBaselineRate(base, target);
    if (baseline !== null) {
      return {
        base,
        target,
        rate: baseline,
        provider: 'offline_baseline',
        fetchedAt: new Date().toISOString(),
        isCached: false,
        isStaleFallback: true,
      };
    }

    throw new Error(`Exchange rate unavailable for ${base}/${target}`);
  }

  async getMultiRates(
    rawBase: string,
    options?: { forceRefresh?: boolean },
  ): Promise<MultiRatesResult> {
    const base = rawBase.trim().toUpperCase();
    const cacheKey = `fx:multi:${base}`;

    if (!options?.forceRefresh) {
      const cached = await this.cache.getJson<MultiRatesResult>(cacheKey);
      if (cached) {
        return { ...cached, isCached: true };
      }
    }

    const fetched = await this.fetchAllFromProviders(base);
    if (fetched) {
      await this.cache.setJson(cacheKey, fetched, 1800);
      return fetched;
    }

    const fallbackRates: Record<string, number> = {};
    for (const code of SUPPORTED_CURRENCIES) {
      const val = code === base ? 1 : computeBaselineRate(base, code);
      if (val !== null) fallbackRates[code] = val;
    }
    return {
      base,
      rates: fallbackRates,
      provider: 'offline_baseline',
      fetchedAt: new Date().toISOString(),
      isCached: false,
      isStaleFallback: true,
    };
  }

  private async fetchAllFromProviders(base: string): Promise<MultiRatesResult | null> {
    // 1. Open ER-API (free, no key, 160+ currencies including IDR, VND, SAR, AED, MYR, THB, JPY)
    try {
      const url = `${env.EXCHANGE_RATE_FALLBACK_URL}/${encodeURIComponent(base)}`;
      const res = await this.fetchImpl(url, { signal: AbortSignal.timeout(4500) });
      if (res.ok) {
        const body = (await res.json()) as {
          result?: string;
          rates?: Record<string, number>;
          time_last_update_utc?: string;
        };
        if (body.rates && Object.keys(body.rates).length > 5) {
          const filtered: Record<string, number> = {};
          for (const code of SUPPORTED_CURRENCIES) {
            const val = body.rates[code];
            if (typeof val === 'number' && val > 0) filtered[code] = val;
          }
          return {
            base,
            rates: filtered,
            provider: 'open_er_api',
            fetchedAt: new Date().toISOString(),
            isCached: false,
            isStaleFallback: false,
          };
        }
      }
    } catch {
      // Fall through to CDN currency API.
    }

    // 2. Fawaz Ahmed free CDN Currency API (200+ currencies, zero key)
    try {
      const lower = base.toLowerCase();
      const url = `${env.EXCHANGE_RATE_CDN_URL}/${encodeURIComponent(lower)}.json`;
      const res = await this.fetchImpl(url, { signal: AbortSignal.timeout(4500) });
      if (res.ok) {
        const body = (await res.json()) as Record<string, unknown>;
        const map = body[lower] as Record<string, number> | undefined;
        if (map && typeof map === 'object') {
          const filtered: Record<string, number> = {};
          for (const code of SUPPORTED_CURRENCIES) {
            const val = map[code.toLowerCase()];
            if (typeof val === 'number' && val > 0) filtered[code] = val;
          }
          if (Object.keys(filtered).length > 5) {
            return {
              base,
              rates: filtered,
              provider: 'fawaz_currency_cdn',
              fetchedAt: new Date().toISOString(),
              isCached: false,
              isStaleFallback: false,
            };
          }
        }
      }
    } catch {
      // Fall through to Frankfurter.
    }

    // 3. Frankfurter ECB feed
    try {
      const url = `${env.EXCHANGE_RATE_API_URL}/latest?base=${encodeURIComponent(base)}`;
      const res = await this.fetchImpl(url, { signal: AbortSignal.timeout(4500) });
      if (res.ok) {
        const body = (await res.json()) as { rates?: Record<string, number> };
        if (body.rates && Object.keys(body.rates).length > 0) {
          return {
            base,
            rates: { [base]: 1, ...body.rates },
            provider: 'frankfurter_ecb',
            fetchedAt: new Date().toISOString(),
            isCached: false,
            isStaleFallback: false,
          };
        }
      }
    } catch {
      // Handled by caller fallback.
    }

    return null;
  }

  private async fetchFromProviders(base: string, target: string): Promise<LiveRateResult | null> {
    // 1. Primary: Open ER-API (broad global + SEA/Asia coverage, free, no API key)
    try {
      const url = `${env.EXCHANGE_RATE_FALLBACK_URL}/${encodeURIComponent(base)}`;
      const res = await this.fetchImpl(url, { signal: AbortSignal.timeout(4000) });
      if (res.ok) {
        const body = (await res.json()) as { rates?: Record<string, number> };
        const rate = body.rates?.[target];
        if (typeof rate === 'number' && rate > 0) {
          return {
            base,
            target,
            rate,
            provider: 'open_er_api',
            fetchedAt: new Date().toISOString(),
            isCached: false,
            isStaleFallback: false,
          };
        }
      }
    } catch {
      // Fall through to Frankfurter.
    }

    // 2. Secondary: Frankfurter (ECB open rates)
    try {
      const url = `${env.EXCHANGE_RATE_API_URL}/latest?base=${encodeURIComponent(base)}&symbols=${encodeURIComponent(target)}`;
      const res = await this.fetchImpl(url, { signal: AbortSignal.timeout(4000) });
      if (res.ok) {
        const body = (await res.json()) as { rates?: Record<string, number> };
        const rate = body.rates?.[target];
        if (typeof rate === 'number' && rate > 0) {
          return {
            base,
            target,
            rate,
            provider: 'frankfurter_ecb',
            fetchedAt: new Date().toISOString(),
            isCached: false,
            isStaleFallback: false,
          };
        }
      }
    } catch {
      // Fall through to CDN API.
    }

    // 3. Tertiary: Fawaz Ahmed CDN Currency API (free, 200+ currencies)
    try {
      const lowerBase = base.toLowerCase();
      const lowerTarget = target.toLowerCase();
      const url = `${env.EXCHANGE_RATE_CDN_URL}/${encodeURIComponent(lowerBase)}.json`;
      const res = await this.fetchImpl(url, { signal: AbortSignal.timeout(4000) });
      if (res.ok) {
        const body = (await res.json()) as Record<string, unknown>;
        const map = body[lowerBase] as Record<string, number> | undefined;
        const rate = map?.[lowerTarget];
        if (typeof rate === 'number' && rate > 0) {
          return {
            base,
            target,
            rate,
            provider: 'fawaz_currency_cdn',
            fetchedAt: new Date().toISOString(),
            isCached: false,
            isStaleFallback: false,
          };
        }
      }
    } catch {
      // Handled by DB/baseline fallback.
    }

    return null;
  }

  private async persistRate(
    base: string,
    target: string,
    rate: number,
    provider: string,
  ): Promise<void> {
    await this.db
      .insert(exchangeRates)
      .values({
        baseCurrency: base,
        targetCurrency: target,
        rate: rate.toFixed(8),
        provider,
        fetchedAt: new Date(),
      })
      .onConflictDoUpdate({
        target: [exchangeRates.baseCurrency, exchangeRates.targetCurrency],
        set: {
          rate: rate.toFixed(8),
          provider,
          fetchedAt: new Date(),
        },
      });
  }
}
