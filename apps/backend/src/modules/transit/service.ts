import { and, eq } from 'drizzle-orm';
import { z } from 'zod';
import type { Database } from '../../db/client';
import { type TransitStep, transitCorridors } from '../../db/schema';
import { env } from '../../env';
import type { CacheClient } from '../../lib/cache';
import type { GeminiClient } from '../../lib/gemini';
import { currencyForCountry, haversineMeters, resolveKnownRegion } from '../../lib/geo';
import type { CurrencyService } from '../currency/service';

interface NearbyStation {
  name: string;
  operator: string;
  lat: number;
  lng: number;
  distanceMeters: number;
}

export interface RoutePoint {
  lat: number;
  lng: number;
}

export interface RouteWaypoint {
  name: string;
  lat: number;
  lng: number;
  kind: 'origin' | 'station' | 'destination';
  stepOrder: number;
}

const GeminiTransitResponseSchema = z.object({
  summary: z.string(),
  icCardTip: z.string(),
  passSuggestion: z.string(),
  steps: z.array(
    z.object({
      order: z.number().int().positive(),
      mode: z.enum(['walk', 'rail', 'metro', 'bus', 'ferry']),
      lineName: z.string(),
      lineColorHex: z.string(),
      instruction: z.string(),
      platformHint: z.string().optional(),
      trainTypeWarning: z.string().optional(),
      exitGate: z.string().optional(),
      durationMin: z.number().int().nonnegative(),
      fareLocal: z.number().nonnegative(),
    }),
  ),
});

export class TransitService {
  constructor(
    private readonly db: Database,
    private readonly cache: CacheClient,
    private readonly currencyService: CurrencyService,
    private readonly gemini: GeminiClient,
    private readonly fetchImpl: typeof fetch = fetch,
  ) {}

  async listCuratedCorridors(countryCode?: string, city?: string) {
    const conditions = [];
    if (countryCode) conditions.push(eq(transitCorridors.countryCode, countryCode.toUpperCase()));
    if (city) conditions.push(eq(transitCorridors.city, city));

    const rows =
      conditions.length > 0
        ? await this.db
            .select()
            .from(transitCorridors)
            .where(and(...conditions))
        : await this.db.select().from(transitCorridors);

    return rows.map((row) => ({
      ...row,
      totalFareLocal: Number(row.totalFareLocal),
    }));
  }

  async decodeTransitRoute(params: {
    originLat: number;
    originLng: number;
    originName: string;
    destLat: number;
    destLng: number;
    destName: string;
    homeCurrency: string;
    preference: 'cheapest' | 'fewest_transfers' | 'fastest';
    lang?: 'id' | 'en';
  }) {
    const isEn = params.lang === 'en';
    const region = resolveKnownRegion({ lat: params.originLat, lng: params.originLng });
    const countryCode = region?.countryCode ?? 'ID';
    const localCurrency = region?.currency ?? currencyForCountry(countryCode);

    const corridors = await this.listCuratedCorridors(countryCode);

    // Try matching curated corridor near origin & destination (<= 4.5 km each)
    let bestCorridor: (typeof corridors)[number] | null = null;
    let bestScore = Number.POSITIVE_INFINITY;
    for (const corridor of corridors) {
      const dOrigin = haversineMeters(
        { lat: params.originLat, lng: params.originLng },
        { lat: corridor.originLat, lng: corridor.originLng },
      );
      const dDest = haversineMeters(
        { lat: params.destLat, lng: params.destLng },
        { lat: corridor.destLat, lng: corridor.destLng },
      );
      const queryMatch =
        params.originName.toLowerCase().includes(corridor.originName.toLowerCase()) ||
        params.destName.toLowerCase().includes(corridor.destinationName.toLowerCase());

      if ((dOrigin <= 4500 && dDest <= 4500) || (queryMatch && dDest <= 15_000)) {
        const score = dOrigin + dDest;
        if (score < bestScore) {
          bestScore = score;
          bestCorridor = corridor;
        }
      }
    }

    const [fx, routePoints] = await Promise.all([
      this.currencyService.getLiveRate(localCurrency, params.homeCurrency).catch(() => null),
      this.fetchRouteGeometry([
        { lat: params.originLat, lng: params.originLng },
        { lat: params.destLat, lng: params.destLng },
      ]),
    ]);

    if (bestCorridor) {
      const totalFareHome = fx ? Math.round(bestCorridor.totalFareLocal * fx.rate) : null;
      const waypoints = this.buildWaypoints(
        params,
        { name: bestCorridor.originName, lat: bestCorridor.originLat, lng: bestCorridor.originLng },
        { name: bestCorridor.destinationName, lat: bestCorridor.destLat, lng: bestCorridor.destLng },
        bestCorridor.steps.length,
      );
      const enrichedSteps = this.attachCoordinatesToSteps(bestCorridor.steps, waypoints);
      return {
        decoderMode: 'curated_corridor',
        countryCode,
        city: bestCorridor.city,
        title: bestCorridor.title,
        operatorName: bestCorridor.operatorName,
        lineColorHex: bestCorridor.lineColorHex,
        totalDurationMin: bestCorridor.totalDurationMin,
        totalFareLocal: bestCorridor.totalFareLocal,
        currencyLocal: bestCorridor.currencyLocal,
        totalFareHome,
        homeCurrency: params.homeCurrency.toUpperCase(),
        icCardTip: bestCorridor.icCardTip,
        passSuggestion: bestCorridor.passSuggestion,
        steps: enrichedSteps,
        routePoints,
        waypoints,
        sourceUrl: bestCorridor.sourceUrl,
      };
    }

    // Query nearby OSM transit stations
    const [originStations, destStations] = await Promise.all([
      this.findNearbyOsmStations(params.originLat, params.originLng),
      this.findNearbyOsmStations(params.destLat, params.destLng),
    ]);

    const directMeters = haversineMeters(
      { lat: params.originLat, lng: params.originLng },
      { lat: params.destLat, lng: params.destLng },
    );

    const originStation = originStations[0];
    const destStation = destStations[0];
    const originStationLabel = originStation?.name ?? `${params.originName} Station`;
    const destStationLabel = destStation?.name ?? `${params.destName} Station`;

    // Build detailed geometry via stations if found
    const multiVia: RoutePoint[] = [{ lat: params.originLat, lng: params.originLng }];
    if (originStation) multiVia.push({ lat: originStation.lat, lng: originStation.lng });
    if (destStation && destStation.name !== originStation?.name) {
      multiVia.push({ lat: destStation.lat, lng: destStation.lng });
    }
    multiVia.push({ lat: params.destLat, lng: params.destLng });
    const detailedRoutePoints =
      multiVia.length > 2 ? await this.fetchRouteGeometry(multiVia) : routePoints;

    const waypoints = this.buildWaypoints(
      params,
      originStation
        ? { name: originStation.name, lat: originStation.lat, lng: originStation.lng }
        : null,
      destStation
        ? { name: destStation.name, lat: destStation.lat, lng: destStation.lng }
        : null,
      3,
    );

    // Ask Gemini to translate OSM stations & route context into crystal-clear step cards
    const geminiDecoded = await this.gemini.generateJson({
      systemInstruction: `You are Nitikara Transit Decoder. Explain complex rail/metro/bus routes simply for first-time travelers in ${isEn ? 'English' : 'Bahasa Indonesia'}. Highlight platform checks, local vs rapid train warnings, IC card usage, and exit gates. Return valid JSON only.`,
      userPrompt: JSON.stringify({
        countryCode,
        city: region?.city ?? 'Unknown',
        origin: { name: params.originName, nearestStations: originStations },
        destination: { name: params.destName, nearestStations: destStations },
        approxDistanceMeters: Math.round(directMeters),
        preference: params.preference,
        localCurrency,
        language: isEn ? 'en' : 'id',
      }),
      schema: GeminiTransitResponseSchema,
    });

    if (geminiDecoded && geminiDecoded.steps.length > 0) {
      const totalDurationMin = geminiDecoded.steps.reduce((acc, s) => acc + s.durationMin, 0);
      const totalFareLocal = geminiDecoded.steps.reduce((acc, s) => acc + s.fareLocal, 0);
      return {
        decoderMode: 'osm_gemini_decoded',
        countryCode,
        city: region?.city ?? params.destName,
        title: `${params.originName} -> ${params.destName}`,
        operatorName: originStation?.operator ?? 'Local Rail / Metro',
        lineColorHex: geminiDecoded.steps.find((s) => s.mode !== 'walk')?.lineColorHex ?? '#1D5B9E',
        totalDurationMin,
        totalFareLocal,
        currencyLocal: localCurrency,
        totalFareHome: fx ? Math.round(totalFareLocal * fx.rate) : null,
        homeCurrency: params.homeCurrency.toUpperCase(),
        icCardTip: geminiDecoded.icCardTip,
        passSuggestion: geminiDecoded.passSuggestion,
        steps: this.attachCoordinatesToSteps(geminiDecoded.steps, waypoints),
        routePoints: detailedRoutePoints,
        waypoints,
        sourceUrl: `https://www.openstreetmap.org/directions?engine=fossgis_osrm_foot&route=${params.originLat}%2C${params.originLng}%3B${params.destLat}%2C${params.destLng}`,
      };
    }

    // Deterministic OSM station-guided fallback (bilingual)
    const walkToStationMin = Math.max(
      3,
      Math.round((originStation?.distanceMeters ?? 400) / 75),
    );
    const transitDurationMin = Math.max(8, Math.round(directMeters / 480));
    const walkFromStationMin = Math.max(
      3,
      Math.round((destStation?.distanceMeters ?? 450) / 75),
    );
    const estimatedFareLocal =
      countryCode === 'JP'
        ? 220
        : countryCode === 'SG'
          ? 2
          : countryCode === 'ID'
            ? 5000
            : 35;

    const fallbackSteps: TransitStep[] = [
      {
        order: 1,
        mode: 'walk',
        lineName: isEn ? 'Walk to nearest station' : 'Jalan kaki ke stasiun terdekat',
        lineColorHex: '#525866',
        instruction: isEn
          ? `Walk from ${params.originName} toward ${originStationLabel}.`
          : `Berjalan dari ${params.originName} menuju ${originStationLabel}.`,
        durationMin: walkToStationMin,
        fareLocal: 0,
        lat: originStation?.lat ?? params.originLat,
        lng: originStation?.lng ?? params.originLng,
      },
      {
        order: 2,
        mode: 'rail',
        lineName: originStation?.operator
          ? `${originStation.operator} (${originStationLabel})`
          : isEn
            ? 'Local Rail / Metro Line'
            : 'Jalur Kereta / Metro Lokal',
        lineColorHex: '#1D5B9E',
        instruction: isEn
          ? `Board the train or metro from ${originStationLabel} toward ${destStationLabel}. Match the platform number and terminal direction on the LED sign before boarding.`
          : `Naik kereta/metro dari ${originStationLabel} menuju ${destStationLabel}. Cocokkan nomor peron dan arah tujuan akhir di papan LED sebelum naik.`,
        platformHint: isEn
          ? 'Check the line color board & final terminal direction'
          : 'Cek papan elektronik warna jalur & arah terminal akhir',
        trainTypeWarning: isEn
          ? 'Verify the train stops at your destination (choose Local if Express skips smaller stations).'
          : 'Pastikan kereta berhenti di stasiun tujuan (pilih Local jika stasiun kecil dilewati Express).',
        exitGate: isEn
          ? `Follow exit signs closest to ${params.destName}`
          : `Ikuti papan keluar terdekat ke ${params.destName}`,
        durationMin: transitDurationMin,
        fareLocal: estimatedFareLocal,
        lat: destStation?.lat ?? params.destLat,
        lng: destStation?.lng ?? params.destLng,
      },
      {
        order: 3,
        mode: 'walk',
        lineName: isEn ? 'Final walk to destination' : 'Jalan kaki ke tujuan',
        lineColorHex: '#525866',
        instruction: isEn
          ? `Exit ${destStationLabel} and walk to ${params.destName}.`
          : `Keluar dari ${destStationLabel} dan jalan kaki menuju ${params.destName}.`,
        durationMin: walkFromStationMin,
        fareLocal: 0,
        lat: params.destLat,
        lng: params.destLng,
      },
    ];

    return {
      decoderMode: 'osm_station_guide',
      countryCode,
      city: region?.city ?? params.destName,
      title: `${params.originName} -> ${params.destName}`,
      operatorName: originStation?.operator ?? 'OSM Local Transit',
      lineColorHex: '#1D5B9E',
      totalDurationMin: walkToStationMin + transitDurationMin + walkFromStationMin,
      totalFareLocal: estimatedFareLocal,
      currencyLocal: localCurrency,
      totalFareHome: fx ? Math.round(estimatedFareLocal * fx.rate) : null,
      homeCurrency: params.homeCurrency.toUpperCase(),
      icCardTip: isEn
        ? countryCode === 'JP'
          ? 'Tap a Suica, PASMO, or ICOCA card to switch lines seamlessly without paper tickets.'
          : 'Use a local contactless transit card for faster boarding and cheaper fares.'
        : countryCode === 'JP'
          ? 'Gunakan kartu IC (Suica/PASMO/ICOCA) agar tidak bingung membeli tiket kertas antar operator.'
          : 'Gunakan kartu transport tap/contactless lokal untuk tarif lebih hemat dan cepat.',
      passSuggestion: isEn
        ? params.preference === 'cheapest'
          ? 'If you ride more than 4 times today, compare single fares with a local 1-Day Pass.'
          : 'Prioritize direct routes to minimize transfer mistakes at busy interchanges.'
        : params.preference === 'cheapest'
          ? 'Bandingkan total perjalanan harian: jika naik >4x hari ini, cek 1-Day Pass operator lokal.'
          : 'Prioritaskan jalur langsung untuk mengurangi risiko salah peron saat pindah kereta.',
      steps: fallbackSteps,
      routePoints: detailedRoutePoints,
      waypoints,
      sourceUrl: `https://www.openstreetmap.org/directions?engine=fossgis_osrm_foot&route=${params.originLat}%2C${params.originLng}%3B${params.destLat}%2C${params.destLng}`,
    };
  }

  private buildWaypoints(
    params: { originLat: number; originLng: number; originName: string; destLat: number; destLng: number; destName: string },
    originStation: { name: string; lat: number; lng: number } | null,
    destStation: { name: string; lat: number; lng: number } | null,
    totalSteps: number,
  ): RouteWaypoint[] {
    const pts: RouteWaypoint[] = [
      {
        name: params.originName,
        lat: params.originLat,
        lng: params.originLng,
        kind: 'origin',
        stepOrder: 1,
      },
    ];
    if (originStation) {
      pts.push({
        name: originStation.name,
        lat: originStation.lat,
        lng: originStation.lng,
        kind: 'station',
        stepOrder: Math.min(2, totalSteps),
      });
    }
    if (destStation && destStation.name !== originStation?.name) {
      pts.push({
        name: destStation.name,
        lat: destStation.lat,
        lng: destStation.lng,
        kind: 'station',
        stepOrder: Math.max(2, totalSteps - 1),
      });
    }
    pts.push({
      name: params.destName,
      lat: params.destLat,
      lng: params.destLng,
      kind: 'destination',
      stepOrder: totalSteps,
    });
    return pts;
  }

  private attachCoordinatesToSteps(steps: TransitStep[], waypoints: RouteWaypoint[]): TransitStep[] {
    if (waypoints.length === 0) return steps;
    return steps.map((step, idx) => {
      if (step.lat !== undefined && step.lng !== undefined) return step;
      const ratio = steps.length <= 1 ? 1 : idx / (steps.length - 1);
      const wpIdx = Math.min(waypoints.length - 1, Math.round(ratio * (waypoints.length - 1)));
      const wp = waypoints[wpIdx];
      return { ...step, lat: wp.lat, lng: wp.lng };
    });
  }

  private async fetchRouteGeometry(viaPoints: RoutePoint[]): Promise<RoutePoint[]> {
    if (viaPoints.length < 2) return viaPoints;
    const coords = viaPoints.map((p) => `${p.lng.toFixed(5)},${p.lat.toFixed(5)}`).join(';');
    const cacheKey = `osrm:geom:${coords}`;
    const cached = await this.cache.getJson<RoutePoint[]>(cacheKey);
    if (cached && cached.length >= 2) return cached;

    try {
      const url = `${env.OSRM_BASE_URL}/route/v1/driving/${coords}?overview=simplified&geometries=geojson`;
      const res = await this.fetchImpl(url, {
        headers: { 'User-Agent': env.OSM_USER_AGENT },
        signal: AbortSignal.timeout(3500),
      });
      if (res.ok) {
        const json = (await res.json()) as {
          routes?: Array<{ geometry?: { coordinates?: Array<[number, number]> } }>;
        };
        const rawCoords = json.routes?.[0]?.geometry?.coordinates;
        if (rawCoords && rawCoords.length >= 2) {
          const points = rawCoords.map(([lng, lat]) => ({ lat, lng }));
          await this.cache.setJson(cacheKey, points, 3600);
          return points;
        }
      }
    } catch {
      // Fallback cleanly to interpolated polyline between waypoints
    }
    return viaPoints;
  }

  private async findNearbyOsmStations(lat: number, lng: number): Promise<NearbyStation[]> {
    const cacheKey = `osm:stations:${lat.toFixed(3)}:${lng.toFixed(3)}`;
    const cached = await this.cache.getJson<NearbyStation[]>(cacheKey);
    if (cached) return cached;

    const query = `[out:json][timeout:4];(node["railway"="station"](around:1500,${lat},${lng});node["station"="subway"](around:1500,${lat},${lng}););out 5;`;
    try {
      const res = await this.fetchImpl('https://overpass-api.de/api/interpreter', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/x-www-form-urlencoded',
          'User-Agent': env.OSM_USER_AGENT,
        },
        body: `data=${encodeURIComponent(query)}`,
        signal: AbortSignal.timeout(4000),
      });
      if (!res.ok) return [];
      const json = (await res.json()) as {
        elements?: Array<{ lat: number; lon: number; tags?: Record<string, string> }>;
      };
      const stations: NearbyStation[] = [];
      for (const el of json.elements ?? []) {
        const name = el.tags?.['name:en'] ?? el.tags?.name;
        if (!name) continue;
        stations.push({
          name,
          operator: el.tags?.operator ?? el.tags?.network ?? 'Local Transit',
          lat: el.lat,
          lng: el.lon,
          distanceMeters: Math.round(haversineMeters({ lat, lng }, { lat: el.lat, lng: el.lon })),
        });
      }
      stations.sort((a, b) => a.distanceMeters - b.distanceMeters);
      await this.cache.setJson(cacheKey, stations, 86_400);
      return stations;
    } catch {
      return [];
    }
  }
}
