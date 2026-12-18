import Redis from 'ioredis';
import { env } from '../env';

export interface CacheClient {
  getJson<T>(key: string): Promise<T | null>;
  setJson<T>(key: string, value: T, ttlSeconds: number): Promise<void>;
  close(): Promise<void>;
}

/**
 * Uses Redis when reachable and falls back to an in-memory TTL store so
 * tests and offline local development stay resilient without hard crashes.
 */
export class ResilientCache implements CacheClient {
  private redis: Redis | null = null;
  private memory = new Map<string, { raw: string; expiresAt: number }>();

  constructor(redisUrl?: string) {
    if (!redisUrl || env.NODE_ENV === 'test') {
      return;
    }
    this.redis = new Redis(redisUrl, {
      lazyConnect: true,
      maxRetriesPerRequest: 1,
      enableOfflineQueue: false,
    });
    this.redis.on('error', () => {
      // Silently tolerate transient Redis disconnects; in-memory fallback takes over.
    });
  }

  async getJson<T>(key: string): Promise<T | null> {
    if (this.redis) {
      try {
        if (this.redis.status === 'wait') {
          await this.redis.connect();
        }
        const raw = await this.redis.get(key);
        if (raw) {
          return JSON.parse(raw) as T;
        }
      } catch {
        // Fall through to in-memory cache.
      }
    }

    const entry = this.memory.get(key);
    if (!entry) return null;
    if (Date.now() > entry.expiresAt) {
      this.memory.delete(key);
      return null;
    }
    return JSON.parse(entry.raw) as T;
  }

  async setJson<T>(key: string, value: T, ttlSeconds: number): Promise<void> {
    const raw = JSON.stringify(value);
    this.memory.set(key, { raw, expiresAt: Date.now() + ttlSeconds * 1000 });

    if (this.redis) {
      try {
        if (this.redis.status === 'wait') {
          await this.redis.connect();
        }
        await this.redis.set(key, raw, 'EX', ttlSeconds);
      } catch {
        // Memory cache already populated.
      }
    }
  }

  async close(): Promise<void> {
    if (this.redis) {
      try {
        await this.redis.quit();
      } catch {
        this.redis.disconnect();
      }
    }
  }
}

export const cache = new ResilientCache(env.REDIS_URL);
