import { haversineMeters } from '../../lib/geo';

type Json = Record<string, unknown>;
type Point = { lat: number; lng: number };

const object = (value: unknown): Json =>
  value && typeof value === 'object' && !Array.isArray(value) ? value as Json : {};
const rows = (value: unknown): Json[] => Array.isArray(value) ? value.map(object) : [];
const str = (value: unknown) => typeof value === 'string' ? value : '';
const num = (value: unknown) => typeof value === 'number' && Number.isFinite(value) ? value : null;

export function coordinates(lat: unknown, lng: unknown): Point | null {
  const latitude = num(lat);
  const longitude = num(lng);
  return latitude !== null && longitude !== null && Math.abs(latitude) <= 90 && Math.abs(longitude) <= 180
    ? { lat: latitude, lng: longitude } : null;
}

export class NuiteeError extends Error {
  constructor(readonly status: number) {
    super('Nuitée request failed');
  }
}

export class NuiteeClient {
  constructor(private readonly key: string, private readonly fetchImpl: typeof fetch = fetch) {}

  get configured() { return Boolean(this.key); }

  private async request(path: string, query: Record<string, string> = {}, body?: Json) {
    if (!this.configured) throw new NuiteeError(503);
    const url = new URL(`https://api.liteapi.travel/v3.0${path}`);
    url.search = new URLSearchParams(query).toString();
    const response = await this.fetchImpl(url, {
      method: body ? 'POST' : 'GET',
      headers: {
        'X-API-Key': this.key,
        Accept: 'application/json',
        ...(body ? { 'Content-Type': 'application/json' } : {}),
      },
      body: body ? JSON.stringify(body) : undefined,
      redirect: 'error',
      signal: AbortSignal.timeout(body ? 9500 : 4000),
    });
    if (!response.ok) throw new NuiteeError(response.status);
    return object(await response.json()).data;
  }

  async places(query: string) {
    return rows(await this.request('/data/places', { textQuery: query })).slice(0, 8).flatMap(place => {
      const id = str(place.placeId);
      const name = str(place.displayName);
      return id && name ? [{ id, name, displayName: str(place.formattedAddress) || name, kind: str((place.types as unknown[] | undefined)?.[0]) || 'place' }] : [];
    });
  }

  async place(id: string) {
    const place = object(await this.request(`/data/places/${encodeURIComponent(id)}`));
    const loc = object(place.location);
    const point = coordinates(loc.latitude, loc.longitude);
    if (!point) return null;
    const components = rows(place.addressComponents);
    const get = (type: string) => components.find(part => Array.isArray(part.types) && part.types.includes(type));
    return {
      ...point,
      name: str(place.displayName),
      city: str(get('locality')?.longText) || str(get('administrative_area_level_1')?.longText),
      countryCode: str(get('country')?.shortText).toUpperCase(),
    };
  }

  async hotels(center: Point, radius: number) {
    return rows(await this.request('/data/hotels', {
      latitude: String(center.lat), longitude: String(center.lng), radius: String(radius), limit: '100',
    })).flatMap(hotel => {
      const point = coordinates(hotel.latitude, hotel.longitude);
      const id = str(hotel.id);
      const name = str(hotel.name);
      if (!point || !id || !name) return [];
      const distanceFromAnchorMeters = Math.round(haversineMeters(center, point));
      if (distanceFromAnchorMeters > radius) return [];
      return [{
        ...point, id, name, distanceFromAnchorMeters,
        city: str(hotel.city), countryCode: str(hotel.country).toUpperCase(),
        neighborhood: str(hotel.address), currencyLocal: str(hotel.currency),
        rating: num(hotel.rating),
        imageUrl: str(hotel.main_photo) || str(hotel.thumbnail),
        summary: str(hotel.hotelDescription).replace(/<[^>]*>/g, ' ').replace(/\s+/g, ' ').trim(),
      }];
    }).sort((a, b) => a.distanceFromAnchorMeters - b.distanceFromAnchorMeters).slice(0, 30);
  }

  async hotelRates(hotelIds: string[], stay: {
    checkin: string; checkout: string; currency: string; guestNationality: string; adults: number;
  }) {
    const { adults, ...datesAndCurrency } = stay;
    const nights = (Date.parse(stay.checkout) - Date.parse(stay.checkin)) / 86400000;
    const data = rows(await this.request('/hotels/rates', {}, {
      hotelIds, ...datesAndCurrency, occupancies: [{ adults }], maxRatesPerHotel: 1,
    }));
    const prices = new Map<string, number>();
    for (const hotel of data) {
      for (const room of rows(hotel.roomTypes)) {
        for (const rate of rows(room.rates)) {
          for (const total of rows(object(rate.retailRate).total)) {
            const amount = num(total.amount);
            if (total.currency !== stay.currency || amount === null || amount < 0) continue;
            const id = str(hotel.hotelId);
            prices.set(id, Math.min(prices.get(id) ?? Infinity, amount / nights));
          }
        }
      }
    }
    return prices;
  }

  async tours(center: Point, language: string, currency: string, from?: string, to?: string) {
    const data = object(await this.request('/experiences/tours', {
      language, currency, 'location[latitude]': String(center.lat),
      'location[longitude]': String(center.lng), 'location[radiusKm]': '5',
      'pagination[limit]': '20', 'sort[field]': 'popularity',
      ...(from && to ? { 'dateRange[from]': from, 'dateRange[to]': to } : {}),
    }));
    return rows(data.tours).flatMap(tour => {
      const title = str(tour.title);
      if (!title) return [];
      const coords = object(tour.coordinates);
      const point = coordinates(coords.lat, coords.long);
      const distanceMeters = point ? Math.round(haversineMeters(center, point)) : null;
      if (distanceMeters !== null && distanceMeters > 5000) return [];
      const price = object(tour.price);
      return [{
        id: tour.id, title, ...point, distanceMeters, price: num(price.amount), currency: str(price.currency),
        priceDescription: str(tour.priceDescription), rating: num(tour.overallRating),
        description: str(tour.description), placeDetails: str(tour.placeDetails),
        imageUrl: str(rows(tour.pictures)[0]?.url),
      }];
    }).sort((a, b) => (a.distanceMeters ?? Infinity) - (b.distanceMeters ?? Infinity));
  }

  async airports(query: string) {
    return rows(await this.request('/data/flights/airports/', { q: query }))
      .flatMap(group => rows(group.airports)).flatMap(airport => {
        const point = coordinates(airport.lat, airport.lon);
        const code = str(airport.iata);
        return point && /^[A-Z]{3}$/.test(code)
          ? [{ ...point, code, name: str(airport.name), city: str(airport.city) }] : [];
      });
  }

  async flights(input: { origin: string; destination: string; date: string; adults: number; currency: string }) {
    const { adults, currency, ...leg } = input;
    return rows(await this.request('/flights/rates', {}, { adults, currency, legs: [leg] }))
      .flatMap(group => rows(group.journeys)).flatMap(journey => {
        const segments = rows(journey.segments);
        const first = segments[0];
        const last = segments.at(-1);
        if (!first || !last) return [];
        const prices = rows(journey.offers).map(offer => object(object(offer.pricing).display))
          .filter(price => price.currency === currency && num(price.total) !== null);
        if (!prices.length) return [];
        return [{
          price: Math.min(...prices.map(price => num(price.total)!)), currency,
          airline: str(object(first.carrier).marketingName),
          origin: str(first.originCode), destination: str(last.destinationCode),
          departure: str(first.departureTime), arrival: str(last.arrivalTime),
          durationMinutes: num(object(journey.totalDuration).minutes),
          stops: segments.length - 1 + segments.reduce((sum, segment) => sum + (num(segment.stopCount) ?? 0), 0),
        }];
      }).sort((a, b) => a.price - b.price).slice(0, 20);
  }
}
