import { z } from 'zod';

const EnvSchema = z.object({
  PORT: z.coerce.number().int().positive().default(3001),
  NODE_ENV: z.enum(['development', 'test', 'production']).default('development'),
  DATABASE_URL: z
    .string()
    .min(1)
    .default('postgres://diazardian@localhost:5432/nitikara'),
  REDIS_URL: z.string().default('redis://localhost:6379'),
  JWT_SECRET: z
    .string()
    .min(16)
    .default('nitikara_dev_secret_change_me_in_production_32chars'),
  NUITEE_API_KEY: z.string().trim().default(''),
  ENABLE_NUITEE_EXPERIENCES: z.enum(['true', 'false']).default('false').transform(value => value === 'true'),
  GOOGLE_CLIENT_IDS: z.string().optional().default(''),
  GEMINI_API_KEY: z.string().optional().default(''),
  GEMINI_MODEL: z.string().default('gemini-3.5-flash-lite'),
  OSM_USER_AGENT: z
    .string()
    .default('NitikaraTravelCompanion/0.1 (contact@nitikara.local)'),
  EXCHANGE_RATE_API_URL: z
    .string()
    .default('https://api.frankfurter.dev/v1'),
  EXCHANGE_RATE_FALLBACK_URL: z
    .string()
    .default('https://open.er-api.com/v6/latest'),
  EXCHANGE_RATE_CDN_URL: z
    .string()
    .default('https://cdn.jsdelivr.net/npm/@fawazahmed0/currency-api@latest/v1/currencies'),
  OSRM_BASE_URL: z
    .string()
    .default('https://router.project-osrm.org'),
  TTS_SERVICE_URL: z.string().trim().default(''),
  TTS_API_KEY: z.string().trim().default(''),
  KOINU_API_URL: z.string().trim().default(''),
});

export type AppEnv = z.infer<typeof EnvSchema>;

export function loadEnv(raw: Record<string, string | undefined> = process.env): AppEnv {
  return EnvSchema.parse(raw);
}

export const env = loadEnv();
