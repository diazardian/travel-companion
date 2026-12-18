import { Hono } from 'hono';
import { streamSSE } from 'hono/streaming';
import { z } from 'zod';
import { env } from '../../env';
import { type AuthVariables, requireAuth } from '../../middleware/auth';
import type { CompanionService } from './service';

const ChatSchema = z.object({
  message: z.string().min(1).max(2000),
  lat: z.number().min(-90).max(90).optional(),
  lng: z.number().min(-180).max(180).optional(),
  tripId: z.string().uuid().optional(),
  lang: z.enum(['id', 'en']).optional(),
  travelMode: z.enum(['planning', 'travel']).optional(),
});

const TtsSchema = z.object({
  text: z.string().min(1).max(1500),
  lang: z.enum(['id', 'en']).default('id'),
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

  app.delete('/history', async (c) => {
    const userId = c.get('userId');
    const tripId = c.req.query('tripId');
    await companionService.clearHistory(userId, tripId);
    return c.json({ cleared: true });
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

  /**
   * Optional self-hosted neural TTS proxy (compatible with Piper HTTP / Kokoro / OpenAI-format TTS).
   * When TTS_SERVICE_URL is unset, cleanly instructs mobile client to use free on-device TTS (id-ID / en-US).
   */
  app.post('/tts', async (c) => {
    const parsed = TtsSchema.safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) {
      return c.json({ error: 'Invalid TTS payload' }, 400);
    }
    if (!env.TTS_SERVICE_URL) {
      return c.json({
        mode: 'device_tts',
        locale: parsed.data.lang === 'en' ? 'en-US' : 'id-ID',
        message: 'Self-hosted TTS server not configured; using free native device voice.',
      });
    }

    try {
      const response = await fetch(env.TTS_SERVICE_URL, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          ...(env.TTS_API_KEY ? { Authorization: `Bearer ${env.TTS_API_KEY}` } : {}),
        },
        body: JSON.stringify({
          input: parsed.data.text,
          voice: parsed.data.lang === 'en' ? 'en_US-amy-medium' : 'id_ID-news_tts-medium',
          language: parsed.data.lang,
        }),
        signal: AbortSignal.timeout(10_000),
      });
      if (!response.ok) {
        return c.json({
          mode: 'device_tts',
          locale: parsed.data.lang === 'en' ? 'en-US' : 'id-ID',
        });
      }
      const audioBuffer = await response.arrayBuffer();
      const base64Audio = Buffer.from(audioBuffer).toString('base64');
      return c.json({
        mode: 'self_hosted_tts',
        mimeType: response.headers.get('content-type') ?? 'audio/wav',
        audioBase64: base64Audio,
      });
    } catch {
      return c.json({
        mode: 'device_tts',
        locale: parsed.data.lang === 'en' ? 'en-US' : 'id-ID',
      });
    }
  });

  return app;
}
