import { Hono } from 'hono';
import { z } from 'zod';
import { type AuthVariables, optionalAuth } from '../../middleware/auth';
import type { RulesService } from './service';

const CheckRulesQuerySchema = z.object({
  lat: z.coerce.number().min(-90).max(90),
  lng: z.coerce.number().min(-180).max(180),
  homeCountryCode: z.string().length(2).optional(),
  homeCity: z.string().optional(),
  category: z.string().optional(),
});

export function createRulesRoutes(rulesService: RulesService) {
  const app = new Hono<{ Variables: Partial<AuthVariables> }>();

  app.get('/check', optionalAuth, async (c) => {
    const parsed = CheckRulesQuerySchema.safeParse(c.req.query());
    if (!parsed.success) {
      return c.json({ error: 'Invalid location coordinates', details: parsed.error.flatten() }, 400);
    }

    const q = parsed.data;
    const result = await rulesService.checkGeoRules({
      lat: q.lat,
      lng: q.lng,
      userId: c.get('userId'),
      homeCountryCode: q.homeCountryCode,
      homeCity: q.homeCity,
      category: q.category,
    });
    return c.json(result);
  });

  app.get('/pack/:countryCode', async (c) => {
    const countryCode = c.req.param('countryCode');
    if (countryCode.length !== 2) {
      return c.json({ error: 'countryCode must be a 2-letter ISO code' }, 400);
    }
    const pack = await rulesService.getCountryOfflinePack(countryCode);
    return c.json(pack);
  });

  return app;
}
