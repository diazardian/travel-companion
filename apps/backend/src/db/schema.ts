import {
  boolean,
  doublePrecision,
  index,
  integer,
  jsonb,
  numeric,
  pgTable,
  primaryKey,
  text,
  timestamp,
  uuid,
} from 'drizzle-orm/pg-core';

export interface RuleSource {
  title: string;
  publisher: string;
  url: string;
  verifiedAt: string;
}

export interface TransitStep {
  order: number;
  mode: 'walk' | 'rail' | 'metro' | 'bus' | 'ferry';
  lineName: string;
  lineColorHex: string;
  instruction: string;
  platformHint?: string;
  trainTypeWarning?: string;
  exitGate?: string;
  durationMin: number;
  fareLocal: number;
  lat?: number;
  lng?: number;
}

export interface AiItineraryDraftItem {
  dayNumber: number;
  startTime: string;
  endTime?: string;
  title: string;
  category: 'flight' | 'stay' | 'food' | 'activity' | 'transit' | 'free';
  locationName?: string;
  estimatedCostLocal?: number;
  notes?: string;
}

export interface AiActionCard {
  type: 'stay_suggestion' | 'savings_tip' | 'transit_hint' | 'rule_alert' | 'itinerary_plan';
  title: string;
  subtitle: string;
  badge?: string;
  estimatedSavingHome?: number;
  lat?: number;
  lng?: number;
  url?: string;
  itineraryItems?: AiItineraryDraftItem[];
}

export const users = pgTable('users', {
  id: uuid('id').defaultRandom().primaryKey(),
  email: text('email').notNull().unique(),
  passwordHash: text('password_hash'),
  authProvider: text('auth_provider').notNull().default('email'),
  googleSub: text('google_sub').unique(),
  avatarUrl: text('avatar_url'),
  fullName: text('full_name').notNull(),
  homeCountryCode: text('home_country_code').notNull().default('ID'),
  homeCity: text('home_city').notNull().default('Jakarta'),
  homeLat: doublePrecision('home_lat').notNull().default(-6.2088),
  homeLng: doublePrecision('home_lng').notNull().default(106.8456),
  homeCurrency: text('home_currency').notNull().default('IDR'),
  preferredLang: text('preferred_lang').notNull().default('id'),
  createdAt: timestamp('created_at').defaultNow().notNull(),
  updatedAt: timestamp('updated_at').defaultNow().notNull(),
});

export const trips = pgTable(
  'trips',
  {
    id: uuid('id').defaultRandom().primaryKey(),
    userId: uuid('user_id')
      .references(() => users.id, { onDelete: 'cascade' })
      .notNull(),
    title: text('title').notNull(),
    destinationCountryCode: text('destination_country_code').notNull(),
    destinationCity: text('destination_city').notNull(),
    localCurrency: text('local_currency').notNull(),
    startDate: timestamp('start_date').notNull(),
    endDate: timestamp('end_date').notNull(),
    totalBudgetHome: numeric('total_budget_home', { precision: 14, scale: 2 }).notNull(),
    mode: text('mode').notNull().default('planning'),
    travelersCount: integer('travelers_count').notNull().default(1),
    isActive: boolean('is_active').default(true).notNull(),
    createdAt: timestamp('created_at').defaultNow().notNull(),
  },
  (t) => [index('trips_user_active_idx').on(t.userId, t.isActive)],
);

export const itineraryItems = pgTable(
  'itinerary_items',
  {
    id: uuid('id').defaultRandom().primaryKey(),
    tripId: uuid('trip_id')
      .references(() => trips.id, { onDelete: 'cascade' })
      .notNull(),
    userId: uuid('user_id')
      .references(() => users.id, { onDelete: 'cascade' })
      .notNull(),
    dayNumber: integer('day_number').notNull().default(1),
    dateLabel: text('date_label'),
    startTime: text('start_time').notNull().default('09:00'),
    endTime: text('end_time'),
    title: text('title').notNull(),
    category: text('category').notNull().default('activity'),
    locationName: text('location_name'),
    lat: doublePrecision('lat'),
    lng: doublePrecision('lng'),
    estimatedCostLocal: numeric('estimated_cost_local', { precision: 12, scale: 2 }),
    currencyLocal: text('currency_local').notNull().default('USD'),
    notes: text('notes'),
    isCompleted: boolean('is_completed').notNull().default(false),
    sortOrder: integer('sort_order').notNull().default(0),
    createdAt: timestamp('created_at').defaultNow().notNull(),
  },
  (t) => [index('itinerary_trip_day_idx').on(t.tripId, t.dayNumber, t.sortOrder)],
);

export const tripBookings = pgTable(
  'trip_bookings',
  {
    id: uuid('id').defaultRandom().primaryKey(),
    tripId: uuid('trip_id')
      .references(() => trips.id, { onDelete: 'cascade' })
      .notNull(),
    userId: uuid('user_id')
      .references(() => users.id, { onDelete: 'cascade' })
      .notNull(),
    bookingType: text('booking_type').notNull(), // 'flight' | 'hotel'
    title: text('title').notNull(),
    provider: text('provider'),
    confirmationCode: text('confirmation_code'),
    originCode: text('origin_code'),
    destinationCode: text('destination_code'),
    departureTime: text('departure_time'),
    arrivalTime: text('arrival_time'),
    checkInDate: text('check_in_date'),
    checkOutDate: text('check_out_date'),
    address: text('address'),
    lat: doublePrecision('lat'),
    lng: doublePrecision('lng'),
    priceLocal: numeric('price_local', { precision: 12, scale: 2 }),
    currencyLocal: text('currency_local').notNull().default('USD'),
    rawDocumentText: text('raw_document_text'),
    attachmentName: text('attachment_name'),
    isAnchor: boolean('is_anchor').notNull().default(false),
    createdAt: timestamp('created_at').defaultNow().notNull(),
  },
  (t) => [index('trip_bookings_trip_type_idx').on(t.tripId, t.bookingType)],
);

export const stayAnchors = pgTable(
  'stay_anchors',
  {
    id: uuid('id').defaultRandom().primaryKey(),
    tripId: uuid('trip_id')
      .references(() => trips.id, { onDelete: 'cascade' })
      .notNull(),
    userId: uuid('user_id')
      .references(() => users.id, { onDelete: 'cascade' })
      .notNull(),
    name: text('name').notNull(),
    address: text('address'),
    stayType: text('stay_type').notNull().default('homestay'),
    nightlyPriceLocal: numeric('nightly_price_local', { precision: 12, scale: 2 }),
    currencyLocal: text('currency_local').notNull(),
    lat: doublePrecision('lat').notNull(),
    lng: doublePrecision('lng').notNull(),
    externalUrl: text('external_url'),
    isPrimary: boolean('is_primary').default(true).notNull(),
    createdAt: timestamp('created_at').defaultNow().notNull(),
  },
  (t) => [index('stay_anchors_trip_primary_idx').on(t.tripId, t.isPrimary)],
);

export const budgetStays = pgTable(
  'budget_stays',
  {
    id: uuid('id').defaultRandom().primaryKey(),
    countryCode: text('country_code').notNull(),
    city: text('city').notNull(),
    name: text('name').notNull(),
    stayType: text('stay_type').notNull(),
    neighborhood: text('neighborhood').notNull(),
    rating: doublePrecision('rating').notNull().default(4.5),
    nightlyPriceLocal: numeric('nightly_price_local', { precision: 12, scale: 2 }).notNull(),
    currencyLocal: text('currency_local').notNull(),
    lat: doublePrecision('lat').notNull(),
    lng: doublePrecision('lng').notNull(),
    amenities: jsonb('amenities').$type<string[]>().notNull(),
    summary: text('summary').notNull(),
    imageUrl: text('image_url').notNull(),
    bookingUrl: text('booking_url').notNull(),
    createdAt: timestamp('created_at').defaultNow().notNull(),
  },
  (t) => [index('budget_stays_country_city_idx').on(t.countryCode, t.city)],
);

export const localRules = pgTable(
  'local_rules',
  {
    id: uuid('id').defaultRandom().primaryKey(),
    countryCode: text('country_code').notNull(),
    regionName: text('region_name').notNull(),
    category: text('category').notNull(),
    severity: text('severity').notNull(),
    title: text('title').notNull(),
    dontSummary: text('dont_summary').notNull(),
    doInstead: text('do_instead').notNull(),
    centerLat: doublePrecision('center_lat').notNull(),
    centerLng: doublePrecision('center_lng').notNull(),
    radiusMeters: integer('radius_meters').notNull().default(30000),
    sources: jsonb('sources').$type<RuleSource[]>().notNull(),
    isVerified: boolean('is_verified').default(true).notNull(),
    updatedAt: timestamp('updated_at').defaultNow().notNull(),
  },
  (t) => [index('local_rules_country_verified_idx').on(t.countryCode, t.isVerified)],
);

export const transitCorridors = pgTable(
  'transit_corridors',
  {
    id: uuid('id').defaultRandom().primaryKey(),
    countryCode: text('country_code').notNull(),
    city: text('city').notNull(),
    title: text('title').notNull(),
    operatorName: text('operator_name').notNull(),
    lineColorHex: text('line_color_hex').notNull(),
    transitType: text('transit_type').notNull(),
    originName: text('origin_name').notNull(),
    destinationName: text('destination_name').notNull(),
    originLat: doublePrecision('origin_lat').notNull(),
    originLng: doublePrecision('origin_lng').notNull(),
    destLat: doublePrecision('dest_lat').notNull(),
    destLng: doublePrecision('dest_lng').notNull(),
    totalDurationMin: integer('total_duration_min').notNull(),
    totalFareLocal: numeric('total_fare_local', { precision: 12, scale: 2 }).notNull(),
    currencyLocal: text('currency_local').notNull(),
    icCardTip: text('ic_card_tip').notNull(),
    passSuggestion: text('pass_suggestion').notNull(),
    steps: jsonb('steps').$type<TransitStep[]>().notNull(),
    sourceUrl: text('source_url').notNull(),
    updatedAt: timestamp('updated_at').defaultNow().notNull(),
  },
  (t) => [index('transit_corridors_country_city_idx').on(t.countryCode, t.city)],
);

export const expenses = pgTable(
  'expenses',
  {
    id: uuid('id').defaultRandom().primaryKey(),
    tripId: uuid('trip_id')
      .references(() => trips.id, { onDelete: 'cascade' })
      .notNull(),
    userId: uuid('user_id')
      .references(() => users.id, { onDelete: 'cascade' })
      .notNull(),
    category: text('category').notNull(),
    title: text('title').notNull(),
    amountLocal: numeric('amount_local', { precision: 14, scale: 2 }).notNull(),
    currencyLocal: text('currency_local').notNull(),
    exchangeRateToHome: numeric('exchange_rate_to_home', { precision: 14, scale: 6 }).notNull(),
    amountHome: numeric('amount_home', { precision: 14, scale: 2 }).notNull(),
    lat: doublePrecision('lat'),
    lng: doublePrecision('lng'),
    spentAt: timestamp('spent_at').defaultNow().notNull(),
  },
  (t) => [index('expenses_trip_spent_idx').on(t.tripId, t.spentAt)],
);

export const exchangeRates = pgTable(
  'exchange_rates',
  {
    baseCurrency: text('base_currency').notNull(),
    targetCurrency: text('target_currency').notNull(),
    rate: numeric('rate', { precision: 16, scale: 8 }).notNull(),
    provider: text('provider').notNull(),
    fetchedAt: timestamp('fetched_at').defaultNow().notNull(),
  },
  (t) => [primaryKey({ columns: [t.baseCurrency, t.targetCurrency] })],
);

export const aiMessages = pgTable(
  'ai_messages',
  {
    id: uuid('id').defaultRandom().primaryKey(),
    userId: uuid('user_id')
      .references(() => users.id, { onDelete: 'cascade' })
      .notNull(),
    tripId: uuid('trip_id').references(() => trips.id, { onDelete: 'set null' }),
    role: text('role').notNull(),
    content: text('content').notNull(),
    actionCards: jsonb('action_cards').$type<AiActionCard[]>().notNull().default([]),
    contextSnapshot: jsonb('context_snapshot').$type<Record<string, unknown>>().notNull().default({}),
    createdAt: timestamp('created_at').defaultNow().notNull(),
  },
  (t) => [index('ai_messages_user_created_idx').on(t.userId, t.createdAt)],
);
