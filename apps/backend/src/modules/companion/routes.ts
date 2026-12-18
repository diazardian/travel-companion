import { Hono } from 'hono';
import { streamSSE } from 'hono/streaming';
import { z } from 'zod';
import { type AuthVariables, requireAuth } from '../../middleware/auth';
import type { CompanionService } from './service';

const ChatSchema = z.object({
  message: z.string().min(1).max(1000),
  lat: z.number().min(-90).max(90).optional(),
  lng: z.number().min(-180).max(180).optional(),
  tripId: z.string().uuid().optional(),
});

export function createCompanionRoutes(companionService: CompanionService) {
  const app = new Hono<{ Variables: AuthVariables }>();
  app.use('*', requireAuth);

  app.get('/history', async (c) => {
    const userId = c.get('userId');
    const tripId = c.req.query('tripId');
    const messages = await companionService.getHistory(userId, tripId);
    return c.json({ messages });
  });

  app.post('/chat', async (c) => {
    const userId = c.get('userId');
    const parsed = ChatSchema.safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) {
      return c.json({ error: 'Invalid chat message', details: parsed.error.flatten() }, 400);
    }

    try {
      const result = await companionService.chat({
        userId,
        ...parsed.data,
      });
      return c.json(result);
    } catch (err) {
      return c.json(
        { error: err instanceof Error ? err.message : 'Companion chat failed' },
        500,
      );
    }
  });

  app.post('/chat/stream', async (c) => {
    const userId = c.get('userId');
    const parsed = ChatSchema.safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) {
      return c.json({ error: 'Invalid chat message', details: parsed.error.flatten() }, 400);
    }

    const result = await companionService.chat({
      userId,
      ...parsed.data,
    });

    return streamSSE(c, async (stream) => {
      const chunks = result.message.content.split(/(?<=\s)/);
      for (const chunk of chunks) {
        await stream.writeSSE({
          event: 'token',
          data: JSON.stringify({ text: chunk }),
        });
      }
      await stream.writeSSE({
        event: 'done',
        data: JSON.stringify({
          mode: result.mode,
          message: result.message,
          contextSnapshot: result.contextSnapshot,
        }),
      });
    });
  });

  return app;
}
