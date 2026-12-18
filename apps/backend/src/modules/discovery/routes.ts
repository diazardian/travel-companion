import { Hono } from 'hono';
import { z } from 'zod';
import { haversineMeters } from '../../lib/geo';
import { requireAuth, type AuthVariables } from '../../middleware/auth';
import { NuiteeClient, NuiteeError } from './nuitee';

export const date = z.string().date();
export const currency = z.string().regex(/^[A-Z]{3}$/);
const query = z.string().trim().min(2).max(120);
const center = z.object({
  lat: z.coerce.number().min(-90).max(90),
  lng: z.coerce.number().min(-180).max(180),
});

export function createDiscoveryRoutes(nuitee: NuiteeClient, experiencesEnabled = false) {
  const app = new Hono<{ Variables: AuthVariables }>();
  app.use('*', requireAuth);
  app.onError((error, c) => {
    if (error instanceof NuiteeError) {
      if (error.status === 429) return c.json({ error: 'Batas pencarian Nuitée tercapai. Coba lagi nanti.' }, 429);
      if ([401, 403, 503].includes(error.status)) return c.json({ error: 'Layanan Nuitée belum tersedia.' }, 503);
    }
    return c.json({ error: 'Gagal mengambil data Nuitée. Coba lagi nanti.' }, 502);
  });

  app.get('/places', async c => {
    const parsed = query.safeParse(c.req.query('q'));
    if (!parsed.success) return c.json({ error: 'Masukkan nama lokasi yang valid.' }, 400);
    return c.json({ places: await nuitee.places(parsed.data) });
  });

  app.get('/places/:id', async c => {
    const id = c.req.param('id');
    if (!/^[\w-]{1,256}$/.test(id)) return c.json({ error: 'Lokasi tidak valid.' }, 400);
    const place = await nuitee.place(id);
    return place ? c.json(place) : c.json({ error: 'Koordinat lokasi tidak tersedia.' }, 404);
  });

  app.get('/activities', async c => {
    if (!experiencesEnabled) return c.json({ error: 'Pencarian atraksi sedang dinonaktifkan.' }, 404);
    const input = center.extend({
      language: z.enum(['id', 'en']).default('en'), currency,
      from: date.optional(), to: date.optional(),
    }).safeParse(c.req.query());
    if (!input.success) return c.json({ error: 'Pencarian aktivitas tidak valid.' }, 400);
    const { language, currency: code, from, to, ...point } = input.data;
    const activities = await nuitee.tours(point, language, code, from, to);
    return c.json({ activities });
  });

  app.get('/airports', async c => {
    const params = z.object({ q: query, lat: center.shape.lat.optional(), lng: center.shape.lng.optional() })
      .safeParse(c.req.query());
    if (!params.success) return c.json({ error: 'Pencarian bandara tidak valid.' }, 400);
    const { q, lat, lng } = params.data;
    const airports = (await nuitee.airports(q)).map(airport => ({
      ...airport, distanceMeters: lat !== undefined && lng !== undefined
        ? Math.round(haversineMeters({ lat, lng }, airport)) : null,
    }));
    if (lat !== undefined && lng !== undefined) {
      airports.sort((a, b) => a.distanceMeters! - b.distanceMeters!);
    }
    return c.json({ airports: airports.slice(0, 12) });
  });

  app.post('/flights', async c => {
    const iata = z.string().regex(/^[A-Z]{3}$/);
    const parsed = z.object({
      origin: iata, destination: iata, date, adults: z.number().int().min(1).max(9), currency,
    }).refine(input => input.origin !== input.destination)
      .safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) return c.json({ error: 'Pencarian penerbangan tidak valid.' }, 400);
    return c.json({ flights: await nuitee.flights(parsed.data) });
  });

  return app;
}
