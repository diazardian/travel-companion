import { createApp } from './app';
import { db } from './db/client';
import { env } from './env';
import { cache } from './lib/cache';

const app = createApp({ db, cache });

console.log(`Nitikara backend listening on http://0.0.0.0:${env.PORT}`);
console.log(`API docs available at http://localhost:${env.PORT}/docs`);

export default {
  port: env.PORT,
  fetch: app.fetch,
};
