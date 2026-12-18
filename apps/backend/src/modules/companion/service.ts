import { and, asc, desc, eq } from 'drizzle-orm';
import { z } from 'zod';
import type { Database } from '../../db/client';
import {
  type AiActionCard,
  aiMessages,
  itineraryItems,
  stayAnchors,
  tripBookings,
  trips,
  users,
} from '../../db/schema';
import { env } from '../../env';
import type { GeminiClient } from '../../lib/gemini';
import type { CurrencyService } from '../currency/service';
import type { NuiteeClient } from '../discovery/nuitee';
import type { FinanceService } from '../finance/service';
import type { RulesService } from '../rules/service';
import type { StaysService } from '../stays/service';

const ItineraryDraftSchema = z.object({
  dayNumber: z.coerce.number().int().min(1).catch(1),
  startTime: z.string().catch('09:00'),
  endTime: z.string().optional(),
  title: z.string().min(1),
  category: z.enum(['flight', 'stay', 'food', 'activity', 'transit', 'free']).catch('activity'),
  locationName: z.string().optional(),
  estimatedCostLocal: z.coerce.number().nonnegative().optional(),
  notes: z.string().optional(),
});

const GeminiActionCardSchema = z
  .object({
    type: z
      .enum(['stay_suggestion', 'savings_tip', 'transit_hint', 'rule_alert', 'itinerary_plan'])
      .catch('savings_tip'),
    title: z.string().catch('Saran Nitikara'),
    subtitle: z.string().catch(''),
    badge: z.string().optional(),
    estimatedSavingHome: z.coerce.number().optional(),
    lat: z.coerce.number().optional(),
    lng: z.coerce.number().optional(),
    url: z.string().optional(),
    itineraryItems: z.array(ItineraryDraftSchema).max(15).optional(),
  })
  .passthrough()
  .transform(
    ({ type, title, subtitle, badge, estimatedSavingHome, lat, lng, url, itineraryItems }) => ({
      type,
      title,
      subtitle,
      badge,
      estimatedSavingHome: Number.isFinite(estimatedSavingHome) ? estimatedSavingHome : undefined,
      lat: Number.isFinite(lat) ? lat : undefined,
      lng: Number.isFinite(lng) ? lng : undefined,
      url: typeof url === 'string' && url.length > 0 ? url : undefined,
      itineraryItems: itineraryItems && itineraryItems.length > 0 ? itineraryItems : undefined,
    }),
  );

const GeminiCompanionResponseSchema = z
  .object({
    reply: z.string().min(1),
    actionCards: z.array(GeminiActionCardSchema).max(4).catch([]).default([]),
  })
  .passthrough()
  .transform((value) => ({
    reply: value.reply,
    actionCards: value.actionCards,
  }));

export class CompanionService {
  constructor(
    private readonly db: Database,
    private readonly gemini: GeminiClient,
    private readonly rulesService: RulesService,
    private readonly staysService: StaysService,
    private readonly financeService: FinanceService,
    private readonly currencyService: CurrencyService,
    private readonly nuitee?: NuiteeClient,
  ) {}

  async getHistory(userId: string, tripId?: string) {
    const conditions = [eq(aiMessages.userId, userId)];
    if (tripId) conditions.push(eq(aiMessages.tripId, tripId));

    const rows = await this.db
      .select()
      .from(aiMessages)
      .where(and(...conditions))
      .orderBy(desc(aiMessages.createdAt))
      .limit(30);

    return rows.reverse();
  }

  async clearHistory(userId: string, tripId?: string) {
    const conditions = [eq(aiMessages.userId, userId)];
    if (tripId) conditions.push(eq(aiMessages.tripId, tripId));
    await this.db.delete(aiMessages).where(and(...conditions));
  }

  async chat(params: {
    userId: string;
    message: string;
    lat?: number;
    lng?: number;
    tripId?: string;
    lang?: 'id' | 'en';
    travelMode?: 'planning' | 'travel';
  }) {
    const user = await this.db.query.users.findFirst({ where: eq(users.id, params.userId) });
    if (!user) throw new Error('User not found');

    const replyLang = params.lang ?? (user.preferredLang === 'en' ? 'en' : 'id');
    const isEn = replyLang === 'en';

    const activeTrip = params.tripId
      ? await this.db.query.trips.findFirst({
          where: and(eq(trips.id, params.tripId), eq(trips.userId, params.userId)),
        })
      : await this.db.query.trips.findFirst({
          where: and(eq(trips.userId, params.userId), eq(trips.isActive, true)),
        });

    const [primaryStay, itinerary, bookings, recentChat] = await Promise.all([
      activeTrip
        ? this.db.query.stayAnchors.findFirst({
            where: and(eq(stayAnchors.tripId, activeTrip.id), eq(stayAnchors.isPrimary, true)),
          })
        : Promise.resolve(null),
      activeTrip
        ? this.db
            .select()
            .from(itineraryItems)
            .where(eq(itineraryItems.tripId, activeTrip.id))
            .orderBy(asc(itineraryItems.dayNumber), asc(itineraryItems.sortOrder))
            .limit(20)
        : Promise.resolve([]),
      activeTrip
        ? this.db
            .select()
            .from(tripBookings)
            .where(eq(tripBookings.tripId, activeTrip.id))
            .orderBy(desc(tripBookings.createdAt))
            .limit(10)
        : Promise.resolve([]),
      this.getHistory(user.id, activeTrip?.id),
    ]);

    const refLat = params.lat ?? primaryStay?.lat ?? user.homeLat;
    const refLng = params.lng ?? primaryStay?.lng ?? user.homeLng;

    const [rulesCheck, budgetSummary, nearbyStays, nearbyActivities] = await Promise.all([
      this.rulesService.checkGeoRules({
        lat: refLat,
        lng: refLng,
        userId: user.id,
      }),
      activeTrip ? this.financeService.getSummary(user.id, activeTrip.id) : Promise.resolve(null),
      this.staysService.searchBudgetStays({
        countryCode: activeTrip?.destinationCountryCode,
        lat: refLat,
        lng: refLng,
        anchorLat: primaryStay?.lat,
        anchorLng: primaryStay?.lng,
        homeCurrency: user.homeCurrency,
        useNuitee: true,
        radius: 5000,
      }),
      env.ENABLE_NUITEE_EXPERIENCES &&
      this.nuitee?.configured &&
      (primaryStay || (params.lat !== undefined && params.lng !== undefined)) &&
      /atraksi|aktivitas|wisata|rekomendasi|spontan|hiburan|things to do|activities|attractions|sightseeing|fun|bored/i.test(
        params.message,
      )
        ? this.nuitee
            .tours(
              { lat: primaryStay?.lat ?? refLat, lng: primaryStay?.lng ?? refLng },
              replyLang,
              user.homeCurrency,
            )
            .catch(() => [])
        : Promise.resolve([]),
    ]);

    const localCurrency = activeTrip?.localCurrency ?? rulesCheck.detected.currency;
    const liveRate = await this.currencyService
      .getLiveRate(localCurrency, user.homeCurrency)
      .catch(() => null);

    const activeMode = params.travelMode ?? (activeTrip?.mode === 'travel' ? 'travel' : 'planning');

    const contextSnapshot = {
      travelerName: user.fullName,
      preferredLanguage: replyLang,
      travelMode: activeMode,
      localTimeIso: new Date().toISOString(),
      homeRegion: `${user.homeCity}, ${user.homeCountryCode}`,
      homeCurrency: user.homeCurrency,
      detectedLocation: `${rulesCheck.detected.city}, ${rulesCheck.detected.countryCode}`,
      activeTrip: activeTrip
        ? {
            title: activeTrip.title,
            destination: `${activeTrip.destinationCity}, ${activeTrip.destinationCountryCode}`,
            startDate: activeTrip.startDate.toISOString().slice(0, 10),
            endDate: activeTrip.endDate.toISOString().slice(0, 10),
            totalBudgetHome: Number(activeTrip.totalBudgetHome),
            travelersCount: activeTrip.travelersCount,
          }
        : null,
      stayAnchor: primaryStay
        ? {
            name: primaryStay.name,
            address: primaryStay.address,
            stayType: primaryStay.stayType,
            lat: primaryStay.lat,
            lng: primaryStay.lng,
          }
        : null,
      bookedFlightsAndHotels: bookings.map((b) => ({
        type: b.bookingType,
        title: b.title,
        provider: b.provider,
        confirmationCode: b.confirmationCode,
        route: b.originCode && b.destinationCode ? `${b.originCode}->${b.destinationCode}` : null,
        departureTime: b.departureTime,
        checkInDate: b.checkInDate,
        checkOutDate: b.checkOutDate,
      })),
      itinerarySummary: itinerary.map((i) => ({
        day: i.dayNumber,
        time: i.startTime,
        title: i.title,
        category: i.category,
        location: i.locationName,
        done: i.isCompleted,
      })),
      liveRate: liveRate ? `1 ${liveRate.base} = ${liveRate.rate} ${liveRate.target}` : null,
      budgetSummary: budgetSummary
        ? {
            remainingHome: budgetSummary.remainingBudgetHome,
            safeDailyLocal: budgetSummary.safeDailyBudgetLocal,
            safeDailyHome: budgetSummary.safeDailyBudgetHome,
            paceStatus: budgetSummary.paceStatus,
          }
        : null,
      criticalRules: rulesCheck.rules.slice(0, 4).map((r) => ({
        title: r.title,
        dont: r.dontSummary,
        doInstead: r.doInstead,
      })),
      nearbyStaysCount: nearbyStays.length,
    };

    await this.db.insert(aiMessages).values({
      userId: user.id,
      tripId: activeTrip?.id ?? null,
      role: 'user',
      content: params.message.trim(),
      actionCards: [],
      contextSnapshot,
    });

    const recentConversation = recentChat.slice(-6).map((m) => ({
      role: m.role,
      content: m.content.slice(0, 320),
    }));

    const geminiOut = await this.gemini.generateJson({
      temperature: 0.65,
      systemInstruction: `You are Nitikara, a warm, witty, genuinely helpful personal travel buddy (NEVER stiff, robotic, or overly formal). Talk like a well-traveled friend texting alongside the user.
Language rule: Reply naturally in ${isEn ? 'English' : 'casual, warm Bahasa Indonesia (use "aku/kamu", friendly and concise)'}. Never use em dashes (—).
Capabilities & Grounding:
1. You have full access to the traveler's REAL context: active trip, travelMode ("planning" vs "travel"), Stay Anchor, booked flights & hotels, full itinerary items, budget & daily safe limit, live FX rate, unwritten local rules, and nearby stays/activities. Answer ANY question about their trip data accurately! Never invent exchange rates, PNR codes, or hotel prices not in context.
2. In "travel" mode, act like an attentive buddy on the ground: give instant practical ideas when they are hungry, bored, looking for spontaneous fun nearby, checking their next itinerary stop, or navigating back to their Stay Anchor.
3. In "planning" mode, help brainstorm destinations, estimate realistic budgets, compare stays/flights, or build day-by-day plans.
4. When the user asks you to create or build an itinerary/plan, include an actionCard with type "itinerary_plan" containing an "itineraryItems" array (dayNumber, startTime, title, category, locationName, estimatedCostLocal, notes) so the user can apply it to their trip in one tap!
5. Return valid JSON matching { reply: string, actionCards: [...] } (0 to 3 relevant cards). Allowed card types: "stay_suggestion" | "savings_tip" | "transit_hint" | "rule_alert" | "itinerary_plan".`,
      userPrompt: JSON.stringify({
        userMessage: params.message,
        recentConversation,
        context: contextSnapshot,
        nearbyBudgetStays: nearbyStays.slice(0, 4).map((s) => ({
          name: s.name,
          stayType: s.stayType,
          neighborhood: s.neighborhood,
          nightlyPriceLocal: s.nightlyPriceLocal,
          currencyLocal: s.currencyLocal,
          distanceMeters: s.distanceFromAnchorMeters,
          lat: s.lat,
          lng: s.lng,
        })),
        nearbyActivities: nearbyActivities
          .slice(0, 5)
          .map(({ title, price, currency, distanceMeters }) => ({
            title,
            price,
            currency,
            distanceMeters,
          })),
        financeSuggestions: budgetSummary?.suggestions ?? [],
      }),
      schema: GeminiCompanionResponseSchema,
    });

    let replyText: string;
    let actionCards: AiActionCard[];
    let mode: 'gemini' | 'grounded_fallback';

    if (geminiOut) {
      mode = 'gemini';
      replyText = geminiOut.reply;
      actionCards = geminiOut.actionCards;
    } else {
      mode = 'grounded_fallback';
      const fallback = this.buildGroundedFallback({
        isEn,
        activeMode,
        firstName: user.fullName.split(/\s+/)[0] || 'Traveler',
        userMessage: params.message,
        city: rulesCheck.detected.city,
        homeCurrency: user.homeCurrency,
        localCurrency,
        stayAnchorName: primaryStay?.name ?? null,
        liveRateValue: liveRate?.rate ?? null,
        budgetSummary,
        itineraryCount: itinerary.length,
        nextStop: itinerary.find((i) => !i.isCompleted)?.title ?? null,
        bookingsCount: bookings.length,
        topRules: rulesCheck.rules.slice(0, 2),
        nearbyStays: nearbyStays.slice(0, 2),
        nearbyActivityTitles: nearbyActivities.slice(0, 3).map((activity) => activity.title),
      });
      replyText = fallback.reply;
      actionCards = fallback.actionCards;
    }

    const [savedAssistant] = await this.db
      .insert(aiMessages)
      .values({
        userId: user.id,
        tripId: activeTrip?.id ?? null,
        role: 'assistant',
        content: replyText,
        actionCards,
        contextSnapshot,
      })
      .returning();

    return {
      mode,
      message: savedAssistant,
      contextSnapshot,
    };
  }

  private buildGroundedFallback(input: {
    isEn: boolean;
    activeMode: 'planning' | 'travel';
    firstName: string;
    userMessage: string;
    city: string;
    homeCurrency: string;
    localCurrency: string;
    stayAnchorName: string | null;
    liveRateValue: number | null;
    budgetSummary: Awaited<ReturnType<FinanceService['getSummary']>> | null;
    itineraryCount: number;
    nextStop: string | null;
    bookingsCount: number;
    topRules: Array<{ title: string; doInstead: string }>;
    nearbyActivityTitles: string[];
    nearbyStays: Array<{
      name: string;
      nightlyPriceLocal: number | null;
      distanceFromAnchorMeters: number | null;
      lat: number;
      lng: number;
      bookingUrl: string;
    }>;
  }): { reply: string; actionCards: AiActionCard[] } {
    const wantsPlan = /buat.*itinerary|rencana|plan.*trip|build.*plan|susun.*jadwal/i.test(
      input.userMessage,
    );
    const hungry = /lapar|makan|food|hungry|dinner|lunch|ramen|cafe|kopi/i.test(input.userMessage);
    const stayText = input.stayAnchorName
      ? input.isEn
        ? `around your stay at ${input.stayAnchorName} (${input.city})`
        : `di sekitar penginapanmu ${input.stayAnchorName} (${input.city})`
      : input.isEn
        ? `around ${input.city}`
        : `di area ${input.city}`;

    const budgetText = input.budgetSummary
      ? input.isEn
        ? `Your safe daily budget is ${Math.round(input.budgetSummary.safeDailyBudgetLocal).toLocaleString('en-US')} ${input.localCurrency} (~${Math.round(input.budgetSummary.safeDailyBudgetHome).toLocaleString('en-US')} ${input.homeCurrency}/day).`
        : `Batas aman harianmu saat ini ${Math.round(input.budgetSummary.safeDailyBudgetLocal).toLocaleString('en-US')} ${input.localCurrency} (~${Math.round(input.budgetSummary.safeDailyBudgetHome).toLocaleString('en-US')} ${input.homeCurrency}/hari).`
      : '';

    const nextStopText = input.nextStop
      ? input.isEn
        ? `Next on your itinerary: ${input.nextStop}.`
        : `Agenda terdekat di itinerary kamu: ${input.nextStop}.`
      : '';

    const kursText = input.liveRateValue
      ? input.isEn
        ? `Live rate: 1 ${input.localCurrency} = ${input.liveRateValue.toFixed(2)} ${input.homeCurrency}.`
        : `Kurs sekarang: 1 ${input.localCurrency} = ${input.liveRateValue.toFixed(2)} ${input.homeCurrency}.`
      : '';

    const opener = hungry
      ? input.isEn
        ? `Hey ${input.firstName}, sounds like it's food time! Looking ${stayText}, local neighborhood diners or evening markets within walking distance are usually half the price of tourist strips.`
        : `Hai ${input.firstName}, lagi lapar ya? Di sekitar ${stayText}, warung lokal atau street food 5-10 menit jalan kaki biasanya jauh lebih enak dan hemat dibanding area turis utama.`
      : input.isEn
        ? `Hey ${input.firstName}! I checked your live trip snapshot ${stayText}.`
        : `Hai ${input.firstName}! Aku sudah cek kondisi perjalananmu ${stayText}.`;

    const reply = [
      opener,
      nextStopText,
      budgetText,
      kursText,
      input.topRules[0]
        ? input.isEn
          ? `Quick local heads-up: ${input.topRules[0].title} (${input.topRules[0].doInstead}).`
          : `Catatan etika lokal penting: ${input.topRules[0].title} (${input.topRules[0].doInstead}).`
        : '',
      input.nearbyActivityTitles.length
        ? input.isEn
          ? `Nearby spots worth checking out: ${input.nearbyActivityTitles.join(', ')}.`
          : `Spot sekitar yang seru buat dikunjungi: ${input.nearbyActivityTitles.join(', ')}.`
        : '',
    ]
      .filter(Boolean)
      .join('\n\n');

    const actionCards: AiActionCard[] = [];

    if (wantsPlan) {
      actionCards.push({
        type: 'itinerary_plan',
        title: input.isEn
          ? `Suggested 2-Day ${input.city} Plan`
          : `Rekomendasi Rencana 2 Hari di ${input.city}`,
        subtitle: input.isEn
          ? 'Tap to apply this starter itinerary to your trip.'
          : 'Ketuk untuk langsung menerapkan jadwal awal ini ke trip kamu.',
        badge: 'AI PLAN',
        itineraryItems: [
          {
            dayNumber: 1,
            startTime: '09:30',
            title: input.isEn ? `Morning neighborhood walk in ${input.city}` : `Jalan pagi santai di pusat ${input.city}`,
            category: 'activity',
            locationName: input.city,
          },
          {
            dayNumber: 1,
            startTime: '12:30',
            title: input.isEn ? 'Local budget lunch spot' : 'Makan siang kuliner lokal hemat',
            category: 'food',
            locationName: input.stayAnchorName ?? input.city,
          },
          {
            dayNumber: 1,
            startTime: '17:30',
            title: input.isEn ? 'Sunset viewpoint & evening market' : 'Spot sunset & pasar malam lokal',
            category: 'activity',
            locationName: input.city,
          },
          {
            dayNumber: 2,
            startTime: '09:00',
            title: input.isEn ? `Cultural landmark & local transit ride` : `Wisata budaya & eksplor transportasi lokal`,
            category: 'transit',
            locationName: input.city,
          },
        ],
      });
    }

    if (input.budgetSummary?.suggestions[0]) {
      const s = input.budgetSummary.suggestions[0];
      actionCards.push({
        type: 'savings_tip',
        title: s.title,
        subtitle: s.detail,
        badge: s.severity.toUpperCase(),
        estimatedSavingHome: s.estimatedSavingHome ?? undefined,
      });
    }

    if (input.topRules[0]) {
      actionCards.push({
        type: 'rule_alert',
        title: input.topRules[0].title,
        subtitle: input.topRules[0].doInstead,
        badge: 'LOCAL RULE',
      });
    }

    if (input.nearbyStays[0]) {
      const stay = input.nearbyStays[0];
      actionCards.push({
        type: 'stay_suggestion',
        title: stay.name,
        subtitle: stay.nightlyPriceLocal
          ? `${stay.nightlyPriceLocal} ${input.localCurrency}/night`
          : input.isEn
            ? 'Check live rate'
            : 'Cek harga live',
        badge: stay.distanceFromAnchorMeters
          ? `${(stay.distanceFromAnchorMeters / 1000).toFixed(1)} km`
          : 'NEARBY',
        lat: stay.lat,
        lng: stay.lng,
        url: stay.bookingUrl || undefined,
      });
    }

    return { reply, actionCards };
  }
}
