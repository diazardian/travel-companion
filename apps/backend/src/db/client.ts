import { drizzle } from 'drizzle-orm/postgres-js';
import postgres from 'postgres';
import { env } from '../env';
import * as schema from './schema';

export function createDbConnection(connectionUrl: string = env.DATABASE_URL) {
  const client = postgres(connectionUrl, {
    max: 10,
    idle_timeout: 20,
    connect_timeout: 10,
  });
  const db = drizzle(client, { schema });
  return { client, db };
}

const defaultConnection = createDbConnection();
export const sqlClient = defaultConnection.client;
export const db = defaultConnection.db;
export type Database = typeof db;
