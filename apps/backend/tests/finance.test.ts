import { describe, expect, test } from 'bun:test';
import { calculateTripBudgetSummary } from '../src/modules/finance/service';

describe('Deterministic Financial Advisor', () => {
  test('detects over_pace and triggers transit pass + local food savings suggestions', () => {
    const summary = calculateTripBudgetSummary({
      tripId: 'trip-1',
      homeCurrency: 'IDR',
      localCurrency: 'JPY',
      exchangeRateLocalToHome: 105,
      totalBudgetHome: 5_000_000,
      startDate: new Date('2026-12-01T00:00:00Z'),
      endDate: new Date('2026-12-10T00:00:00Z'),
      now: new Date('2026-12-02T12:00:00Z'), // day 2 of 10
      stayName: 'Kamo River Pocket Homestay',
      expensesList: [
        { category: 'food', amountHome: 1_500_000, amountLocal: 14_285 },
        { category: 'transit', amountHome: 1_000_000, amountLocal: 9_524 },
      ],
    });

    expect(summary.totalSpentHome).toBe(2_500_000);
    expect(summary.remainingBudgetHome).toBe(2_500_000);
    expect(summary.paceStatus).toBe('over_pace');
    expect(summary.safeDailyBudgetHome).toBeCloseTo(2_500_000 / 9, 1);

    const codes = summary.suggestions.map((s) => s.code);
    expect(codes).toContain('PACE_HIGH');
    expect(codes).toContain('TRANSIT_PASS');
    expect(codes).toContain('LOCAL_FOOD_SWAP');
  });

  test('reports healthy pace when spending aligns with trip schedule', () => {
    const summary = calculateTripBudgetSummary({
      tripId: 'trip-2',
      homeCurrency: 'IDR',
      localCurrency: 'JPY',
      exchangeRateLocalToHome: 105,
      totalBudgetHome: 10_000_000,
      startDate: new Date('2026-12-01T00:00:00Z'),
      endDate: new Date('2026-12-10T00:00:00Z'),
      now: new Date('2026-12-05T12:00:00Z'),
      expensesList: [{ category: 'food', amountHome: 3_000_000, amountLocal: 28_571 }],
    });

    expect(summary.paceStatus).toBe('under_pace');
    expect(summary.suggestions.some((s) => s.code === 'PACE_HEALTHY')).toBe(true);
  });
});
