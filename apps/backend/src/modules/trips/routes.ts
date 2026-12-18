import { and, asc, desc, eq } from 'drizzle-orm';
import { Hono } from 'hono';
import { z } from 'zod';
import type { Database } from '../../db/client';
import { itineraryItems, stayAnchors, tripBookings, trips } from '../../db/schema';
import type { GeminiClient } from '../../lib/gemini';
import { type AuthVariables, requireAuth } from '../../middleware/auth';

const CreateTripSchema = z.object({
  title: z.string().min(2).max(120),
  destinationCountryCode: z.string().length(2),
  destinationCity: z.string().min(1).max(80),
  localCurrency: z.string().length(3),
  startDate: z.coerce.date(),
  endDate: z.coerce.date(),
  totalBudgetHome: z.coerce.number().positive(),
  mode: z.enum(['planning', 'travel']).default('planning'),
  travelersCount: z.coerce.number().int().min(1).max(20).default(1),
  isActive: z.boolean().default(true),
  stayAnchor: z
    .object({
      name: z.string().min(2).max(120),
      address: z.string().max(200).optional(),
      stayType: z.enum(['homestay', 'hostel', 'hotel']).default('homestay'),
      nightlyPriceLocal: z.coerce.number().nonnegative().optional(),
      lat: z.number().min(-90).max(90),
      lng: z.number().min(-180).max(180),
      externalUrl: z.string().url().optional(),
    })
    .optional(),
});

const UpdateTripSchema = z.object({
  title: z.string().min(2).max(120).optional(),
  destinationCountryCode: z.string().length(2).optional(),
  destinationCity: z.string().min(1).max(80).optional(),
  localCurrency: z.string().length(3).optional(),
  startDate: z.coerce.date().optional(),
  endDate: z.coerce.date().optional(),
  totalBudgetHome: z.coerce.number().positive().optional(),
  mode: z.enum(['planning', 'travel']).optional(),
  travelersCount: z.coerce.number().int().min(1).max(20).optional(),
});

const SetStayAnchorSchema = z.object({
  name: z.string().min(2).max(120),
  address: z.string().max(200).optional(),
  stayType: z.enum(['homestay', 'hostel', 'hotel']).default('homestay'),
  nightlyPriceLocal: z.coerce.number().nonnegative().optional(),
  currencyLocal: z.string().length(3).optional(),
  lat: z.number().min(-90).max(90),
  lng: z.number().min(-180).max(180),
  externalUrl: z.string().url().optional(),
});

const ItineraryItemInputSchema = z.object({
  dayNumber: z.coerce.number().int().min(1).max(60).default(1),
  dateLabel: z.string().max(40).optional(),
  startTime: z.string().max(20).default('09:00'),
  endTime: z.string().max(20).optional(),
  title: z.string().min(1).max(160),
  category: z.enum(['flight', 'stay', 'food', 'activity', 'transit', 'free']).default('activity'),
  locationName: z.string().max(160).optional(),
  lat: z.coerce.number().min(-90).max(90).optional(),
  lng: z.coerce.number().min(-180).max(180).optional(),
  estimatedCostLocal: z.coerce.number().nonnegative().optional(),
  currencyLocal: z.string().length(3).optional(),
  notes: z.string().max(600).optional(),
  isCompleted: z.boolean().optional(),
  sortOrder: z.coerce.number().int().min(0).optional(),
});

const ImportItinerarySchema = z.object({
  format: z.enum(['json', 'csv', 'text']).default('text'),
  content: z.string().min(3).max(20000),
  replaceExisting: z.boolean().default(false),
});

const BookingInputSchema = z.object({
  bookingType: z.enum(['flight', 'hotel']),
  title: z.string().min(1).max(160),
  provider: z.string().max(100).optional(),
  confirmationCode: z.string().max(60).optional(),
  originCode: z.string().max(10).optional(),
  destinationCode: z.string().max(10).optional(),
  departureTime: z.string().max(60).optional(),
  arrivalTime: z.string().max(60).optional(),
  checkInDate: z.string().max(40).optional(),
  checkOutDate: z.string().max(40).optional(),
  address: z.string().max(220).optional(),
  lat: z.coerce.number().min(-90).max(90).optional(),
  lng: z.coerce.number().min(-180).max(180).optional(),
  priceLocal: z.coerce.number().nonnegative().optional(),
  currencyLocal: z.string().length(3).optional(),
  rawDocumentText: z.string().max(10000).optional(),
  attachmentName: z.string().max(180).optional(),
  isAnchor: z.boolean().default(false),
});

const ParseBookingSchema = z.object({
  bookingType: z.enum(['flight', 'hotel']),
  rawText: z.string().min(5).max(12000),
  attachmentName: z.string().max(180).optional(),
});

const GeminiParsedItinerarySchema = z.object({
  items: z
    .array(
      z.object({
        dayNumber: z.coerce.number().int().min(1).catch(1),
        startTime: z.string().catch('09:00'),
        endTime: z.string().optional(),
        title: z.string().min(1),
        category: z.enum(['flight', 'stay', 'food', 'activity', 'transit', 'free']).catch('activity'),
        locationName: z.string().optional(),
        estimatedCostLocal: z.coerce.number().nonnegative().optional(),
        notes: z.string().optional(),
      }),
    )
    .max(60),
});

const GeminiParsedBookingSchema = z.object({
  title: z.string().min(1),
  provider: z.string().optional(),
  confirmationCode: z.string().optional(),
  originCode: z.string().optional(),
  destinationCode: z.string().optional(),
  departureTime: z.string().optional(),
  arrivalTime: z.string().optional(),
  checkInDate: z.string().optional(),
  checkOutDate: z.string().optional(),
  address: z.string().optional(),
  priceLocal: z.coerce.number().nonnegative().optional(),
  currencyLocal: z.string().optional(),
});

const ITINERARY_TEMPLATE_JSON = {
  tripTitle: 'Kyoto & Osaka 3-Day Trip',
  items: [
    {
      dayNumber: 1,
      startTime: '09:30',
      endTime: '11:00',
      title: 'Arrive at Kansai Airport & Take Haruka Express',
      category: 'flight',
      locationName: 'Kansai International Airport (KIX)',
      estimatedCostLocal: 2200,
      notes: 'Pick up ICOCA card at JR counter',
    },
    {
      dayNumber: 1,
      startTime: '14:00',
      title: 'Check in to Hotel & Drop Luggage',
      category: 'stay',
      locationName: 'Higashiyama, Kyoto',
      notes: 'Use as primary Stay Anchor',
    },
    {
      dayNumber: 1,
      startTime: '18:30',
      title: 'Evening Ramen & Gion Walk',
      category: 'food',
      locationName: 'Hanamikoji Street, Kyoto',
      estimatedCostLocal: 1400,
    },
  ],
};

const ITINERARY_TEMPLATE_CSV = [
  'day,time,category,title,location,cost,notes',
  '1,09:30,flight,Arrive at Airport,Kansai Airport (KIX),2200,Pick up transit IC card',
  '1,14:00,stay,Hotel Check-in,Higashiyama Kyoto,0,Primary Stay Anchor',
  '1,18:30,food,Local Dinner Walk,Gion District,1400,Try local ramen',
  '2,08:00,activity,Morning Temple Visit,Fushimi Inari Shrine,0,Go early to beat crowds',
].join('\n');

function parseDeterministicItinerary(format: 'json' | 'csv' | 'text', content: string) {
  const trimmed = content.trim();
  if (format === 'json' || trimmed.startsWith('{') || trimmed.startsWith('[')) {
    try {
      const raw = JSON.parse(trimmed) as unknown;
      const arr = Array.isArray(raw)
        ? raw
        : raw && typeof raw === 'object' && Array.isArray((raw as { items?: unknown[] }).items)
          ? (raw as { items: unknown[] }).items
          : [];
      const parsed = arr
        .map((entry) => ItineraryItemInputSchema.safeParse(entry))
        .filter((r) => r.success)
        .map((r) => r.data);
      if (parsed.length > 0) return parsed;
    } catch {
      // Fall through to CSV/text parsing
    }
  }

  const lines = trimmed
    .split(/\r?\n/)
    .map((l) => l.trim())
    .filter(Boolean);

  if (format === 'csv' || (lines.length >= 2 && lines[0].includes(','))) {
    const startIdx = lines[0].toLowerCase().includes('day') && lines[0].includes(',') ? 1 : 0;
    const out: Array<z.infer<typeof ItineraryItemInputSchema>> = [];
    for (let i = startIdx; i < lines.length; i++) {
      const cols = lines[i].split(',').map((c) => c.trim().replace(/^"|"$/g, ''));
      if (cols.length < 2) continue;
      const dayNum = Number.parseInt(cols[0], 10);
      const validDay = Number.isFinite(dayNum) && dayNum > 0 ? dayNum : 1;
      const time = /^\d{1,2}:\d{2}/.test(cols[1] ?? '') ? cols[1] : '09:00';
      const rawCat = (cols[2] ?? 'activity').toLowerCase();
      const cat = (['flight', 'stay', 'food', 'activity', 'transit', 'free'].includes(rawCat)
        ? rawCat
        : 'activity') as 'flight' | 'stay' | 'food' | 'activity' | 'transit' | 'free';
      const title = cols[3] || cols[2] || cols[1] || `Stop ${i + 1}`;
      const locationName = cols[4] || undefined;
      const cost = cols[5] ? Number.parseFloat(cols[5]) : undefined;
      const notes = cols[6] || undefined;
      out.push({
        dayNumber: validDay,
        startTime: time,
        title: title.slice(0, 160),
        category: cat,
        locationName,
        estimatedCostLocal: Number.isFinite(cost) ? cost : undefined,
        notes,
      });
    }
    if (out.length > 0) return out;
  }

  // Plain text / bullet list parser ("Day 1: ...", "09:00 - Visit ...")
  let currentDay = 1;
  const items: Array<z.infer<typeof ItineraryItemInputSchema>> = [];
  for (const line of lines) {
    const dayHeader = line.match(/^(?:day|hari)\s*(\d+)/i);
    if (dayHeader) {
      currentDay = Math.max(1, Number.parseInt(dayHeader[1], 10));
      const rest = line.replace(/^(?:day|hari)\s*\d+\s*[:.-]?\s*/i, '').trim();
      if (!rest) continue;
      items.push({
        dayNumber: currentDay,
        startTime: '09:00',
        title: rest.slice(0, 160),
        category: inferCategory(rest),
      });
      continue;
    }
    const clean = line.replace(/^[-*•\d.)]+\s*/, '').trim();
    if (!clean) continue;
    const timeMatch = clean.match(/^(\d{1,2}[:.]\d{2})\s*[-–:]?\s*(.+)$/);
    const startTime = timeMatch ? timeMatch[1].replace('.', ':') : '10:00';
    const title = (timeMatch ? timeMatch[2] : clean).trim();
    items.push({
      dayNumber: currentDay,
      startTime,
      title: title.slice(0, 160),
      category: inferCategory(title),
    });
  }
  return items;
}

function inferCategory(text: string): 'flight' | 'stay' | 'food' | 'activity' | 'transit' | 'free' {
  const t = text.toLowerCase();
  if (/flight|pesawat|airport|bandara|boarding|takeoff|landing/.test(t)) return 'flight';
  if (/hotel|homestay|hostel|check-?in|check-?out|penginapan|ryokan|villa/.test(t)) return 'stay';
  if (/eat|food|lunch|dinner|breakfast|ramen|cafe|coffee|makan|kuliner|restoran/.test(t)) return 'food';
  if (/train|metro|mrt|subway|bus|jr |station|stasiun|kereta|transit|ferry/.test(t)) return 'transit';
  return 'activity';
}

function parseBookingDeterministically(bookingType: 'flight' | 'hotel', rawText: string) {
  const pnrMatch = rawText.match(/\b(?:PNR|REF|BOOKING|CODE|KODE)[:\s#-]*([A-Z0-9]{5,8})\b/i);
  const routeMatch = rawText.match(/\b([A-Z]{3})\s*(?:->|→|to|-)\s*([A-Z]{3})\b/);
  const dateMatches = [...rawText.matchAll(/\b(20\d{2}-\d{2}-\d{2})\b/g)].map((m) => m[1]);
  const timeMatch = rawText.match(/\b(\d{1,2}:\d{2})\b/);
  const firstLine =
    rawText
      .split(/\r?\n/)
      .map((l) => l.trim())
      .find((l) => l.length > 2) ?? (bookingType === 'flight' ? 'Flight Ticket' : 'Hotel Booking');

  return {
    title:
      bookingType === 'flight' && routeMatch
        ? `Flight ${routeMatch[1]} -> ${routeMatch[2]}`
        : firstLine.slice(0, 120),
    provider: bookingType === 'flight' ? 'Uploaded Ticket' : 'Uploaded Booking',
    confirmationCode: pnrMatch?.[1]?.toUpperCase(),
    originCode: routeMatch?.[1],
    destinationCode: routeMatch?.[2],
    departureTime: dateMatches[0]
      ? `${dateMatches[0]}${timeMatch ? ` ${timeMatch[1]}` : ''}`
      : timeMatch?.[1],
    checkInDate: bookingType === 'hotel' ? dateMatches[0] : undefined,
    checkOutDate: bookingType === 'hotel' ? dateMatches[1] : undefined,
    address: bookingType === 'hotel' ? firstLine.slice(0, 180) : undefined,
  };
}

export function createTripsRoutes(db: Database, gemini?: GeminiClient) {
  const app = new Hono<{ Variables: AuthVariables }>();
  app.use('*', requireAuth);

  app.get('/itinerary-template', (c) => {
    return c.json({
      jsonTemplate: ITINERARY_TEMPLATE_JSON,
      csvTemplate: ITINERARY_TEMPLATE_CSV,
    });
  });

  app.get('/', async (c) => {
    const userId = c.get('userId');
    const userTrips = await db
      .select()
      .from(trips)
      .where(eq(trips.userId, userId))
      .orderBy(desc(trips.createdAt));

    const anchors = await db
      .select()
      .from(stayAnchors)
      .where(and(eq(stayAnchors.userId, userId), eq(stayAnchors.isPrimary, true)));

    const anchorByTrip = new Map(anchors.map((a) => [a.tripId, a]));
    const items = userTrips.map((t) => ({
      ...t,
      totalBudgetHome: Number(t.totalBudgetHome),
      primaryStay: anchorByTrip.get(t.id) ?? null,
    }));
    return c.json({ trips: items });
  });

  app.get('/active', async (c) => {
    const userId = c.get('userId');
    const activeTrip = await db.query.trips.findFirst({
      where: and(eq(trips.userId, userId), eq(trips.isActive, true)),
      orderBy: desc(trips.createdAt),
    });

    if (!activeTrip) {
      return c.json({ trip: null, primaryStay: null, itinerary: [], bookings: [] });
    }

    const [primaryStay, itinerary, bookings] = await Promise.all([
      db.query.stayAnchors.findFirst({
        where: and(eq(stayAnchors.tripId, activeTrip.id), eq(stayAnchors.isPrimary, true)),
      }),
      db
        .select()
        .from(itineraryItems)
        .where(eq(itineraryItems.tripId, activeTrip.id))
        .orderBy(asc(itineraryItems.dayNumber), asc(itineraryItems.sortOrder), asc(itineraryItems.startTime)),
      db
        .select()
        .from(tripBookings)
        .where(eq(tripBookings.tripId, activeTrip.id))
        .orderBy(desc(tripBookings.createdAt)),
    ]);

    return c.json({
      trip: { ...activeTrip, totalBudgetHome: Number(activeTrip.totalBudgetHome) },
      primaryStay: primaryStay ?? null,
      itinerary: itinerary.map((i) => ({
        ...i,
        estimatedCostLocal: i.estimatedCostLocal ? Number(i.estimatedCostLocal) : null,
      })),
      bookings: bookings.map((b) => ({
        ...b,
        priceLocal: b.priceLocal ? Number(b.priceLocal) : null,
      })),
    });
  });

  app.post('/', async (c) => {
    const userId = c.get('userId');
    const parsed = CreateTripSchema.safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) {
      return c.json({ error: 'Invalid trip data', details: parsed.error.flatten() }, 400);
    }

    const input = parsed.data;
    if (input.endDate < input.startDate) {
      return c.json({ error: 'endDate must be on or after startDate' }, 400);
    }

    const created = await db.transaction(async (tx) => {
      if (input.isActive) {
        await tx.update(trips).set({ isActive: false }).where(eq(trips.userId, userId));
      }

      const [trip] = await tx
        .insert(trips)
        .values({
          userId,
          title: input.title.trim(),
          destinationCountryCode: input.destinationCountryCode.toUpperCase(),
          destinationCity: input.destinationCity.trim(),
          localCurrency: input.localCurrency.toUpperCase(),
          startDate: input.startDate,
          endDate: input.endDate,
          totalBudgetHome: input.totalBudgetHome.toFixed(2),
          mode: input.mode,
          travelersCount: input.travelersCount,
          isActive: input.isActive,
        })
        .returning();

      let primaryStay: typeof stayAnchors.$inferSelect | null = null;
      if (input.stayAnchor) {
        const [anchor] = await tx
          .insert(stayAnchors)
          .values({
            tripId: trip.id,
            userId,
            name: input.stayAnchor.name.trim(),
            address: input.stayAnchor.address?.trim() ?? null,
            stayType: input.stayAnchor.stayType,
            nightlyPriceLocal:
              input.stayAnchor.nightlyPriceLocal !== undefined
                ? input.stayAnchor.nightlyPriceLocal.toFixed(2)
                : null,
            currencyLocal: input.localCurrency.toUpperCase(),
            lat: input.stayAnchor.lat,
            lng: input.stayAnchor.lng,
            externalUrl: input.stayAnchor.externalUrl ?? null,
            isPrimary: true,
          })
          .returning();
        primaryStay = anchor;
      }

      return { trip, primaryStay };
    });

    return c.json(
      {
        trip: { ...created.trip, totalBudgetHome: Number(created.trip.totalBudgetHome) },
        primaryStay: created.primaryStay,
      },
      201,
    );
  });

  app.patch('/:tripId', async (c) => {
    const userId = c.get('userId');
    const tripId = c.req.param('tripId');
    const parsed = UpdateTripSchema.safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) {
      return c.json({ error: 'Invalid trip update', details: parsed.error.flatten() }, 400);
    }

    const existing = await db.query.trips.findFirst({
      where: and(eq(trips.id, tripId), eq(trips.userId, userId)),
    });
    if (!existing) return c.json({ error: 'Trip not found' }, 404);

    const d = parsed.data;
    const [updated] = await db
      .update(trips)
      .set({
        ...(d.title ? { title: d.title.trim() } : {}),
        ...(d.destinationCountryCode ? { destinationCountryCode: d.destinationCountryCode.toUpperCase() } : {}),
        ...(d.destinationCity ? { destinationCity: d.destinationCity.trim() } : {}),
        ...(d.localCurrency ? { localCurrency: d.localCurrency.toUpperCase() } : {}),
        ...(d.startDate ? { startDate: d.startDate } : {}),
        ...(d.endDate ? { endDate: d.endDate } : {}),
        ...(d.totalBudgetHome !== undefined ? { totalBudgetHome: d.totalBudgetHome.toFixed(2) } : {}),
        ...(d.mode ? { mode: d.mode } : {}),
        ...(d.travelersCount !== undefined ? { travelersCount: d.travelersCount } : {}),
      })
      .where(and(eq(trips.id, tripId), eq(trips.userId, userId)))
      .returning();

    return c.json({
      trip: { ...updated, totalBudgetHome: Number(updated.totalBudgetHome) },
    });
  });

  app.post('/:tripId/stay-anchor', async (c) => {
    const userId = c.get('userId');
    const tripId = c.req.param('tripId');
    const parsed = SetStayAnchorSchema.safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) {
      return c.json({ error: 'Invalid stay anchor data', details: parsed.error.flatten() }, 400);
    }

    const trip = await db.query.trips.findFirst({
      where: and(eq(trips.id, tripId), eq(trips.userId, userId)),
    });
    if (!trip) {
      return c.json({ error: 'Trip not found' }, 404);
    }

    const input = parsed.data;
    const anchor = await db.transaction(async (tx) => {
      await tx
        .update(stayAnchors)
        .set({ isPrimary: false })
        .where(eq(stayAnchors.tripId, trip.id));

      const [inserted] = await tx
        .insert(stayAnchors)
        .values({
          tripId: trip.id,
          userId,
          name: input.name.trim(),
          address: input.address?.trim() ?? null,
          stayType: input.stayType,
          nightlyPriceLocal:
            input.nightlyPriceLocal !== undefined ? input.nightlyPriceLocal.toFixed(2) : null,
          currencyLocal: (input.currencyLocal ?? trip.localCurrency).toUpperCase(),
          lat: input.lat,
          lng: input.lng,
          externalUrl: input.externalUrl ?? null,
          isPrimary: true,
        })
        .returning();
      return inserted;
    });

    return c.json({ primaryStay: anchor }, 201);
  });

  // --- Itinerary CRUD & Import ---

  app.get('/:tripId/itinerary', async (c) => {
    const userId = c.get('userId');
    const tripId = c.req.param('tripId');
    const rows = await db
      .select()
      .from(itineraryItems)
      .where(and(eq(itineraryItems.tripId, tripId), eq(itineraryItems.userId, userId)))
      .orderBy(asc(itineraryItems.dayNumber), asc(itineraryItems.sortOrder), asc(itineraryItems.startTime));

    return c.json({
      items: rows.map((r) => ({
        ...r,
        estimatedCostLocal: r.estimatedCostLocal ? Number(r.estimatedCostLocal) : null,
      })),
    });
  });

  app.post('/:tripId/itinerary', async (c) => {
    const userId = c.get('userId');
    const tripId = c.req.param('tripId');
    const trip = await db.query.trips.findFirst({
      where: and(eq(trips.id, tripId), eq(trips.userId, userId)),
    });
    if (!trip) return c.json({ error: 'Trip not found' }, 404);

    const parsed = ItineraryItemInputSchema.safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) {
      return c.json({ error: 'Invalid itinerary item', details: parsed.error.flatten() }, 400);
    }

    const d = parsed.data;
    const [created] = await db
      .insert(itineraryItems)
      .values({
        tripId,
        userId,
        dayNumber: d.dayNumber,
        dateLabel: d.dateLabel ?? null,
        startTime: d.startTime,
        endTime: d.endTime ?? null,
        title: d.title.trim(),
        category: d.category,
        locationName: d.locationName?.trim() ?? null,
        lat: d.lat ?? null,
        lng: d.lng ?? null,
        estimatedCostLocal: d.estimatedCostLocal !== undefined ? d.estimatedCostLocal.toFixed(2) : null,
        currencyLocal: (d.currencyLocal ?? trip.localCurrency).toUpperCase(),
        notes: d.notes?.trim() ?? null,
        isCompleted: d.isCompleted ?? false,
        sortOrder: d.sortOrder ?? 0,
      })
      .returning();

    return c.json(
      {
        item: {
          ...created,
          estimatedCostLocal: created.estimatedCostLocal ? Number(created.estimatedCostLocal) : null,
        },
      },
      201,
    );
  });

  app.post('/:tripId/itinerary/import', async (c) => {
    const userId = c.get('userId');
    const tripId = c.req.param('tripId');
    const trip = await db.query.trips.findFirst({
      where: and(eq(trips.id, tripId), eq(trips.userId, userId)),
    });
    if (!trip) return c.json({ error: 'Trip not found' }, 404);

    const parsed = ImportItinerarySchema.safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) {
      return c.json({ error: 'Invalid import payload', details: parsed.error.flatten() }, 400);
    }

    let extracted = parseDeterministicItinerary(parsed.data.format, parsed.data.content);

    // If freeform text & Gemini is configured, ask Gemini for richer parsing
    if (parsed.data.format === 'text' && gemini?.isConfigured) {
      const aiParsed = await gemini.generateJson({
        systemInstruction:
          'Extract a structured day-by-day travel itinerary from the user text. Return JSON { items: [{ dayNumber, startTime, endTime?, title, category ("flight"|"stay"|"food"|"activity"|"transit"|"free"), locationName?, estimatedCostLocal?, notes? }] }.',
        userPrompt: parsed.data.content,
        schema: GeminiParsedItinerarySchema,
      });
      if (aiParsed && aiParsed.items.length > 0) {
        extracted = aiParsed.items.map((item) => ({
          dayNumber: item.dayNumber,
          startTime: item.startTime,
          endTime: item.endTime,
          title: item.title,
          category: item.category,
          locationName: item.locationName,
          estimatedCostLocal: item.estimatedCostLocal,
          notes: item.notes,
        }));
      }
    }

    if (extracted.length === 0) {
      return c.json({ error: 'No itinerary items could be parsed from the uploaded content.' }, 400);
    }

    const inserted = await db.transaction(async (tx) => {
      if (parsed.data.replaceExisting) {
        await tx
          .delete(itineraryItems)
          .where(and(eq(itineraryItems.tripId, tripId), eq(itineraryItems.userId, userId)));
      }
      return tx
        .insert(itineraryItems)
        .values(
          extracted.map((d, idx) => ({
            tripId,
            userId,
            dayNumber: d.dayNumber,
            dateLabel: d.dateLabel ?? null,
            startTime: d.startTime,
            endTime: d.endTime ?? null,
            title: d.title.trim(),
            category: d.category,
            locationName: d.locationName?.trim() ?? null,
            lat: d.lat ?? null,
            lng: d.lng ?? null,
            estimatedCostLocal:
              d.estimatedCostLocal !== undefined ? d.estimatedCostLocal.toFixed(2) : null,
            currencyLocal: (d.currencyLocal ?? trip.localCurrency).toUpperCase(),
            notes: d.notes?.trim() ?? null,
            isCompleted: false,
            sortOrder: idx,
          })),
        )
        .returning();
    });

    return c.json(
      {
        importedCount: inserted.length,
        items: inserted.map((r) => ({
          ...r,
          estimatedCostLocal: r.estimatedCostLocal ? Number(r.estimatedCostLocal) : null,
        })),
      },
      201,
    );
  });

  app.patch('/:tripId/itinerary/:itemId', async (c) => {
    const userId = c.get('userId');
    const tripId = c.req.param('tripId');
    const itemId = c.req.param('itemId');
    const parsed = ItineraryItemInputSchema.partial().safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) {
      return c.json({ error: 'Invalid itinerary update' }, 400);
    }
    const d = parsed.data;
    const [updated] = await db
      .update(itineraryItems)
      .set({
        ...(d.dayNumber !== undefined ? { dayNumber: d.dayNumber } : {}),
        ...(d.startTime !== undefined ? { startTime: d.startTime } : {}),
        ...(d.endTime !== undefined ? { endTime: d.endTime } : {}),
        ...(d.title !== undefined ? { title: d.title.trim() } : {}),
        ...(d.category !== undefined ? { category: d.category } : {}),
        ...(d.locationName !== undefined ? { locationName: d.locationName } : {}),
        ...(d.notes !== undefined ? { notes: d.notes } : {}),
        ...(d.isCompleted !== undefined ? { isCompleted: d.isCompleted } : {}),
      })
      .where(
        and(
          eq(itineraryItems.id, itemId),
          eq(itineraryItems.tripId, tripId),
          eq(itineraryItems.userId, userId),
        ),
      )
      .returning();

    if (!updated) return c.json({ error: 'Itinerary item not found' }, 404);
    return c.json({
      item: {
        ...updated,
        estimatedCostLocal: updated.estimatedCostLocal ? Number(updated.estimatedCostLocal) : null,
      },
    });
  });

  app.delete('/:tripId/itinerary/:itemId', async (c) => {
    const userId = c.get('userId');
    const tripId = c.req.param('tripId');
    const itemId = c.req.param('itemId');
    const deleted = await db
      .delete(itineraryItems)
      .where(
        and(
          eq(itineraryItems.id, itemId),
          eq(itineraryItems.tripId, tripId),
          eq(itineraryItems.userId, userId),
        ),
      )
      .returning();
    if (deleted.length === 0) return c.json({ error: 'Itinerary item not found' }, 404);
    return c.json({ deleted: true });
  });

  // --- Uploaded Flight Tickets & Booked Hotels ---

  app.get('/:tripId/bookings', async (c) => {
    const userId = c.get('userId');
    const tripId = c.req.param('tripId');
    const rows = await db
      .select()
      .from(tripBookings)
      .where(and(eq(tripBookings.tripId, tripId), eq(tripBookings.userId, userId)))
      .orderBy(desc(tripBookings.createdAt));

    return c.json({
      bookings: rows.map((b) => ({
        ...b,
        priceLocal: b.priceLocal ? Number(b.priceLocal) : null,
      })),
    });
  });

  app.post('/:tripId/bookings/parse', async (c) => {
    const parsed = ParseBookingSchema.safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) {
      return c.json({ error: 'Invalid booking text', details: parsed.error.flatten() }, 400);
    }

    if (gemini?.isConfigured) {
      const aiParsed = await gemini.generateJson({
        systemInstruction: `Extract ${parsed.data.bookingType} booking details from confirmation/ticket text. Return JSON { title, provider?, confirmationCode?, originCode?, destinationCode?, departureTime?, arrivalTime?, checkInDate?, checkOutDate?, address?, priceLocal?, currencyLocal? }.`,
        userPrompt: parsed.data.rawText,
        schema: GeminiParsedBookingSchema,
      });
      if (aiParsed) {
        return c.json({ parsed: aiParsed, mode: 'gemini' });
      }
    }

    return c.json({
      parsed: parseBookingDeterministically(parsed.data.bookingType, parsed.data.rawText),
      mode: 'deterministic',
    });
  });

  app.post('/:tripId/bookings', async (c) => {
    const userId = c.get('userId');
    const tripId = c.req.param('tripId');
    const trip = await db.query.trips.findFirst({
      where: and(eq(trips.id, tripId), eq(trips.userId, userId)),
    });
    if (!trip) return c.json({ error: 'Trip not found' }, 404);

    const parsed = BookingInputSchema.safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) {
      return c.json({ error: 'Invalid booking payload', details: parsed.error.flatten() }, 400);
    }

    const d = parsed.data;
    const result = await db.transaction(async (tx) => {
      const [booking] = await tx
        .insert(tripBookings)
        .values({
          tripId,
          userId,
          bookingType: d.bookingType,
          title: d.title.trim(),
          provider: d.provider?.trim() ?? null,
          confirmationCode: d.confirmationCode?.trim().toUpperCase() ?? null,
          originCode: d.originCode?.trim().toUpperCase() ?? null,
          destinationCode: d.destinationCode?.trim().toUpperCase() ?? null,
          departureTime: d.departureTime?.trim() ?? null,
          arrivalTime: d.arrivalTime?.trim() ?? null,
          checkInDate: d.checkInDate?.trim() ?? null,
          checkOutDate: d.checkOutDate?.trim() ?? null,
          address: d.address?.trim() ?? null,
          lat: d.lat ?? null,
          lng: d.lng ?? null,
          priceLocal: d.priceLocal !== undefined ? d.priceLocal.toFixed(2) : null,
          currencyLocal: (d.currencyLocal ?? trip.localCurrency).toUpperCase(),
          rawDocumentText: d.rawDocumentText ?? null,
          attachmentName: d.attachmentName ?? null,
          isAnchor: d.isAnchor,
        })
        .returning();

      let primaryStay: typeof stayAnchors.$inferSelect | null = null;
      if (d.bookingType === 'hotel' && d.isAnchor && d.lat !== undefined && d.lng !== undefined) {
        await tx
          .update(stayAnchors)
          .set({ isPrimary: false })
          .where(eq(stayAnchors.tripId, tripId));
        const [anchor] = await tx
          .insert(stayAnchors)
          .values({
            tripId,
            userId,
            name: d.title.trim(),
            address: d.address?.trim() ?? null,
            stayType: 'hotel',
            nightlyPriceLocal: d.priceLocal !== undefined ? d.priceLocal.toFixed(2) : null,
            currencyLocal: (d.currencyLocal ?? trip.localCurrency).toUpperCase(),
            lat: d.lat,
            lng: d.lng,
            isPrimary: true,
          })
          .returning();
        primaryStay = anchor;
      }

      return { booking, primaryStay };
    });

    return c.json(
      {
        booking: {
          ...result.booking,
          priceLocal: result.booking.priceLocal ? Number(result.booking.priceLocal) : null,
        },
        primaryStay: result.primaryStay,
      },
      201,
    );
  });

  app.delete('/:tripId/bookings/:bookingId', async (c) => {
    const userId = c.get('userId');
    const tripId = c.req.param('tripId');
    const bookingId = c.req.param('bookingId');
    const deleted = await db
      .delete(tripBookings)
      .where(
        and(
          eq(tripBookings.id, bookingId),
          eq(tripBookings.tripId, tripId),
          eq(tripBookings.userId, userId),
        ),
      )
      .returning();
    if (deleted.length === 0) return c.json({ error: 'Booking not found' }, 404);
    return c.json({ deleted: true });
  });

  return app;
}
