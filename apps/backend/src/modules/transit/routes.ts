import { Hono } from 'hono';
import { z } from 'zod';
import type { TransitService } from './service';

const DecodeTransitSchema = z.object({
  originLat: z.number().min(-90).max(90),
  originLng: z.number().min(-180).max(180),
  originName: z.string().min(1).max(120),
  destLat: z.number().min(-90).max(90),
  destLng: z.number().min(-180).max(180),
  destName: z.string().min(1).max(120),
  homeCurrency: z.string().length(3).default('IDR'),
  preference: z.enum(['cheapest', 'fewest_transfers', 'fastest']).default('fewest_transfers'),
  lang: z.enum(['id', 'en']).default('id'),
});

export function createTransitRoutes(transitService: TransitService) {
  const app = new Hono();

  app.get('/corridors', async (c) => {
    const countryCode = c.req.query('countryCode');
    const city = c.req.query('city');
    const corridors = await transitService.listCuratedCorridors(countryCode, city);
    return c.json({ corridors });
  });

  app.post('/decode', async (c) => {
    const parsed = DecodeTransitSchema.safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) {
      return c.json({ error: 'Invalid transit decode request', details: parsed.error.flatten() }, 400);
    }

    const guide = await transitService.decodeTransitRoute(parsed.data);
    return c.json({ guide });
  });

  return app;
}
