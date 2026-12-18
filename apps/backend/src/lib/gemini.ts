import { z } from 'zod';
import { env } from '../env';

export interface GeminiJsonCallParams<T extends z.ZodTypeAny> {
  systemInstruction: string;
  userPrompt: string;
  schema: T;
  temperature?: number;
}

// Ordered fastest/most-available first. gemini-3.5-flash frequently returns
// 503 (high demand), so it is only used if explicitly set as a fallback last.
const FALLBACK_MODELS = [
  'gemini-3.5-flash-lite',
  'gemini-flash-lite-latest',
  'gemini-3-flash-preview',
  'gemini-flash-latest',
];

const PER_MODEL_TIMEOUT_MS = 8_000;
const TOTAL_BUDGET_MS = 14_000;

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
    // env.GEMINI_MODEL is tried last so a congested primary model does not
    // stall every companion reply behind a 503.
    const candidates = [...FALLBACK_MODELS, this.model.trim()].filter(Boolean);
    return [...new Set(candidates)];
  }

  async generateJson<T extends z.ZodTypeAny>(
    params: GeminiJsonCallParams<T>,
  ): Promise<z.infer<T> | null> {
    if (!this.isConfigured) {
      return null;
    }

    const deadline = Date.now() + TOTAL_BUDGET_MS;
    for (const candidateModel of this.modelPriorityList) {
      const remaining = deadline - Date.now();
      if (remaining <= 1_000) break;
      const endpoint = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(
        candidateModel,
      )}:generateContent?key=${encodeURIComponent(this.apiKey)}`;

      try {
        const response = await this.fetchImpl(endpoint, {
          method: 'POST',
          headers: { 'Content-Type': 'application/json' },
          signal: AbortSignal.timeout(Math.min(PER_MODEL_TIMEOUT_MS, remaining)),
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
