import { Hono } from 'hono';
import { z } from 'zod';
import { optionalAuth, type AuthVariables } from '../../middleware/auth';
import { date } from '../discovery/routes';
import type { StaysService } from './service';

const StaysQuerySchema = z.object({
  countryCode: z.string().length(2).optional(),
  city: z.string().optional(),
  lat: z.coerce.number().min(-90).max(90).optional(),
  lng: z.coerce.number().min(-180).max(180).optional(),
  anchorLat: z.coerce.number().min(-90).max(90).optional(),
  anchorLng: z.coerce.number().min(-180).max(180).optional(),
  radius: z.coerce.number().int().min(1000).max(20000).optional(),
  maxPriceLocal: z.coerce.number().positive().optional(),
  homeCurrency: z.string().length(3).default('IDR'),
  checkin: date.optional(),
  checkout: date.optional(),
  adults: z.coerce.number().int().min(1).max(9).optional(),
  guestNationality: z.string().regex(/^[A-Z]{2}$/).optional(),
  includeOsm: z
    .enum(['true', 'false'])
    .optional()
    .transform((v) => v === 'true'),
  offset: z.coerce.number().int().min(0).default(0),
  limit: z.coerce.number().int().min(1).max(50).optional(),
}).refine(({ checkin, checkout, adults, guestNationality }) =>
  !checkin && !checkout && !adults && !guestNationality ||
  Boolean(checkin && checkout && checkin < checkout && adults && guestNationality),
  'Valid dates, adult guests and guest nationality are required for hotel rates',
);

export function createStaysRoutes(staysService: StaysService) {
  const app = new Hono<{ Variables: Partial<AuthVariables> }>();

  app.get('/budget', optionalAuth, async (c) => {
    const parsed = StaysQuerySchema.safeParse(c.req.query());
    if (!parsed.success) {
      return c.json({ error: 'Invalid stay search query', details: parsed.error.flatten() }, 400);
    }
    const { checkin, checkout, adults, guestNationality, offset, limit, ...query } = parsed.data;
    const allItems = await staysService.searchBudgetStays({
      ...query, useNuitee: Boolean(c.get('userId')),
      rateSearch: checkin && checkout && adults && guestNationality
        ? { checkin, checkout, adults, guestNationality } : undefined,
    });
    const paged = limit !== undefined ? allItems.slice(offset, offset + limit) : allItems;
    const nextOffset = limit !== undefined && offset + limit < allItems.length ? offset + limit : null;
    return c.json({
      stays: paged,
      count: paged.length,
      total: allItems.length,
      hasMore: nextOffset !== null,
      nextOffset,
    });
  });

  return app;
}
