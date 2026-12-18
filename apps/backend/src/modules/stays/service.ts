import { and, eq } from 'drizzle-orm';
import type { Database } from '../../db/client';
import { budgetStays } from '../../db/schema';
import { env } from '../../env';
import type { CacheClient } from '../../lib/cache';
import { currencyForCountry, haversineMeters } from '../../lib/geo';
import type { NuiteeClient } from '../discovery/nuitee';
import type { CurrencyService } from '../currency/service';

export interface StaySearchItem {
  id: string;
  countryCode: string;
  city: string;
  name: string;
  stayType: string;
  neighborhood: string;
  rating: number | null;
  nightlyPriceLocal: number | null;
  currencyLocal: string;
  nightlyPriceHome: number | null;
  homeCurrency: string;
  lat: number;
  lng: number;
  distanceFromAnchorMeters: number | null;
  amenities: string[];
  summary: string;
  imageUrl: string;
  bookingUrl: string;
  source: 'curated' | 'osm_overpass' | 'nuitee';
}

interface OsmElement {
  id: number;
  lat?: number;
  lon?: number;
  center?: { lat: number; lon: number };
  tags?: Record<string, string>;
}

export class StaysService {
  constructor(
    private readonly db: Database,
    private readonly cache: CacheClient,
    private readonly currencyService: CurrencyService,
    private readonly fetchImpl: typeof fetch = fetch,
    private readonly nuitee?: NuiteeClient,
  ) {}

  async searchBudgetStays(params: {
    countryCode?: string;
    city?: string;
    lat?: number;
    lng?: number;
    anchorLat?: number;
    anchorLng?: number;
    maxPriceLocal?: number;
    radius?: number;
    homeCurrency: string;
    includeOsm?: boolean;
    useNuitee?: boolean;
    rateSearch?: { checkin: string; checkout: string; adults: number; guestNationality: string };
  }): Promise<StaySearchItem[]> {
    const countryCode = params.countryCode?.toUpperCase();
    const refPoint =
      params.anchorLat !== undefined && params.anchorLng !== undefined
        ? { lat: params.anchorLat, lng: params.anchorLng }
        : params.lat !== undefined && params.lng !== undefined
          ? { lat: params.lat, lng: params.lng }
          : null;

    if (params.useNuitee && refPoint && this.nuitee?.configured) {
      const radius = params.radius ?? 5000;
      const cacheKey = `nuitee:hotels:${refPoint.lat}:${refPoint.lng}:${radius}`;
      type Hotels = Awaited<ReturnType<NuiteeClient['hotels']>>;
      let hotels = await this.cache.getJson<Hotels>(cacheKey);
      if (!hotels) {
        hotels = await this.nuitee.hotels(refPoint, radius).catch(() => null);
        if (hotels) await this.cache.setJson(cacheKey, hotels, 900);
      }
      if (hotels?.length) {
        const currencyLocal = hotels[0].currencyLocal || currencyForCountry(hotels[0].countryCode || countryCode || '');
        const prices = params.rateSearch
          ? await this.nuitee.hotelRates(hotels.map(hotel => hotel.id), {
              ...params.rateSearch, currency: currencyLocal,
            }).catch(() => new Map<string, number>())
          : new Map<string, number>();
        const fx = prices.size
          ? await this.currencyService.getLiveRate(currencyLocal, params.homeCurrency).catch(() => null)
          : null;
        return hotels.flatMap(hotel => {
          const distance = Math.round(haversineMeters(refPoint, hotel));
          const price = prices.get(hotel.id) ?? null;
          if (distance > radius || (params.maxPriceLocal !== undefined && (price === null || price > params.maxPriceLocal))) return [];
          return [{
            ...hotel, id: `nuitee-${hotel.id}`, distanceFromAnchorMeters: distance,
            stayType: 'hotel', amenities: [], bookingUrl: '', source: 'nuitee' as const,
            nightlyPriceLocal: price, currencyLocal,
            nightlyPriceHome: price !== null && fx ? price * fx.rate : null,
            homeCurrency: params.homeCurrency,
          }];
        }).sort((a, b) => a.distanceFromAnchorMeters - b.distanceFromAnchorMeters);
      }
    }
    const conditions = [];
    if (countryCode) {
      conditions.push(eq(budgetStays.countryCode, countryCode));
    }
    if (params.city) {
      conditions.push(eq(budgetStays.city, params.city));
    }

    const rows =
      conditions.length > 0
        ? await this.db
            .select()
            .from(budgetStays)
            .where(and(...conditions))
        : await this.db.select().from(budgetStays);

    const rateCache = new Map<string, number>();
    const getRate = async (localCurrency: string): Promise<number | null> => {
      if (rateCache.has(localCurrency)) return rateCache.get(localCurrency)!;
      try {
        const res = await this.currencyService.getLiveRate(localCurrency, params.homeCurrency);
        rateCache.set(localCurrency, res.rate);
        return res.rate;
      } catch {
        return null;
      }
    };

    const curatedItems: StaySearchItem[] = [];
    for (const row of rows) {
      const priceLocal = Number(row.nightlyPriceLocal);
      if (params.maxPriceLocal !== undefined && priceLocal > params.maxPriceLocal) {
        continue;
      }
      const fx = await getRate(row.currencyLocal);
      const distanceFromAnchorMeters = refPoint
        ? Math.round(haversineMeters(refPoint, { lat: row.lat, lng: row.lng }))
        : null;

      if (params.radius !== undefined && distanceFromAnchorMeters !== null &&
          distanceFromAnchorMeters > params.radius) continue;

      curatedItems.push({
        id: row.id,
        countryCode: row.countryCode,
        city: row.city,
        name: row.name,
        stayType: row.stayType,
        neighborhood: row.neighborhood,
        rating: row.rating,
        nightlyPriceLocal: priceLocal,
        currencyLocal: row.currencyLocal,
        nightlyPriceHome: fx ? Math.round(priceLocal * fx) : null,
        homeCurrency: params.homeCurrency.toUpperCase(),
        lat: row.lat,
        lng: row.lng,
        distanceFromAnchorMeters,
        amenities: row.amenities,
        summary: row.summary,
        imageUrl: row.imageUrl,
        bookingUrl: row.bookingUrl,
        source: 'curated',
      });
    }

    if (params.includeOsm && refPoint) {
      const osmStays = await this.fetchOsmOverpassStays({
        lat: refPoint.lat,
        lng: refPoint.lng,
        countryCode: countryCode ?? 'JP',
        city: params.city ?? 'Nearby',
        homeCurrency: params.homeCurrency,
        refPoint,
      });
      const existingNames = new Set(curatedItems.map((s) => s.name.toLowerCase()));
      for (const item of osmStays) {
        if (params.radius !== undefined && item.distanceFromAnchorMeters !== null && item.distanceFromAnchorMeters > params.radius) continue;
        if (!existingNames.has(item.name.toLowerCase())) {
          curatedItems.push(item);
        }
      }
    }

    curatedItems.sort((a, b) => {
      if (a.source !== b.source) return a.source === 'curated' ? -1 : 1;
      if (a.distanceFromAnchorMeters !== null && b.distanceFromAnchorMeters !== null) {
        return a.distanceFromAnchorMeters - b.distanceFromAnchorMeters;
      }
      return (a.nightlyPriceLocal ?? 999999) - (b.nightlyPriceLocal ?? 999999);
    });

    return curatedItems;
  }

  private async fetchOsmOverpassStays(params: {
    lat: number;
    lng: number;
    countryCode: string;
    city: string;
    homeCurrency: string;
    refPoint: { lat: number; lng: number } | null;
  }): Promise<StaySearchItem[]> {
    const cacheKey = `osm:stays:${params.lat}:${params.lng}:${params.countryCode}:${params.city}:${params.homeCurrency}`;
    const cached = await this.cache.getJson<StaySearchItem[]>(cacheKey);
    if (cached) return cached;

    const overpassQuery = `[out:json][timeout:6];(node["tourism"~"hostel|guest_house|hotel"](around:2500,${params.lat},${params.lng});way["tourism"~"hostel|guest_house"](around:2500,${params.lat},${params.lng}););out center 10;`;

    try {
      const res = await this.fetchImpl('https://overpass-api.de/api/interpreter', {
        method: 'POST',
        headers: {
          Accept: 'application/json',
          'Content-Type': 'application/x-www-form-urlencoded',
          'User-Agent': env.OSM_USER_AGENT,
        },
        body: `data=${encodeURIComponent(overpassQuery)}`,
        signal: AbortSignal.timeout(5000),
      });
      if (res.ok) {
        const json = (await res.json()) as { elements?: OsmElement[] };
        const localCurrency = currencyForCountry(params.countryCode);
        const items: StaySearchItem[] = [];

        for (const el of json.elements ?? []) {
          const name = el.tags?.['name:en'] ?? el.tags?.name;
          const lat = el.lat ?? el.center?.lat;
          const lng = el.lon ?? el.center?.lon;
          if (!name || lat === undefined || lng === undefined) continue;

          const tourism = el.tags?.tourism ?? 'guest_house';
          const stayType =
            tourism === 'hostel' ? 'hostel' : tourism === 'guest_house' ? 'homestay' : 'hotel';
          const distanceFromAnchorMeters = params.refPoint
            ? Math.round(haversineMeters(params.refPoint, { lat, lng }))
            : null;

          items.push({
            id: `osm-${el.id}`,
            countryCode: params.countryCode,
            city: params.city,
            name,
            stayType,
            neighborhood: el.tags?.['addr:suburb'] ?? el.tags?.['addr:district'] ?? params.city,
            rating: null,
            nightlyPriceLocal: null,
            currencyLocal: localCurrency,
            nightlyPriceHome: null,
            homeCurrency: params.homeCurrency.toUpperCase(),
            lat,
            lng,
            distanceFromAnchorMeters,
            amenities: ['OpenStreetMap Verified POI', el.tags?.internet_access ? 'WiFi' : 'Local Stay'],
            summary: `Discovered via OpenStreetMap (${tourism.replace('_', ' ')}). Check live rates before booking.`,
            imageUrl: '',
            bookingUrl: `https://www.openstreetmap.org/?mlat=${lat}&mlon=${lng}#map=17/${lat}/${lng}`,
            source: 'osm_overpass',
          });
        }

        if (items.length > 0) {
          await this.cache.setJson(cacheKey, items, 3600);
          return items;
        }
      }
    } catch {
      // Fall back to OpenStreetMap Nominatim bounded POI search below.
    }

    return this.fetchOsmNominatimStays(params, cacheKey);
  }

  private async fetchOsmNominatimStays(
    params: {
      lat: number;
      lng: number;
      countryCode: string;
      city: string;
      homeCurrency: string;
      refPoint: { lat: number; lng: number } | null;
    },
    cacheKey: string,
  ): Promise<StaySearchItem[]> {
    const delta = 0.045;
    const left = (params.lng - delta).toFixed(5);
    const right = (params.lng + delta).toFixed(5);
    const top = (params.lat + delta).toFixed(5);
    const bottom = (params.lat - delta).toFixed(5);
    const localCurrency = currencyForCountry(params.countryCode);
    const items: StaySearchItem[] = [];
    const seen = new Set<string>();

    for (const [query, stayType] of [
      ['hostel', 'hostel'],
      ['guest house', 'homestay'],
      ['hotel', 'hotel'],
    ] as const) {
      try {
        const url = `https://nominatim.openstreetmap.org/search?q=${encodeURIComponent(query)}&viewbox=${left},${top},${right},${bottom}&bounded=1&format=jsonv2&addressdetails=1&limit=6`;
        const res = await this.fetchImpl(url, {
          headers: { Accept: 'application/json', 'User-Agent': env.OSM_USER_AGENT },
          signal: AbortSignal.timeout(4500),
        });
        if (!res.ok) continue;
        const rows = (await res.json()) as Array<{
          osm_id?: number;
          place_id?: number;
          lat?: string;
          lon?: string;
          name?: string;
          display_name?: string;
          address?: Record<string, string>;
        }>;
        for (const row of rows) {
          const lat = Number(row.lat);
          const lng = Number(row.lon);
          const name = row.name?.trim();
          if (!name || Number.isNaN(lat) || Number.isNaN(lng)) continue;
          const id = `osm-${row.osm_id ?? row.place_id ?? name}`;
          if (seen.has(id)) continue;
          seen.add(id);

          const addr = row.address ?? {};
          const neighborhood = addr.suburb ?? addr.village ?? addr.neighbourhood ?? params.city;
          const distanceFromAnchorMeters = params.refPoint
            ? Math.round(haversineMeters(params.refPoint, { lat, lng }))
            : null;
          items.push({
            id,
            countryCode: (addr.country_code ?? params.countryCode).toUpperCase(),
            city: addr.city ?? addr.town ?? params.city,
            name,
            stayType,
            neighborhood,
            rating: null,
            nightlyPriceLocal: null,
            currencyLocal: localCurrency,
            nightlyPriceHome: null,
            homeCurrency: params.homeCurrency.toUpperCase(),
            lat,
            lng,
            distanceFromAnchorMeters,
            amenities: ['OpenStreetMap Live POI'],
            summary: row.display_name ?? `${neighborhood}, ${params.city}`,
            imageUrl: '',
            bookingUrl: `https://www.openstreetmap.org/?mlat=${lat}&mlon=${lng}#map=17/${lat}/${lng}`,
            source: 'osm_overpass',
          });
        }
      } catch {
        // Ignore individual Nominatim timeouts.
      }
    }

    if (items.length > 0) {
      await this.cache.setJson(cacheKey, items, 3600);
    }
    return items;
  }
}
