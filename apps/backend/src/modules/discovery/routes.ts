import { Hono } from 'hono';
import { z } from 'zod';
import { env } from '../../env';
import { haversineMeters } from '../../lib/geo';
import { requireAuth, type AuthVariables } from '../../middleware/auth';
import { searchCatalogAirports } from './airports_catalog';
import { NuiteeClient, NuiteeError } from './nuitee';

export const date = z.string().date();
export const currency = z.string().regex(/^[A-Z]{3}$/);
const query = z.string().trim().min(2).max(120);
const center = z.object({
  lat: z.coerce.number().min(-90).max(90),
  lng: z.coerce.number().min(-180).max(180),
});

interface OsmAttraction {
  id: string;
  title: string;
  description: string;
  placeDetails: string;
  price: number | null;
  currency: string;
  priceDescription: string;
  rating: number | null;
  distanceMeters: number;
  lat: number;
  lng: number;
  category: string;
  source: string;
}

async function fetchOsmAttractions(
  point: { lat: number; lng: number },
  currencyCode: string,
  fetchImpl: typeof fetch,
): Promise<OsmAttraction[]> {
  const overpassQuery = `[out:json][timeout:6];(node["tourism"~"attraction|museum|viewpoint|gallery|theme_park|zoo"](around:5000,${point.lat},${point.lng});node["historic"~"castle|monument|memorial|temple|shrine"](around:5000,${point.lat},${point.lng});node["leisure"~"park|garden"](around:4000,${point.lat},${point.lng}););out 30;`;
  try {
    const res = await fetchImpl('https://overpass-api.de/api/interpreter', {
      method: 'POST',
      headers: {
        Accept: 'application/json',
        'Content-Type': 'application/x-www-form-urlencoded',
        'User-Agent': env.OSM_USER_AGENT,
      },
      body: `data=${encodeURIComponent(overpassQuery)}`,
      signal: AbortSignal.timeout(5000),
    });
    if (!res.ok) return [];
    const data = (await res.json()) as {
      elements?: Array<{ id: number; lat?: number; lon?: number; tags?: Record<string, string> }>;
    };
    const seen = new Set<string>();
    const items: OsmAttraction[] = [];
    for (const el of data.elements ?? []) {
      const name = (el.tags?.['name:en'] ?? el.tags?.name ?? '').trim();
      if (!name || el.lat === undefined || el.lon === undefined) continue;
      if (seen.has(name.toLowerCase())) continue;
      seen.add(name.toLowerCase());
      const category =
        el.tags?.tourism ?? el.tags?.historic ?? el.tags?.leisure ?? 'attraction';
      const dist = Math.round(haversineMeters(point, { lat: el.lat, lng: el.lon }));
      items.push({
        id: `osm-act-${el.id}`,
        title: name,
        description:
          el.tags?.description ??
          `Real OpenStreetMap ${category.replace(/_/g, ' ')} near your destination.`,
        placeDetails: [el.tags?.['addr:street'], el.tags?.['addr:city'], el.tags?.opening_hours]
          .filter(Boolean)
          .join(' · '),
        price: el.tags?.fee === 'no' ? 0 : null,
        currency: currencyCode,
        priceDescription: el.tags?.fee === 'no' ? 'Free entry' : '',
        rating: null,
        distanceMeters: dist,
        lat: el.lat,
        lng: el.lon,
        category,
        source: 'osm_overpass',
      });
    }
    items.sort((a, b) => a.distanceMeters - b.distanceMeters);
    return items;
  } catch {
    return [];
  }
}

export function createDiscoveryRoutes(
  nuitee: NuiteeClient,
  experiencesEnabled = false,
  fetchImpl: typeof fetch = fetch,
) {
  const app = new Hono<{ Variables: AuthVariables }>();
  app.use('*', requireAuth);
  app.onError((error, c) => {
    if (error instanceof NuiteeError) {
      if (error.status === 429) return c.json({ error: 'Batas pencarian Nuitée tercapai. Coba lagi nanti.' }, 429);
      if ([401, 403, 503].includes(error.status)) return c.json({ error: 'Layanan Nuitée belum tersedia.' }, 503);
    }
    return c.json({ error: 'Gagal mengambil data Nuitée. Coba lagi nanti.' }, 502);
  });

  app.get('/places', async (c) => {
    const parsed = query.safeParse(c.req.query('q'));
    if (!parsed.success) return c.json({ error: 'Masukkan nama lokasi yang valid.' }, 400);
    return c.json({ places: await nuitee.places(parsed.data) });
  });

  app.get('/places/:id', async (c) => {
    const id = c.req.param('id');
    if (!/^[\w-]{1,256}$/.test(id)) return c.json({ error: 'Lokasi tidak valid.' }, 400);
    const place = await nuitee.place(id);
    return place ? c.json(place) : c.json({ error: 'Koordinat lokasi tidak tersedia.' }, 404);
  });

  app.get('/activities', async (c) => {
    const input = center
      .extend({
        language: z.enum(['id', 'en']).default('en'),
        currency,
        from: date.optional(),
        to: date.optional(),
        offset: z.coerce.number().int().min(0).default(0),
        limit: z.coerce.number().int().min(1).max(30).default(10),
        allowOsmFallback: z
          .enum(['true', 'false'])
          .optional()
          .transform((v) => v === 'true'),
      })
      .safeParse(c.req.query());
    if (!input.success) return c.json({ error: 'Pencarian aktivitas tidak valid.' }, 400);

    const { language, currency: code, from, to, offset, limit, allowOsmFallback, ...point } = input.data;

    if (!experiencesEnabled && !allowOsmFallback) {
      return c.json({ error: 'Pencarian atraksi sedang dinonaktifkan.' }, 404);
    }

    if (experiencesEnabled && nuitee.configured) {
      const activities = await nuitee.tours(point, language, code, from, to);
      const sliced = activities.slice(offset, offset + limit);
      return c.json({
        activities: sliced,
        total: activities.length,
        hasMore: offset + limit < activities.length,
        source: 'nuitee',
      });
    }

    // Free OpenStreetMap live attractions fallback when caller opts in
    const osmItems = await fetchOsmAttractions(point, code, fetchImpl);
    const sliced = osmItems.slice(offset, offset + limit);
    return c.json({
      activities: sliced,
      total: osmItems.length,
      hasMore: offset + limit < osmItems.length,
      source: 'osm_overpass',
    });
  });

  app.get('/airports', async (c) => {
    const params = z
      .object({
        q: query,
        lat: center.shape.lat.optional(),
        lng: center.shape.lng.optional(),
      })
      .safeParse(c.req.query());
    if (!params.success) return c.json({ error: 'Pencarian bandara tidak valid.' }, 400);
    const { q, lat, lng } = params.data;

    let rawAirports: Array<{ code: string; name: string; city: string; lat: number; lng: number }> = [];
    if (nuitee.configured) {
      try {
        rawAirports = await nuitee.airports(q);
      } catch {
        rawAirports = [];
      }
    }
    if (rawAirports.length === 0) {
      rawAirports = searchCatalogAirports(q);
    }

    const airports = rawAirports.map((airport) => ({
      ...airport,
      distanceMeters:
        lat !== undefined && lng !== undefined
          ? Math.round(haversineMeters({ lat, lng }, airport))
          : null,
    }));
    if (lat !== undefined && lng !== undefined) {
      airports.sort((a, b) => a.distanceMeters! - b.distanceMeters!);
    }
    return c.json({ airports: airports.slice(0, 12) });
  });

  app.post('/flights', async (c) => {
    const iata = z.string().regex(/^[A-Z]{3}$/);
    const parsed = z
      .object({
        origin: iata,
        destination: iata,
        date,
        adults: z.number().int().min(1).max(9),
        currency,
      })
      .refine((input) => input.origin !== input.destination)
      .safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) return c.json({ error: 'Pencarian penerbangan tidak valid.' }, 400);
    return c.json({ flights: await nuitee.flights(parsed.data) });
  });

  return app;
}
