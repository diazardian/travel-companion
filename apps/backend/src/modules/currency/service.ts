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

/**
 * Baseline reference rates relative to 1 USD used strictly as a last-resort
 * offline safety net when both external FX providers and DB cache have no record.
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

  async getLiveRate(rawBase: string, rawTarget: string): Promise<LiveRateResult> {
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
    const cached = await this.cache.getJson<LiveRateResult>(cacheKey);
    if (cached) {
      return { ...cached, isCached: true };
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

  private async fetchFromProviders(base: string, target: string): Promise<LiveRateResult | null> {
    // 1. Primary: Frankfurter (ECB open rates)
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
      // Fall through to secondary provider.
    }

    // 2. Fallback: Open ER-API (broader SEA/Asia currency coverage)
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
