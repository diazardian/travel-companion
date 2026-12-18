# Nitikara — Smart Travel Companion Monorepo

Nitikara helps travelers navigate unfamiliar cities with confidence: budget stays anchored to your active homestay, step-by-step complex transit decoding (e.g., JR Trains), geo-triggered source-cited unwritten local rules, live local currency conversion, deterministic smart budget suggestions, and a context-aware Google Gemini travel companion.

## Monorepo Structure

- `apps/mobile/` — Flutter (`3.47.5`) mobile app (Android-first, iOS-ready, OpenStreetMap, Google Sign-In, SQLite offline cache)
- `apps/backend/` — Separated API server (`Bun` + `Hono` + `Drizzle ORM` + `PostgreSQL` + `Redis` + `Google Gemini API`)
- `infra/` — `docker-compose.yml` for staging/local (`postgres` + `redis` + `api`)
- `docs/figma-blueprint/` — Design tokens (`tokens.json`) and screen specifications (`FIGMA_BLUEPRINT.md`)

## Local & Staging Setup

### 1. Backend Environment (`apps/backend/.env`)
```env
PORT=3001
DATABASE_URL=postgres://diazardian@localhost:5432/nitikara
REDIS_URL=redis://localhost:6379
JWT_SECRET=replace_with_32char_secret
GOOGLE_CLIENT_IDS=
GEMINI_API_KEY=your_gemini_api_key
GEMINI_MODEL=gemini-3.5-flash
```
- `GeminiClient` automatically falls back to `gemini-3.5-flash-lite`, `gemini-3-flash-preview`, or `gemini-flash-latest` if the primary model experiences `503`/`429` capacity spikes.

### 2. Run Backend (Local Dev or Docker Staging)
Local with PostgreSQL + Redis:
```bash
cd apps/backend
bun install
bunx drizzle-kit push
bun run db:seed
bun run dev
```

Docker Staging (API + Postgres + Redis):
```bash
docker compose -f infra/docker-compose.yml up -d --build
```

### 3. Google Sign-In Setup (Android)
1. Create an **Android OAuth 2.0 Client ID** in Google Cloud Console:
   - Package name: `com.nitikara.nitikara`
   - Debug SHA-1: `98:C8:C2:16:50:CF:2F:F1:DE:BD:FB:F2:27:CB:18:9C:21:63:88:DE`
2. Create a **Web Application OAuth 2.0 Client ID** and pass it at build time and in backend `GOOGLE_CLIENT_IDS`:
```bash
cd apps/mobile
flutter run --dart-define=API_BASE_URL=http://127.0.0.1:3001 --dart-define=GOOGLE_SERVER_CLIENT_ID=YOUR_WEB_CLIENT_ID.apps.googleusercontent.com
```
For physical Android USB testing against local backend:
```bash
adb reverse tcp:3001 tcp:3001
```

### Nuitée dan peta Nitikara

- Isi `NUITEE_API_KEY` di `apps/backend/.env`. Untuk Docker Compose, teruskan key melalui environment Compose. Pastikan akses Flights tersedia pada akun Nuitée. Pencarian Nuitée tersedia setelah pengguna masuk ke Nitikara.
- Peta Home dan Transit menggunakan MapLibre dan OpenFreeMap. Build Flutter dapat memakai peta ini tanpa key atau konfigurasi billing. Peta perlu koneksi internet untuk memuat data OpenFreeMap.
- Peta Home menampilkan anchor, kelompok pin hotel, dan harga hotel jika tersedia. Tombol rute membuka Google Maps melalui Maps URLs.
- Untuk menguji alurnya, masuk ke aplikasi, pilih destinasi, lalu jadikan salah satu penginapan sebagai anchor. Cek tarif hotel dengan tanggal dan jumlah tamu atau pilih bandara asal dan kedatangan dari **Penerbangan ke sekitar anchor**.
- Atraksi disembunyikan secara default. Untuk mengaktifkannya kembali saat akses Experiences tersedia, set `ENABLE_NUITEE_EXPERIENCES=true` di backend dan build Flutter dengan `--dart-define=ENABLE_NUITEE_EXPERIENCES=true`.
