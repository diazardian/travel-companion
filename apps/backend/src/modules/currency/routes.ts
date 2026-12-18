import { Hono } from 'hono';
import { z } from 'zod';
import { currencyForCountry, resolveKnownRegion } from '../../lib/geo';
import type { CurrencyService } from './service';

const LiveQuerySchema = z.object({
  base: z.string().length(3).optional(),
  target: z.string().length(3).default('IDR'),
  lat: z.coerce.number().min(-90).max(90).optional(),
  lng: z.coerce.number().min(-180).max(180).optional(),
  amount: z.coerce.number().nonnegative().optional(),
});

export function createCurrencyRoutes(currencyService: CurrencyService) {
  const app = new Hono();

  app.get('/live', async (c) => {
    const parsed = LiveQuerySchema.safeParse(c.req.query());
    if (!parsed.success) {
      return c.json({ error: 'Invalid query parameters', details: parsed.error.flatten() }, 400);
    }

    const { target, lat, lng, amount } = parsed.data;
    let base = parsed.data.base?.toUpperCase();
    let detectedRegionCity: string | null = null;

    if (!base && lat !== undefined && lng !== undefined) {
      const region = resolveKnownRegion({ lat, lng });
      if (region) {
        base = region.currency;
        detectedRegionCity = region.city;
      }
    }
    if (!base) {
      base = currencyForCountry('JP');
    }

    try {
      const rateInfo = await currencyService.getLiveRate(base, target);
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
