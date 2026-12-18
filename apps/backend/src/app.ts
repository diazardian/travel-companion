import { Scalar } from '@scalar/hono-api-reference';
import { sql } from 'drizzle-orm';
import { Hono } from 'hono';
import { cors } from 'hono/cors';
import type { Database } from './db/client';
import type { CacheClient } from './lib/cache';
import { GeminiClient } from './lib/gemini';
import type { GoogleTokenVerifier } from './lib/google_auth';
import { createAuthRoutes } from './modules/auth/routes';
import { createCompanionRoutes } from './modules/companion/routes';
import { CompanionService } from './modules/companion/service';
import { createCurrencyRoutes } from './modules/currency/routes';
import { CurrencyService } from './modules/currency/service';
import { env } from './env';
import { NuiteeClient } from './modules/discovery/nuitee';
import { createDiscoveryRoutes } from './modules/discovery/routes';
import { createFinanceRoutes } from './modules/finance/routes';
import { FinanceService } from './modules/finance/service';
import { createRulesRoutes } from './modules/rules/routes';
import { RulesService } from './modules/rules/service';
import { createStaysRoutes } from './modules/stays/routes';
import { StaysService } from './modules/stays/service';
import { createTransitRoutes } from './modules/transit/routes';
import { TransitService } from './modules/transit/service';
import { createTripsRoutes } from './modules/trips/routes';

export interface AppDependencies {
  db: Database;
  cache: CacheClient;
  fetchImpl?: typeof fetch;
  geminiApiKey?: string;
  nuiteeApiKey?: string;
  verifyGoogleToken?: GoogleTokenVerifier;
}

const OPENAPI_SPEC = {
  openapi: '3.1.0',
  info: {
    title: 'Nitikara Travel Companion API',
    version: '0.1.0',
    description:
      'Separated Hono + Drizzle ORM backend for Nitikara: Geo Unwritten Rules, Budget Stays & Stay Anchors, OSM/JR Transit Decoder, Live Kurs, Smart Budget Advisor, and Gemini AI Companion.',
  },
  paths: {
    '/health': { get: { summary: 'Health & DB readiness check' } },
    '/api/v1/auth/register': { post: { summary: 'Register traveler account with home region' } },
    '/api/v1/auth/login': { post: { summary: 'Authenticate and receive JWT' } },
    '/api/v1/auth/google': { post: { summary: 'Authenticate via Google ID token' } },
    '/api/v1/auth/profile': { patch: { summary: 'Update home region & currency preferences' } },
    '/api/v1/trips/active': { get: { summary: 'Get active trip and Stay Anchor' } },
    '/api/v1/trips/{tripId}/stay-anchor': { post: { summary: 'Set primary Stay Anchor' } },
    '/api/v1/discovery/places': { get: { summary: 'Find destinations with Nuitée Places' } },
    '/api/v1/discovery/places/{id}': { get: { summary: 'Resolve destination coordinates' } },
    '/api/v1/discovery/activities': { get: { summary: 'Find activities around the anchor' } },
    '/api/v1/discovery/airports': { get: { summary: 'Find airports by city or code' } },
    '/api/v1/discovery/flights': { post: { summary: 'Search one-way flight fares' } },
    '/api/v1/stays/budget': { get: { summary: 'Search hotels near the anchor with curated and OSM fallback' } },
    '/api/v1/rules/check': { get: { summary: 'Geo-check unwritten rules outside home region' } },
    '/api/v1/rules/pack/{countryCode}': { get: { summary: 'Download offline rules pack' } },
    '/api/v1/transit/decode': { post: { summary: 'Decode complex JR/Metro transit step-by-step' } },
    '/api/v1/currency/live': { get: { summary: 'Get live exchange rate with Redis/DB fallback' } },
    '/api/v1/finance/expenses': { post: { summary: 'Log travel expense in local currency' } },
    '/api/v1/finance/summary/{tripId}': { get: { summary: 'Budget burn-rate & smart suggestions' } },
    '/api/v1/companion/chat': { post: { summary: 'Context-aware Gemini travel companion' } },
  },
};

export function createApp(deps: AppDependencies) {
  const app = new Hono();

  app.use('*', cors());
  app.onError((err, c) => {
    return c.json(
      {
        error: 'Internal server error',
        message: process.env.NODE_ENV === 'production' ? undefined : err.message,
      },
      500,
    );
  });

  const fetchImpl = deps.fetchImpl ?? fetch;
  const gemini = new GeminiClient(deps.geminiApiKey);
  const currencyService = new CurrencyService(deps.db, deps.cache, fetchImpl);
  const rulesService = new RulesService(deps.db, deps.cache, fetchImpl);
  const nuitee = new NuiteeClient(deps.nuiteeApiKey ?? env.NUITEE_API_KEY, fetchImpl);
  const staysService = new StaysService(deps.db, deps.cache, currencyService, fetchImpl, nuitee);
  const financeService = new FinanceService(deps.db, currencyService);
  const transitService = new TransitService(
    deps.db,
    deps.cache,
    currencyService,
    gemini,
    fetchImpl,
  );
  const companionService = new CompanionService(
    deps.db,
    gemini,
    rulesService,
    staysService,
    financeService,
    currencyService,
    nuitee,
  );

  app.get('/health', async (c) => {
    try {
      await deps.db.execute(sql`SELECT 1`);
      return c.json({
        status: 'ok',
        service: 'nitikara-backend',
        geminiConfigured: gemini.isConfigured,
        timestamp: new Date().toISOString(),
      });
    } catch (err) {
      return c.json(
        {
          status: 'degraded',
          error: err instanceof Error ? err.message : 'Database check failed',
        },
        503,
      );
    }
  });

  app.get('/openapi.json', (c) => c.json(OPENAPI_SPEC));
  app.get('/docs', Scalar({ url: '/openapi.json' }));

  app.route('/api/v1/auth', createAuthRoutes(deps.db, deps.verifyGoogleToken));
  app.route('/api/v1/trips', createTripsRoutes(deps.db, gemini));
  app.route('/api/v1/discovery', createDiscoveryRoutes(nuitee, env.ENABLE_NUITEE_EXPERIENCES, fetchImpl));
  app.route('/api/v1/stays', createStaysRoutes(staysService));
  app.route('/api/v1/rules', createRulesRoutes(rulesService));
  app.route('/api/v1/transit', createTransitRoutes(transitService));
  app.route('/api/v1/currency', createCurrencyRoutes(currencyService));
  app.route('/api/v1/finance', createFinanceRoutes(financeService));
  app.route('/api/v1/companion', createCompanionRoutes(companionService));

  return app;
}
