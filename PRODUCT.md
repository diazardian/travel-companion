# Nitikara — Product Truth

Nitikara is a bilingual (Indonesian & English) smart travel companion mobile app (Flutter + Bun/Hono/PostgreSQL/Redis/Gemini) that helps travelers from initial trip planning all the way through active on-the-ground travel guidance.

## Core User Journeys

1. **Flexible Trip Start (With or Without an Itinerary)**
   - **Already have a plan**: Upload or paste an itinerary in Nitikara's JSON/CSV/text format (template provided), attach booked flight tickets and booked hotels (booked hotels automatically become Stay Anchors).
   - **No plan yet**: Browse hotels & rates, nearby attractions, flights, and estimated trip budget, or ask Nitikara AI to generate a complete day-by-day itinerary and budget estimate.
2. **Planning Mode vs Travel Mode**
   - **Planning Mode**: Build itinerary, compare stays/attractions/flights, estimate budget, attach tickets & hotel vouchers.
   - **Travel Mode**: Active live companion view showing today's schedule (Now & Next), Stay Anchor shortcut, unwritten local rules alert, spontaneous meal/hangout AI recommendations, quick boarding passes, and interactive transit directions.
3. **Interactive Flights Experience**
   - Clean route picker with airport swap, passenger/cabin/date strip, live flight search (with Nuitée + built-in global airport fallback), flight details, and personal Boarding Pass / Booked Ticket manager.
4. **Interactive Transit Guide & Map**
   - Step-by-step rail/metro/walk decoder with real OSRM polyline route geometry, numbered station markers on MapLibre OpenFreeMap, tap-to-focus steps, local vs express warnings, exit gates, IC card tips, and live step-by-step checklist.
5. **Conversational AI Travel Buddy + Free Bilingual Voice**
   - Warm, natural companion powered by Gemini with full visibility into the user's active trip, itinerary, booked flights, Stay Anchors, budget, live FX, and unwritten rules.
   - Free speech-to-text and text-to-speech in Indonesian (`id-ID`) and English (`en-US`), plus optional self-hostable TTS server proxy (`TTS_SERVICE_URL`).
6. **Live Multi-Currency Exchange & Budget (Koinu-Ready)**
   - Live rates from free internet APIs (`open.er-api.com`, `@fawazahmed0/currency-api`, `frankfurter.dev`) across 160+ currencies without locking to JPY.
   - Trip budget pace, expense tracking, and a structured Koinu sync connector ready for future wallet integration.
7. **Profile, Offline Packs & Dual Themes**
   - Professional traveler profile with real stats, Light & Dark modes, ID/EN language switching, offline SQLite country rule packs, and GPS/location tools.
