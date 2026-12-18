import { and, desc, eq } from 'drizzle-orm';
import { Hono } from 'hono';
import { z } from 'zod';
import type { Database } from '../../db/client';
import { stayAnchors, trips } from '../../db/schema';
import { type AuthVariables, requireAuth } from '../../middleware/auth';

const CreateTripSchema = z.object({
  title: z.string().min(2).max(120),
  destinationCountryCode: z.string().length(2),
  destinationCity: z.string().min(1).max(80),
  localCurrency: z.string().length(3),
  startDate: z.coerce.date(),
  endDate: z.coerce.date(),
  totalBudgetHome: z.coerce.number().positive(),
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

export function createTripsRoutes(db: Database) {
  const app = new Hono<{ Variables: AuthVariables }>();
  app.use('*', requireAuth);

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
      return c.json({ trip: null, primaryStay: null });
    }

    const primaryStay = await db.query.stayAnchors.findFirst({
      where: and(eq(stayAnchors.tripId, activeTrip.id), eq(stayAnchors.isPrimary, true)),
    });

    return c.json({
      trip: { ...activeTrip, totalBudgetHome: Number(activeTrip.totalBudgetHome) },
      primaryStay: primaryStay ?? null,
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

  return app;
}
