import { and, desc, eq } from 'drizzle-orm';
import type { Database } from '../../db/client';
import { expenses, stayAnchors, trips, users } from '../../db/schema';
import type { CurrencyService } from '../currency/service';

export interface FinancialSuggestion {
  code: string;
  severity: 'info' | 'warning' | 'saving';
  title: string;
  detail: string;
  estimatedSavingHome: number | null;
}

export interface BudgetSummary {
  tripId: string;
  homeCurrency: string;
  localCurrency: string;
  exchangeRateLocalToHome: number;
  totalBudgetHome: number;
  totalSpentHome: number;
  totalSpentLocal: number;
  remainingBudgetHome: number;
  remainingBudgetLocal: number;
  totalDays: number;
  elapsedDays: number;
  remainingDays: number;
  safeDailyBudgetHome: number;
  safeDailyBudgetLocal: number;
  averageDailySpendHome: number;
  projectedTotalSpendHome: number;
  paceStatus: 'under_pace' | 'on_track' | 'over_pace';
  categoryBreakdownHome: Record<string, number>;
  suggestions: FinancialSuggestion[];
}

const MS_PER_DAY = 86_400_000;

/**
 * Pure deterministic budget & burn-rate calculator.
 * Financial math is strictly computed here rather than delegated to an LLM.
 */
export function calculateTripBudgetSummary(input: {
  tripId: string;
  homeCurrency: string;
  localCurrency: string;
  exchangeRateLocalToHome: number;
  totalBudgetHome: number;
  startDate: Date;
  endDate: Date;
  now: Date;
  stayName?: string | null;
  expensesList: Array<{ category: string; amountHome: number; amountLocal: number }>;
}): BudgetSummary {
  const totalDays = Math.max(
    1,
    Math.ceil((input.endDate.getTime() - input.startDate.getTime()) / MS_PER_DAY) + 1,
  );
  const rawElapsed = Math.floor((input.now.getTime() - input.startDate.getTime()) / MS_PER_DAY) + 1;
  const elapsedDays = Math.min(totalDays, Math.max(1, rawElapsed));
  const remainingDays = Math.max(1, totalDays - elapsedDays + 1);

  let totalSpentHome = 0;
  let totalSpentLocal = 0;
  const categoryBreakdownHome: Record<string, number> = {};

  for (const exp of input.expensesList) {
    totalSpentHome += exp.amountHome;
    totalSpentLocal += exp.amountLocal;
    categoryBreakdownHome[exp.category] =
      (categoryBreakdownHome[exp.category] ?? 0) + exp.amountHome;
  }

  const remainingBudgetHome = Math.max(0, input.totalBudgetHome - totalSpentHome);
  const rate = input.exchangeRateLocalToHome > 0 ? input.exchangeRateLocalToHome : 1;
  const remainingBudgetLocal = Number((remainingBudgetHome / rate).toFixed(2));
  const safeDailyBudgetHome = Number((remainingBudgetHome / remainingDays).toFixed(2));
  const safeDailyBudgetLocal = Number((safeDailyBudgetHome / rate).toFixed(2));
  const averageDailySpendHome = Number((totalSpentHome / elapsedDays).toFixed(2));
  const projectedTotalSpendHome = Number((averageDailySpendHome * totalDays).toFixed(2));

  const idealSpendRatio = elapsedDays / totalDays;
  const actualSpendRatio = input.totalBudgetHome > 0 ? totalSpentHome / input.totalBudgetHome : 0;

  let paceStatus: BudgetSummary['paceStatus'] = 'on_track';
  if (actualSpendRatio > idealSpendRatio + 0.12 || totalSpentHome > input.totalBudgetHome) {
    paceStatus = 'over_pace';
  } else if (actualSpendRatio < idealSpendRatio - 0.1) {
    paceStatus = 'under_pace';
  }

  const suggestions: FinancialSuggestion[] = [];
  const stayLabel = input.stayName ? `sekitar ${input.stayName}` : 'sekitar penginapanmu';

  if (paceStatus === 'over_pace') {
    const overage = Math.max(0, Math.round(projectedTotalSpendHome - input.totalBudgetHome));
    suggestions.push({
      code: 'PACE_HIGH',
      severity: 'warning',
      title: 'Pengeluaran harian melebihi rencana',
      detail: `Proyeksi total belanja lebih tinggi sekitar ${overage.toLocaleString('en-US')} ${input.homeCurrency}. Batasi belanja harian maksimal ${Math.round(safeDailyBudgetLocal).toLocaleString('en-US')} ${input.localCurrency} (${Math.round(safeDailyBudgetHome).toLocaleString('en-US')} ${input.homeCurrency}).`,
      estimatedSavingHome: overage,
    });
  } else {
    suggestions.push({
      code: 'PACE_HEALTHY',
      severity: 'info',
      title: 'Anggaran harian masih aman',
      detail: `Batas aman harian untuk ${remainingDays} hari tersisa adalah ${Math.round(safeDailyBudgetLocal).toLocaleString('en-US')} ${input.localCurrency} (${Math.round(safeDailyBudgetHome).toLocaleString('en-US')} ${input.homeCurrency}).`,
      estimatedSavingHome: null,
    });
  }

  const transitSpend = categoryBreakdownHome.transit ?? 0;
  if (totalSpentHome > 0 && transitSpend / totalSpentHome > 0.22) {
    suggestions.push({
      code: 'TRANSIT_PASS',
      severity: 'saving',
      title: 'Evaluasi tiket terusan / Day Pass',
      detail:
        'Porsi biaya transportasi melebihi 22% pengeluaran. Jika berpindah >3 stasiun dalam sehari, cek Day Pass kota atau kartu IC dibanding beli tiket satuan.',
      estimatedSavingHome: Math.round(transitSpend * 0.25),
    });
  }

  const foodSpend = categoryBreakdownHome.food ?? 0;
  if (totalSpentHome > 0 && foodSpend / totalSpentHome > 0.35) {
    suggestions.push({
      code: 'LOCAL_FOOD_SWAP',
      severity: 'saving',
      title: `Ganti 1x makan resto dengan opsi lokal ${stayLabel}`,
      detail: `Belanja makan mencapai ${Math.round((foodSpend / totalSpentHome) * 100)}% total pengeluaran. Pilih warung lokal, set menu makan siang, atau konbini di ${stayLabel} untuk menghemat 30–40%.`,
      estimatedSavingHome: Math.round(foodSpend * 0.3),
    });
  }

  return {
    tripId: input.tripId,
    homeCurrency: input.homeCurrency,
    localCurrency: input.localCurrency,
    exchangeRateLocalToHome: rate,
    totalBudgetHome: Number(input.totalBudgetHome.toFixed(2)),
    totalSpentHome: Number(totalSpentHome.toFixed(2)),
    totalSpentLocal: Number(totalSpentLocal.toFixed(2)),
    remainingBudgetHome: Number(remainingBudgetHome.toFixed(2)),
    remainingBudgetLocal,
    totalDays,
    elapsedDays,
    remainingDays,
    safeDailyBudgetHome,
    safeDailyBudgetLocal,
    averageDailySpendHome,
    projectedTotalSpendHome,
    paceStatus,
    categoryBreakdownHome,
    suggestions,
  };
}

export class FinanceService {
  constructor(
    private readonly db: Database,
    private readonly currencyService: CurrencyService,
  ) {}

  async addExpense(params: {
    userId: string;
    tripId: string;
    category: string;
    title: string;
    amountLocal: number;
    currencyLocal?: string;
    lat?: number;
    lng?: number;
  }) {
    const trip = await this.db.query.trips.findFirst({
      where: and(eq(trips.id, params.tripId), eq(trips.userId, params.userId)),
    });
    if (!trip) {
      throw new Error('Trip not found');
    }

    const user = await this.db.query.users.findFirst({
      where: eq(users.id, params.userId),
    });
    const homeCurrency = user?.homeCurrency ?? 'IDR';
    const localCurrency = (params.currencyLocal ?? trip.localCurrency).toUpperCase();

    const rateInfo = await this.currencyService.getLiveRate(localCurrency, homeCurrency);
    const amountHome = Number((params.amountLocal * rateInfo.rate).toFixed(2));

    const [created] = await this.db
      .insert(expenses)
      .values({
        tripId: trip.id,
        userId: params.userId,
        category: params.category,
        title: params.title.trim(),
        amountLocal: params.amountLocal.toFixed(2),
        currencyLocal: localCurrency,
        exchangeRateToHome: rateInfo.rate.toFixed(6),
        amountHome: amountHome.toFixed(2),
        lat: params.lat ?? null,
        lng: params.lng ?? null,
      })
      .returning();

    return {
      ...created,
      amountLocal: Number(created.amountLocal),
      exchangeRateToHome: Number(created.exchangeRateToHome),
      amountHome: Number(created.amountHome),
      homeCurrency,
    };
  }

  async listExpenses(userId: string, tripId: string) {
    const rows = await this.db
      .select()
      .from(expenses)
      .where(and(eq(expenses.tripId, tripId), eq(expenses.userId, userId)))
      .orderBy(desc(expenses.spentAt));

    return rows.map((row) => ({
      ...row,
      amountLocal: Number(row.amountLocal),
      exchangeRateToHome: Number(row.exchangeRateToHome),
      amountHome: Number(row.amountHome),
    }));
  }

  async deleteExpense(userId: string, expenseId: string): Promise<boolean> {
    const deleted = await this.db
      .delete(expenses)
      .where(and(eq(expenses.id, expenseId), eq(expenses.userId, userId)))
      .returning({ id: expenses.id });
    return deleted.length > 0;
  }

  async getSummary(userId: string, tripId: string): Promise<BudgetSummary> {
    const trip = await this.db.query.trips.findFirst({
      where: and(eq(trips.id, tripId), eq(trips.userId, userId)),
    });
    if (!trip) {
      throw new Error('Trip not found');
    }

    const user = await this.db.query.users.findFirst({
      where: eq(users.id, userId),
    });
    const homeCurrency = user?.homeCurrency ?? 'IDR';

    const [rateInfo, tripExpenses, primaryStay] = await Promise.all([
      this.currencyService.getLiveRate(trip.localCurrency, homeCurrency),
      this.db
        .select()
        .from(expenses)
        .where(and(eq(expenses.tripId, trip.id), eq(expenses.userId, userId))),
      this.db.query.stayAnchors.findFirst({
        where: and(eq(stayAnchors.tripId, trip.id), eq(stayAnchors.isPrimary, true)),
      }),
    ]);

    return calculateTripBudgetSummary({
      tripId: trip.id,
      homeCurrency,
      localCurrency: trip.localCurrency,
      exchangeRateLocalToHome: rateInfo.rate,
      totalBudgetHome: Number(trip.totalBudgetHome),
      startDate: trip.startDate,
      endDate: trip.endDate,
      now: new Date(),
      stayName: primaryStay?.name,
      expensesList: tripExpenses.map((e) => ({
        category: e.category,
        amountHome: Number(e.amountHome),
        amountLocal: Number(e.amountLocal),
      })),
    });
  }
}
