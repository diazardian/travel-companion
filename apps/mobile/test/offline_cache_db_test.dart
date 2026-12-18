import 'package:flutter_test/flutter_test.dart';
import 'package:nitikara/data/local/offline_cache_db.dart';
import 'package:nitikara/domain/models/finance_models.dart';
import 'package:nitikara/domain/models/local_rule.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  sqfliteFfiInit();

  group('OfflineCacheDb SQLite persistence', () {
    late OfflineCacheDb cacheDb;

    setUp(() {
      cacheDb = OfflineCacheDb(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
    });

    tearDown(() async {
      await cacheDb.close();
    });

    test('persists and retrieves country unwritten rules offline', () async {
      const sampleRule = LocalRule(
        id: 'rule-jp-1',
        countryCode: 'JP',
        regionName: 'Kyoto',
        category: 'legal_fine',
        severity: 'critical',
        title: 'Larangan Foto Gang Privat Gion',
        dontSummary: 'Jangan masuk atau memotret gang privat tanpa izin.',
        doInstead: 'Gunakan jalan utama Hanamikoji yang diperbolehkan.',
        centerLat: 35.0037,
        centerLng: 135.7756,
        radiusMeters: 2500,
        sources: [
          RuleSource(
            title: 'Gion Notice',
            publisher: 'Kyoto City',
            url: 'https://www.city.kyoto.lg.jp/',
            verifiedAt: '2026-01-01',
          ),
        ],
      );

      await cacheDb.saveRulesPack('JP', [sampleRule]);
      final loaded = await cacheDb.getRulesForCountry('JP');
      final codes = await cacheDb.getCachedCountryCodes();

      expect(codes, contains('JP'));
      expect(loaded.length, 1);
      expect(loaded.first.sources.first.url, startsWith('https://'));
    });

    test('persists FX rates, offline expenses, and favorite stays', () async {
      await cacheDb.saveRate(
        const LiveCurrencyRate(
          base: 'JPY',
          target: 'IDR',
          rate: 106.25,
          provider: 'test_provider',
          fetchedAt: '2026-12-11T00:00:00Z',
        ),
      );
      final rate = await cacheDb.getRate('JPY', 'IDR');
      expect(rate, isNotNull);
      expect(rate!.rate, closeTo(106.25, 0.01));
      expect(rate.isCached, isTrue);

      await cacheDb.saveExpense(
        'trip-1',
        TravelExpense(
          id: 'exp-1',
          category: 'food',
          title: 'Onigiri Konbini',
          amountLocal: 180,
          currencyLocal: 'JPY',
          exchangeRateToHome: 106.25,
          amountHome: 19125,
          spentAt: DateTime.utc(2026, 12, 11),
          pendingSync: true,
        ),
      );
      final expenses = await cacheDb.getExpenses('trip-1');
      expect(expenses.length, 1);
      expect(expenses.first.title, 'Onigiri Konbini');

      await cacheDb.toggleSavedStay('stay-osm-1');
      expect(await cacheDb.getSavedStayIds(), contains('stay-osm-1'));
      await cacheDb.toggleSavedStay('stay-osm-1');
      expect(await cacheDb.getSavedStayIds(), isEmpty);
    });
  });
}
