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
  }) {
    const region = resolveKnownRegion({ lat: params.originLat, lng: params.originLng });
    const countryCode = region?.countryCode ?? 'JP';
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

    const fx = await this.currencyService
      .getLiveRate(localCurrency, params.homeCurrency)
      .catch(() => null);

    if (bestCorridor) {
      const totalFareHome = fx ? Math.round(bestCorridor.totalFareLocal * fx.rate) : null;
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
        steps: bestCorridor.steps,
        sourceUrl: bestCorridor.sourceUrl,
      };
    }

    // Query nearby OSM transit stations + walking time estimate via OSRM/Haversine
    const [originStations, destStations] = await Promise.all([
      this.findNearbyOsmStations(params.originLat, params.originLng),
      this.findNearbyOsmStations(params.destLat, params.destLng),
    ]);

    const directMeters = haversineMeters(
      { lat: params.originLat, lng: params.originLng },
      { lat: params.destLat, lng: params.destLng },
    );

    const originStationLabel = originStations[0]?.name ?? `${params.originName} Station`;
    const destStationLabel = destStations[0]?.name ?? `${params.destName} Station`;

    // Ask Gemini to translate OSM stations & route context into crystal-clear step cards when configured.
    const geminiDecoded = await this.gemini.generateJson({
      systemInstruction:
        'You are Nitikara Transit Decoder. Explain complex rail/metro/bus routes simply for first-time travelers. Highlight platform checks, local vs rapid train warnings, IC card usage, and exit gates. Return valid JSON only.',
      userPrompt: JSON.stringify({
        countryCode,
        city: region?.city ?? 'Unknown',
        origin: { name: params.originName, nearestStations: originStations },
        destination: { name: params.destName, nearestStations: destStations },
        approxDistanceMeters: Math.round(directMeters),
        preference: params.preference,
        localCurrency,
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
        operatorName: originStations[0]?.operator ?? 'Local Rail / Metro',
        lineColorHex: geminiDecoded.steps.find((s) => s.mode !== 'walk')?.lineColorHex ?? '#3A86C8',
        totalDurationMin,
        totalFareLocal,
        currencyLocal: localCurrency,
        totalFareHome: fx ? Math.round(totalFareLocal * fx.rate) : null,
        homeCurrency: params.homeCurrency.toUpperCase(),
        icCardTip: geminiDecoded.icCardTip,
        passSuggestion: geminiDecoded.passSuggestion,
        steps: geminiDecoded.steps,
        sourceUrl: `https://www.openstreetmap.org/directions?engine=fossgis_osrm_foot&route=${params.originLat}%2C${params.originLng}%3B${params.destLat}%2C${params.destLng}`,
      };
    }

    // Deterministic OSM station-guided fallback
    const walkToStationMin = Math.max(
      3,
      Math.round((originStations[0]?.distanceMeters ?? 400) / 75),
    );
    const transitDurationMin = Math.max(8, Math.round(directMeters / 480));
    const walkFromStationMin = Math.max(
      3,
      Math.round((destStations[0]?.distanceMeters ?? 450) / 75),
    );
    const estimatedFareLocal = countryCode === 'JP' ? 220 : countryCode === 'SG' ? 2 : 35;

    const fallbackSteps: TransitStep[] = [
      {
        order: 1,
        mode: 'walk',
        lineName: 'Walk via OpenStreetMap footpath',
        lineColorHex: '#7A828C',
        instruction: `Berjalan dari ${params.originName} menuju ${originStationLabel}.`,
        durationMin: walkToStationMin,
        fareLocal: 0,
      },
      {
        order: 2,
        mode: 'rail',
        lineName: originStations[0]?.operator
          ? `${originStations[0].operator} (${originStationLabel})`
          : 'Local Rail / Metro Line',
        lineColorHex: '#3A86C8',
        instruction: `Naik kereta/metro dari ${originStationLabel} menuju ${destStationLabel}. Cocokkan nomor peron dan arah tujuan akhir di papan LED sebelum naik.`,
        platformHint: 'Cek papan elektronik warna jalur & arah terminal akhir',
        trainTypeWarning:
          'Pastikan kereta berhenti di stasiun tujuan (pilih Local jika stasiun kecil dilewati Express).',
        exitGate: `Ikuti papan keluar terdekat ke ${params.destName}`,
        durationMin: transitDurationMin,
        fareLocal: estimatedFareLocal,
      },
      {
        order: 3,
        mode: 'walk',
        lineName: 'Final walk',
        lineColorHex: '#7A828C',
        instruction: `Keluar dari ${destStationLabel} dan jalan kaki menuju ${params.destName}.`,
        durationMin: walkFromStationMin,
        fareLocal: 0,
      },
    ];

    return {
      decoderMode: 'osm_station_guide',
      countryCode,
      city: region?.city ?? params.destName,
      title: `${params.originName} -> ${params.destName}`,
      operatorName: originStations[0]?.operator ?? 'OSM Local Transit',
      lineColorHex: '#3A86C8',
      totalDurationMin: walkToStationMin + transitDurationMin + walkFromStationMin,
      totalFareLocal: estimatedFareLocal,
      currencyLocal: localCurrency,
      totalFareHome: fx ? Math.round(estimatedFareLocal * fx.rate) : null,
      homeCurrency: params.homeCurrency.toUpperCase(),
      icCardTip:
        countryCode === 'JP'
          ? 'Gunakan kartu IC (Suica/PASMO/ICOCA) agar tidak bingung membeli tiket kertas antar operator.'
          : 'Gunakan kartu transport tap/contactless lokal untuk tarif lebih hemat dan cepat.',
      passSuggestion:
        params.preference === 'cheapest'
          ? 'Bandingkan total perjalanan harian: jika naik >4x hari ini, cek 1-Day Pass operator lokal.'
          : 'Prioritaskan jalur langsung untuk mengurangi risiko salah peron saat pindah kereta.',
      steps: fallbackSteps,
      sourceUrl: `https://www.openstreetmap.org/directions?engine=fossgis_osrm_foot&route=${params.originLat}%2C${params.originLng}%3B${params.destLat}%2C${params.destLng}`,
    };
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
