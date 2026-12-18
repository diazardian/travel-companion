import { and, eq } from 'drizzle-orm';
import type { Database } from '../../db/client';
import { localRules, users } from '../../db/schema';
import { env } from '../../env';
import type { CacheClient } from '../../lib/cache';
import {
  currencyForCountry,
  haversineMeters,
  isOutsideHomeRegion,
  resolveKnownRegion,
} from '../../lib/geo';

export interface GeoDetectionResult {
  countryCode: string;
  city: string;
  currency: string;
  provider: 'osm_nominatim' | 'known_region' | 'fallback';
}

const SEVERITY_RANK: Record<string, number> = {
  critical: 0,
  important: 1,
  good_to_know: 2,
};

export class RulesService {
  constructor(
    private readonly db: Database,
    private readonly cache: CacheClient,
    private readonly fetchImpl: typeof fetch = fetch,
  ) {}

  async detectRegion(lat: number, lng: number): Promise<GeoDetectionResult> {
    const known = resolveKnownRegion({ lat, lng });
    if (known) {
      return {
        countryCode: known.countryCode,
        city: known.city,
        currency: known.currency,
        provider: 'known_region',
      };
    }

    const cacheKey = `geo:rev:${lat.toFixed(2)}:${lng.toFixed(2)}`;
    const cached = await this.cache.getJson<GeoDetectionResult>(cacheKey);
    if (cached) return cached;

    try {
      const url = `https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=${lat}&lon=${lng}&zoom=10`;
      const res = await this.fetchImpl(url, {
        headers: { 'User-Agent': env.OSM_USER_AGENT, Accept: 'application/json' },
        signal: AbortSignal.timeout(4000),
      });
      if (res.ok) {
        const body = (await res.json()) as {
          address?: {
            country_code?: string;
            city?: string;
            town?: string;
            state?: string;
          };
        };
        const countryCode = body.address?.country_code?.toUpperCase();
        const city =
          body.address?.city ?? body.address?.town ?? body.address?.state ?? 'Unknown Area';
        if (countryCode) {
          const detected: GeoDetectionResult = {
            countryCode,
            city,
            currency: currencyForCountry(countryCode),
            provider: 'osm_nominatim',
          };
          await this.cache.setJson(cacheKey, detected, 86_400);
          return detected;
        }
      }
    } catch {
      // Fall back cleanly.
    }

    return { countryCode: 'UNKNOWN', city: 'Unknown Area', currency: 'USD', provider: 'fallback' };
  }

  async checkGeoRules(params: {
    lat: number;
    lng: number;
    userId?: string;
    homeCountryCode?: string;
    homeCity?: string;
    homeLat?: number;
    homeLng?: number;
    category?: string;
  }) {
    let homeCountry = params.homeCountryCode ?? 'ID';
    let homeCity = params.homeCity ?? 'Jakarta';
    let homeLat = params.homeLat ?? -6.2088;
    let homeLng = params.homeLng ?? 106.8456;

    if (params.userId) {
      const user = await this.db.query.users.findFirst({ where: eq(users.id, params.userId) });
      if (user) {
        homeCountry = user.homeCountryCode;
        homeCity = user.homeCity;
        homeLat = user.homeLat;
        homeLng = user.homeLng;
      }
    }

    const detected = await this.detectRegion(params.lat, params.lng);
    const outsideHome = isOutsideHomeRegion({
      homeCountryCode: homeCountry,
      homeCity,
      homeLat,
      homeLng,
      detectedCountryCode: detected.countryCode,
      detectedCity: detected.city,
      currentLat: params.lat,
      currentLng: params.lng,
    });

    if (!outsideHome) {
      return {
        detected,
        homeRegion: { countryCode: homeCountry, city: homeCity },
        isOutsideHome: false,
        totalActiveRules: 0,
        rules: [],
      };
    }

    const allCountryRules = await this.db
      .select()
      .from(localRules)
      .where(
        and(
          eq(localRules.countryCode, detected.countryCode),
          eq(localRules.isVerified, true),
        ),
      );

    const matched = allCountryRules
      .map((rule) => {
        const distanceMeters = Math.round(
          haversineMeters(
            { lat: params.lat, lng: params.lng },
            { lat: rule.centerLat, lng: rule.centerLng },
          ),
        );
        return { rule, distanceMeters };
      })
      .filter(({ rule, distanceMeters }) => {
        const withinRadius =
          rule.regionName.toLowerCase() === 'national' || distanceMeters <= rule.radiusMeters;
        if (!withinRadius) return false;
        if (params.category && params.category !== 'all') {
          return rule.category === params.category;
        }
        return true;
      })
      .sort((a, b) => {
        const rankDiff =
          (SEVERITY_RANK[a.rule.severity] ?? 9) - (SEVERITY_RANK[b.rule.severity] ?? 9);
        return rankDiff !== 0 ? rankDiff : a.distanceMeters - b.distanceMeters;
      })
      .map(({ rule, distanceMeters }) => ({
        ...rule,
        distanceMeters,
      }));

    return {
      detected,
      homeRegion: { countryCode: homeCountry, city: homeCity },
      isOutsideHome: true,
      totalActiveRules: matched.length,
      rules: matched,
    };
  }

  async getCountryOfflinePack(countryCode: string) {
    const code = countryCode.trim().toUpperCase();
    const rules = await this.db
      .select()
      .from(localRules)
      .where(and(eq(localRules.countryCode, code), eq(localRules.isVerified, true)));

    rules.sort((a, b) => (SEVERITY_RANK[a.severity] ?? 9) - (SEVERITY_RANK[b.severity] ?? 9));
    return {
      countryCode: code,
      generatedAt: new Date().toISOString(),
      count: rules.length,
      rules,
    };
  }
}
