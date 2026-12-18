import { Hono } from 'hono';
import { z } from 'zod';
import { type AuthVariables, requireAuth } from '../../middleware/auth';
import type { FinanceService } from './service';

const AddExpenseSchema = z.object({
  tripId: z.string().uuid(),
  category: z.enum(['stay', 'food', 'transit', 'ticket', 'shopping', 'other']),
  title: z.string().min(1).max(120),
  amountLocal: z.coerce.number().positive(),
  currencyLocal: z.string().length(3).optional(),
  lat: z.number().min(-90).max(90).optional(),
  lng: z.number().min(-180).max(180).optional(),
});

export function createFinanceRoutes(financeService: FinanceService) {
  const app = new Hono<{ Variables: AuthVariables }>();
  app.use('*', requireAuth);

  app.post('/expenses', async (c) => {
    const userId = c.get('userId');
    const parsed = AddExpenseSchema.safeParse(await c.req.json().catch(() => null));
    if (!parsed.success) {
      return c.json({ error: 'Invalid expense payload', details: parsed.error.flatten() }, 400);
    }

    try {
      const expense = await financeService.addExpense({
        userId,
        ...parsed.data,
      });
      return c.json({ expense }, 201);
    } catch (err) {
      const msg = err instanceof Error ? err.message : 'Unable to save expense';
      return c.json({ error: msg }, msg === 'Trip not found' ? 404 : 500);
    }
  });

  app.get('/expenses/:tripId', async (c) => {
    const userId = c.get('userId');
    const tripId = c.req.param('tripId');
    const items = await financeService.listExpenses(userId, tripId);
    return c.json({ expenses: items });
  });

  app.delete('/expenses/:expenseId', async (c) => {
    const userId = c.get('userId');
    const deleted = await financeService.deleteExpense(userId, c.req.param('expenseId'));
    if (!deleted) {
      return c.json({ error: 'Expense not found' }, 404);
    }
    return c.json({ deleted: true });
  });

  app.get('/summary/:tripId', async (c) => {
    const userId = c.get('userId');
    try {
      const summary = await financeService.getSummary(userId, c.req.param('tripId'));
      return c.json({ summary });
    } catch (err) {
      const msg = err instanceof Error ? err.message : 'Unable to summarize budget';
      return c.json({ error: msg }, msg === 'Trip not found' ? 404 : 500);
    }
  });

  app.get('/koinu/status', (c) => {
    const configured = Boolean(process.env.KOINU_API_URL?.trim());
    return c.json({
      provider: 'Koinu',
      connected: false,
      apiConfigured: configured,
      schemaVersion: '1.0',
      supportedSyncFields: [
        'tripBudget',
        'expenses',
        'categoryBreakdown',
        'exchangeRates',
      ],
    });
  });

  app.post('/koinu/export-preview', async (c) => {
    const userId = c.get('userId');
    const body = (await c.req.json().catch(() => ({}))) as { tripId?: string };
    if (!body.tripId) {
      return c.json({ error: 'tripId is required' }, 400);
    }
    try {
      const [summary, items] = await Promise.all([
        financeService.getSummary(userId, body.tripId),
        financeService.listExpenses(userId, body.tripId),
      ]);
      return c.json({
        koinuLedgerPayload: {
          schemaVersion: '1.0',
          sourceApp: 'nitikara',
          exportedAt: new Date().toISOString(),
          tripId: body.tripId,
          homeCurrency: summary.homeCurrency,
          totalBudgetHome: summary.totalBudgetHome,
          totalSpentHome: summary.totalSpentHome,
          transactions: items.map((e) => ({
            externalId: e.id,
            title: e.title,
            category: e.category,
            amountLocal: e.amountLocal,
            currencyLocal: e.currencyLocal,
            amountHome: e.amountHome,
            exchangeRate: e.exchangeRateToHome,
            spentAt: e.spentAt,
          })),
        },
      });
    } catch (err) {
      const msg = err instanceof Error ? err.message : 'Unable to build Koinu export preview';
      return c.json({ error: msg }, msg === 'Trip not found' ? 404 : 500);
    }
  });

  return app;
}
