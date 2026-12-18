import { drizzle } from 'drizzle-orm/postgres-js';
import postgres from 'postgres';
import { env } from '../env';
import * as schema from './schema';

export function createDbConnection(connectionUrl: string = env.DATABASE_URL) {
  let host = '';
  try {
    host = new URL(connectionUrl).hostname;
  } catch {
    host = '';
  }
  // Localhost and single-label hosts (e.g. Docker service "postgres") do not
  // use TLS; managed providers use a public hostname and require SSL.
  const isLocal = host === 'localhost' || host === '127.0.0.1' || host === '::1' || !host.includes('.');
  const client = postgres(connectionUrl, {
    max: 10,
    idle_timeout: 20,
    connect_timeout: 10,
    ssl: isLocal ? undefined : 'require',
  });
  const db = drizzle(client, { schema });
  return { client, db };
}

const defaultConnection = createDbConnection();
export const sqlClient = defaultConnection.client;
export const db = defaultConnection.db;
export type Database = typeof db;
