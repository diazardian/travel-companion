import type { MiddlewareHandler } from 'hono';
import { verifyAuthToken } from '../lib/jwt';

export interface AuthVariables {
  userId: string;
  userEmail: string;
}

export const requireAuth: MiddlewareHandler<{ Variables: AuthVariables }> = async (c, next) => {
  const header = c.req.header('Authorization');
  if (!header?.startsWith('Bearer ')) {
    return c.json({ error: 'Unauthorized: missing Bearer token' }, 401);
  }
  const token = header.slice('Bearer '.length).trim();
  try {
    const payload = await verifyAuthToken(token);
    c.set('userId', payload.sub);
    c.set('userEmail', payload.email);
    await next();
  } catch {
    return c.json({ error: 'Unauthorized: invalid or expired token' }, 401);
  }
};

export const optionalAuth: MiddlewareHandler<{ Variables: Partial<AuthVariables> }> = async (
  c,
  next,
) => {
  const header = c.req.header('Authorization');
  if (header?.startsWith('Bearer ')) {
    try {
      const payload = await verifyAuthToken(header.slice('Bearer '.length).trim());
      c.set('userId', payload.sub);
      c.set('userEmail', payload.email);
    } catch {
      // Treat invalid optional token as anonymous request.
    }
  }
  await next();
};
