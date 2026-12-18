import { z } from 'zod';
import { env } from '../env';

export interface GeminiJsonCallParams<T extends z.ZodTypeAny> {
  systemInstruction: string;
  userPrompt: string;
  schema: T;
  temperature?: number;
}

const FALLBACK_MODELS = [
  'gemini-3.5-flash-lite',
  'gemini-3-flash-preview',
  'gemini-flash-latest',
];

export class GeminiClient {
  constructor(
    private readonly apiKey: string = env.GEMINI_API_KEY,
    private readonly model: string = env.GEMINI_MODEL,
    private readonly fetchImpl: typeof fetch = fetch,
  ) {}

  get isConfigured(): boolean {
    return this.apiKey.trim().length > 0;
  }

  private get modelPriorityList(): string[] {
    const candidates = [this.model.trim(), ...FALLBACK_MODELS].filter(Boolean);
    return [...new Set(candidates)];
  }

  async generateJson<T extends z.ZodTypeAny>(
    params: GeminiJsonCallParams<T>,
  ): Promise<z.infer<T> | null> {
    if (!this.isConfigured) {
      return null;
    }

    for (const candidateModel of this.modelPriorityList) {
      const endpoint = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(
        candidateModel,
      )}:generateContent?key=${encodeURIComponent(this.apiKey)}`;

      try {
        const response = await this.fetchImpl(endpoint, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          signal: AbortSignal.timeout(8_000),
          body: JSON.stringify({
            systemInstruction: {
              parts: [{ text: params.systemInstruction }],
            },
            contents: [
              {
                role: 'user',
                parts: [{ text: params.userPrompt }],
              },
            ],
            generationConfig: {
              temperature: params.temperature ?? 0.3,
              responseMimeType: 'application/json',
            },
          }),
        });

        // Retry with fallback model if preferred model has demand spikes or is unavailable.
        if (response.status === 503 || response.status === 429 || response.status === 404) {
          continue;
        }
        if (!response.ok) {
          return null;
        }

        const payload = (await response.json()) as {
          candidates?: Array<{
            content?: { parts?: Array<{ text?: string }> };
          }>;
        };
        const rawText = payload.candidates?.[0]?.content?.parts?.[0]?.text;
        if (!rawText) continue;

        const parsedJson = JSON.parse(rawText) as unknown;
        const validated = params.schema.safeParse(parsedJson);
        if (validated.success) {
          return validated.data;
        }
      } catch {
        continue;
      }
    }

    return null;
  }
}
