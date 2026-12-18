import { Hono } from 'hono';
import { z } from 'zod';
import { resolveKnownRegion } from '../../lib/geo';
import { SUPPORTED_CURRENCIES, type CurrencyService } from './service';

const LiveQuerySchema = z.object({
  base: z.string().length(3).optional(),
  target: z.string().length(3).default('IDR'),
  lat: z.coerce.number().min(-90).max(90).optional(),
  lng: z.coerce.number().min(-180).max(180).optional(),
  amount: z.coerce.number().nonnegative().optional(),
  forceRefresh: z
    .enum(['true', 'false'])
    .optional()
    .transform((v) => v === 'true'),
});

const MultiRatesQuerySchema = z.object({
  base: z.string().length(3).default('IDR'),
  forceRefresh: z
    .enum(['true', 'false'])
    .optional()
    .transform((v) => v === 'true'),
});

export function createCurrencyRoutes(currencyService: CurrencyService) {
  const app = new Hono();

  app.get('/supported', (c) => {
    return c.json({ currencies: SUPPORTED_CURRENCIES });
  });

  app.get('/rates', async (c) => {
    const parsed = MultiRatesQuerySchema.safeParse(c.req.query());
    if (!parsed.success) {
      return c.json({ error: 'Invalid query parameters', details: parsed.error.flatten() }, 400);
    }
    try {
      const result = await currencyService.getMultiRates(parsed.data.base, {
        forceRefresh: parsed.data.forceRefresh,
      });
      return c.json(result);
    } catch (err) {
      return c.json(
        { error: err instanceof Error ? err.message : 'Unable to fetch exchange rates' },
        502,
      );
    }
  });

  app.get('/live', async (c) => {
    const parsed = LiveQuerySchema.safeParse(c.req.query());
    if (!parsed.success) {
      return c.json({ error: 'Invalid query parameters', details: parsed.error.flatten() }, 400);
    }

    const { target, lat, lng, amount, forceRefresh } = parsed.data;
    let base = parsed.data.base?.toUpperCase();
    let detectedRegionCity: string | null = null;

    if (!base && lat !== undefined && lng !== undefined) {
      const region = resolveKnownRegion({ lat, lng });
      if (region) {
        base = region.currency;
        detectedRegionCity = region.city;
      }
    }
    // No longer hard-bound to JPY; fall back cleanly to USD when base is omitted.
    if (!base) {
      base = target.toUpperCase() === 'USD' ? 'EUR' : 'USD';
    }

    try {
      const rateInfo = await currencyService.getLiveRate(base, target, { forceRefresh });
      const convertedAmount =
        amount !== undefined ? Number((amount * rateInfo.rate).toFixed(2)) : null;
      return c.json({
        ...rateInfo,
        detectedRegionCity,
        amount: amount ?? null,
        convertedAmount,
      });
    } catch (err) {
      return c.json(
        { error: err instanceof Error ? err.message : 'Unable to fetch exchange rate' },
        502,
      );
    }
  });

  return app;
}
