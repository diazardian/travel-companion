import { eq, or } from 'drizzle-orm';
import { Hono } from 'hono';
import { z } from 'zod';
import type { Database } from '../../db/client';
import { users } from '../../db/schema';
import {
  type GoogleTokenVerifier,
  verifyGoogleIdToken,
} from '../../lib/google_auth';
import { signAuthToken } from '../../lib/jwt';
import { type AuthVariables, requireAuth } from '../../middleware/auth';

const RegisterSchema = z.object({
  email: z.string().email(),
  password: z.string().min(6),
  fullName: z.string().min(2).max(80),
  homeCountryCode: z.string().length(2).default('ID'),
  homeCity: z.string().min(1).max(80).default('Jakarta'),
  homeLat: z.number().min(-90).max(90).default(-6.2088),
  homeLng: z.number().min(-180).max(180).default(106.8456),
  homeCurrency: z.string().length(3).default('IDR'),
  preferredLang: z.enum(['id', 'en']).default('id'),
});

const LoginSchema = z.object({
  email: z.string().email(),
  password: z.string().min(1),
});

const GoogleAuthSchema = z.object({
  idToken: z.string().min(10),
  homeCountryCode: z.string().length(2).default('ID'),
  homeCity: z.string().min(1).max(80).default('Jakarta'),
  homeLat: z.number().min(-90).max(90).default(-6.2088),
  homeLng: z.number().min(-180).max(180).default(106.8456),
  homeCurrency: z.string().length(3).default('IDR'),
  preferredLang: z.enum(['id', 'en']).default('id'),
});

const UpdateProfileSchema = z.object({
  fullName: z.string().min(2).max(80).optional(),
  homeCountryCode: z.string().length(2).optional(),
  homeCity: z.string().min(1).max(80).optional(),
  homeLat: z.number().min(-90).max(90).optional(),
  homeLng: z.number().min(-180).max(180).optional(),
  homeCurrency: z.string().length(3).optional(),
  preferredLang: z.enum(['id', 'en']).optional(),
});

function sanitizeUser(user: typeof users.$inferSelect) {
  return {
    id: user.id,
    email: user.email,
    fullName: user.fullName,
    authProvider: user.authProvider,
    avatarUrl: user.avatarUrl,
    homeCountryCode: user.homeCountryCode,
    homeCity: user.homeCity,
    homeLat: user.homeLat,
    homeLng: user.homeLng,
    homeCurrency: user.homeCurrency,
    preferredLang: user.preferredLang,
    createdAt: user.createdAt,
  };
}

export function createAuthRoutes(
  db: Database,
  verifyGoogle: GoogleTokenVerifier = verifyGoogleIdToken,
) {
  const app = new Hono<{ Variables: AuthVariables }>();

  app.post('/register', async (c) => {
    const parsed = RegisterSchema.safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) {
      return c.json({ error: 'Invalid input', details: parsed.error.flatten() }, 400);
    }

    const input = parsed.data;
    const normalizedEmail = input.email.trim().toLowerCase();
    const existing = await db.query.users.findFirst({
      where: eq(users.email, normalizedEmail),
    });
    if (existing) {
      return c.json({ error: 'Email already registered' }, 409);
    }

    const passwordHash = await Bun.password.hash(input.password);
    const [created] = await db
      .insert(users)
      .values({
        email: normalizedEmail,
        passwordHash,
        authProvider: 'email',
        fullName: input.fullName.trim(),
        homeCountryCode: input.homeCountryCode.toUpperCase(),
        homeCity: input.homeCity.trim(),
        homeLat: input.homeLat,
        homeLng: input.homeLng,
        homeCurrency: input.homeCurrency.toUpperCase(),
        preferredLang: input.preferredLang,
      })
      .returning();

    const token = await signAuthToken({ sub: created.id, email: created.email });
    return c.json({ token, user: sanitizeUser(created) }, 201);
  });

  app.post('/login', async (c) => {
    const parsed = LoginSchema.safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) {
      return c.json({ error: 'Invalid input', details: parsed.error.flatten() }, 400);
    }

    const normalizedEmail = parsed.data.email.trim().toLowerCase();
    const user = await db.query.users.findFirst({
      where: eq(users.email, normalizedEmail),
    });
    if (!user) {
      return c.json({ error: 'Invalid email or password' }, 401);
    }
    if (!user.passwordHash) {
      return c.json({ error: 'This account uses Google Sign-In' }, 400);
    }

    const valid = await Bun.password.verify(parsed.data.password, user.passwordHash);
    if (!valid) {
      return c.json({ error: 'Invalid email or password' }, 401);
    }

    const token = await signAuthToken({ sub: user.id, email: user.email });
    return c.json({ token, user: sanitizeUser(user) });
  });

  app.post('/google', async (c) => {
    const parsed = GoogleAuthSchema.safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) {
      return c.json({ error: 'Invalid Google sign-in payload', details: parsed.error.flatten() }, 400);
    }

    const input = parsed.data;
    let claims;
    try {
      claims = await verifyGoogle(input.idToken);
    } catch (err) {
      return c.json(
        { error: err instanceof Error ? err.message : 'Invalid Google ID token' },
        401,
      );
    }

    const existing = await db.query.users.findFirst({
      where: or(eq(users.googleSub, claims.sub), eq(users.email, claims.email)),
    });

    let userRecord: typeof users.$inferSelect;
    let statusCode: 200 | 201 = 200;

    if (existing) {
      const [updated] = await db
        .update(users)
        .set({
          googleSub: existing.googleSub ?? claims.sub,
          avatarUrl: claims.picture ?? existing.avatarUrl,
          fullName: existing.fullName || claims.name,
          updatedAt: new Date(),
        })
        .where(eq(users.id, existing.id))
        .returning();
      userRecord = updated;
    } else {
      const [created] = await db
        .insert(users)
        .values({
          email: claims.email,
          passwordHash: null,
          authProvider: 'google',
          googleSub: claims.sub,
          avatarUrl: claims.picture ?? null,
          fullName: claims.name,
          homeCountryCode: input.homeCountryCode.toUpperCase(),
          homeCity: input.homeCity.trim(),
          homeLat: input.homeLat,
          homeLng: input.homeLng,
          homeCurrency: input.homeCurrency.toUpperCase(),
          preferredLang: input.preferredLang,
        })
        .returning();
      userRecord = created;
      statusCode = 201;
    }

    const token = await signAuthToken({ sub: userRecord.id, email: userRecord.email });
    return c.json({ token, user: sanitizeUser(userRecord) }, statusCode);
  });

  app.get('/me', requireAuth, async (c) => {
    const userId = c.get('userId');
    const user = await db.query.users.findFirst({ where: eq(users.id, userId) });
    if (!user) {
      return c.json({ error: 'User not found' }, 404);
    }
    return c.json({ user: sanitizeUser(user) });
  });

  app.patch('/profile', requireAuth, async (c) => {
    const userId = c.get('userId');
    const parsed = UpdateProfileSchema.safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) {
      return c.json({ error: 'Invalid profile update', details: parsed.error.flatten() }, 400);
    }

    const data = parsed.data;
    const [updated] = await db
      .update(users)
      .set({
        ...(data.fullName ? { fullName: data.fullName.trim() } : {}),
        ...(data.homeCountryCode ? { homeCountryCode: data.homeCountryCode.toUpperCase() } : {}),
        ...(data.homeCity ? { homeCity: data.homeCity.trim() } : {}),
        ...(data.homeLat !== undefined ? { homeLat: data.homeLat } : {}),
        ...(data.homeLng !== undefined ? { homeLng: data.homeLng } : {}),
        ...(data.homeCurrency ? { homeCurrency: data.homeCurrency.toUpperCase() } : {}),
        ...(data.preferredLang ? { preferredLang: data.preferredLang } : {}),
        updatedAt: new Date(),
      })
      .where(eq(users.id, userId))
      .returning();

    if (!updated) {
      return c.json({ error: 'User not found' }, 404);
    }
    return c.json({ user: sanitizeUser(updated) });
  });

  return app;
}
