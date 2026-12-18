import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nitikara/data/local/offline_cache_db.dart';
import 'package:nitikara/data/repositories/travel_repository.dart';
import 'package:nitikara/data/services/api_client.dart';
import 'package:nitikara/data/services/google_auth_service.dart';
import 'package:nitikara/data/services/location_service.dart';
import 'package:nitikara/ui/core/app_state.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class _StubLocationService extends LocationService {
  _StubLocationService({this.coords});

  final ({double lat, double lng})? coords;

  @override
  Future<DeviceGpsResult> readDeviceGps() async {
    if (coords == null) {
      return const DeviceGpsResult(status: GpsReadStatus.unavailable);
    }
    return DeviceGpsResult(
      lat: coords!.lat,
      lng: coords!.lng,
      status: GpsReadStatus.ready,
    );
  }
}

class _FakeGoogleAuthService extends GoogleAuthService {
  @override
  Future<String> signInAndGetIdToken() async => 'fake-google-id-token';

  @override
  Future<void> signOut() async {}
}

MockClient _liveBackendMock() {
  return MockClient((req) async {
    if (req.url.host == 'nominatim.openstreetmap.org') {
      if (req.url.path == '/search') {
        final q = req.url.queryParameters['q'] ?? '';
        if (q.toLowerCase().contains('station')) {
          return http.Response(
            jsonEncode([
              {
                'osm_id': 11,
                'lat': '34.9671',
                'lon': '135.7727',
                'name': 'Inari Station',
                'display_name': 'Inari Station, Fushimi, Kyoto, Japan',
                'type': 'station',
                'address': {'city': 'Kyoto', 'country_code': 'jp'},
              },
            ]),
            200,
          );
        }
        return http.Response(
          jsonEncode([
            {
              'osm_id': 22,
              'lat': '35.6762',
              'lon': '139.6503',
              'name': 'Tokyo',
              'display_name': 'Tokyo, Japan',
              'type': 'city',
              'address': {'city': 'Tokyo', 'country_code': 'jp'},
            },
          ]),
          200,
        );
      }
      return http.Response('[]', 200);
    }

    final path = req.url.path;
    if (path == '/api/v1/rules/check') {
      final lat = double.tryParse(req.url.queryParameters['lat'] ?? '') ?? 0;
      final inJakarta = lat < 0;
      return http.Response(
        jsonEncode({
          'detected': {
            'countryCode': inJakarta ? 'ID' : 'JP',
            'city': inJakarta ? 'Jakarta' : 'Kyoto',
            'currency': inJakarta ? 'IDR' : 'JPY',
          },
          'isOutsideHome': !inJakarta,
          'rules': inJakarta
              ? <dynamic>[]
              : [
                  {
                    'id': 'rule-1',
                    'countryCode': 'JP',
                    'regionName': 'Kyoto',
                    'category': 'legal_fine',
                    'severity': 'critical',
                    'title': 'Larangan Foto Gang Privat Gion',
                    'dontSummary': 'Jangan masuk gang privat.',
                    'doInstead': 'Gunakan jalan utama.',
                    'centerLat': 35.0037,
                    'centerLng': 135.7756,
                    'radiusMeters': 3000,
                    'sources': <dynamic>[],
                  },
                ],
        }),
        200,
      );
    }
    if (path == '/api/v1/stays/budget') {
      return http.Response(
        jsonEncode({
          'stays': [
            {
              'id': 'stay-1',
              'countryCode': 'JP',
              'city': 'Kyoto',
              'name': 'Live Kyoto Stay',
              'stayType': 'homestay',
              'neighborhood': 'Higashiyama',
              'rating': 4.8,
              'nightlyPriceLocal': 5400,
              'currencyLocal': 'JPY',
              'nightlyPriceHome': 570000,
              'homeCurrency': 'IDR',
              'lat': 34.9965,
              'lng': 135.7689,
              'distanceFromAnchorMeters': 420,
              'amenities': ['WiFi'],
              'summary': 'Live server stay',
              'imageUrl': '',
              'bookingUrl': '',
              'source': 'curated',
            },
            {
              'id': 'stay-2',
              'countryCode': 'JP',
              'city': 'Tokyo',
              'name': 'Asakusa Live Bunk',
              'stayType': 'hostel',
              'neighborhood': 'Kuramae',
              'rating': 4.6,
              'nightlyPriceLocal': 4600,
              'currencyLocal': 'JPY',
              'nightlyPriceHome': 485000,
              'homeCurrency': 'IDR',
              'lat': 35.7126,
              'lng': 139.7966,
              'distanceFromAnchorMeters': 900,
              'amenities': ['WiFi'],
              'summary': 'Hostel dekat stasiun Kuramae',
              'imageUrl': '',
              'bookingUrl': '',
              'source': 'curated',
            },
          ],
        }),
        200,
      );
    }
    if (path == '/api/v1/currency/live') {
      final base = req.url.queryParameters['base'] ?? 'JPY';
      final target = req.url.queryParameters['target'] ?? 'IDR';
      return http.Response(
        jsonEncode({
          'base': base,
          'target': target,
          'rate': base == target ? 1.0 : 106.0,
          'provider': 'frankfurter',
        }),
        200,
      );
    }
    if (path == '/api/v1/auth/google') {
      return http.Response(
        jsonEncode({
          'token': 'jwt-google-123',
          'user': {
            'id': 'u-1',
            'email': 'diaz@gmail.com',
            'fullName': 'Diaz Google',
            'authProvider': 'google',
            'homeCountryCode': 'ID',
            'homeCity': 'Jakarta',
            'homeLat': -6.2088,
            'homeLng': 106.8456,
            'homeCurrency': 'IDR',
            'preferredLang': 'id',
          },
        }),
        200,
      );
    }
    if (path == '/api/v1/trips/active') {
      return http.Response(
        jsonEncode({
          'trip': {
            'id': 'trip-server-1',
            'title': 'Perjalanan Kyoto',
            'destinationCountryCode': 'JP',
            'destinationCity': 'Kyoto',
            'localCurrency': 'JPY',
            'startDate': DateTime.now().toIso8601String(),
            'endDate': DateTime.now().add(const Duration(days: 5)).toIso8601String(),
            'totalBudgetHome': 15000000,
          },
          'primaryStay': null,
        }),
        200,
      );
    }
    if (path.startsWith('/api/v1/finance/expenses/')) {
      return http.Response(jsonEncode({'expenses': <dynamic>[]}), 200);
    }
    if (path.startsWith('/api/v1/finance/summary/')) {
      return http.Response(jsonEncode({}), 404);
    }
    if (path == '/api/v1/companion/history') {
      return http.Response(jsonEncode({'messages': <dynamic>[]}), 200);
    }
    if (path == '/api/v1/companion/chat') {
      return http.Response(
        jsonEncode({
          'mode': 'gemini',
          'message': {
            'id': 'ai-1',
            'role': 'assistant',
            'content': 'Halo dari Gemini 3.5 Flash!',
            'actionCards': <dynamic>[],
            'createdAt': DateTime.now().toIso8601String(),
          },
        }),
        200,
      );
    }
    return http.Response(jsonEncode({}), 404);
  });
}

void main() {
  sqfliteFfiInit();

  group('NitikaraAppState Live ViewModel', () {
    late OfflineCacheDb cacheDb;
    late NitikaraAppState appState;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      cacheDb = OfflineCacheDb(
        factory: databaseFactoryFfi,
        customPath: inMemoryDatabasePath,
      );
      final repo = TravelRepository(
        apiClient: ApiClient(client: _liveBackendMock(), baseUrl: 'http://127.0.0.1:9999'),
        cacheDb: cacheDb,
      );
      appState = NitikaraAppState(
        repository: repo,
        locationService: _StubLocationService(coords: (lat: 35.0037, lng: 135.7756)),
      );
      await appState.initialize();
    });

    tearDown(() async {
      await cacheDb.close();
    });

    test('uses live device GPS on initialize and switches cleanly between destinations',
        () async {
      expect(appState.isUsingDeviceGps, isTrue);
      expect(appState.rulesCheck.detectedCity, 'Kyoto');
      expect(appState.rulesCheck.isOutsideHome, isTrue);
      expect(appState.rulesCheck.rules, isNotEmpty);
      expect(appState.primaryStay, isNull);

      await appState.switchLocation(-6.2088, 106.8456);
      expect(appState.isUsingDeviceGps, isFalse);
      expect(appState.rulesCheck.detectedCity, 'Jakarta');
      expect(appState.rulesCheck.isOutsideHome, isFalse);
      expect(appState.rulesCheck.rules, isEmpty);
    });

    test('logs expenses, computes budget pace, and searches real OSM places',
        () async {
      await appState.logExpense(
        category: 'food',
        title: 'Udon Bowl',
        amountLocal: 900,
      );

      final summary = appState.computeBudgetSummary();
      expect(summary.totalSpentLocal, 900);
      expect(summary.safeDailyBudgetLocal, greaterThan(0));
      expect(summary.suggestions.any((s) => s.code == 'LOCAL_FOOD_SWAP'), isTrue);

      final places = await appState.searchPlaces('Tokyo');
      expect(places.length, 1);
      expect(places.first.city, 'Tokyo');
    });

    test('Google Sign-In authenticates, syncs trip, and calls live Gemini API',
        () async {
      final repo = TravelRepository(
        apiClient: ApiClient(client: _liveBackendMock(), baseUrl: 'http://127.0.0.1:3001'),
        cacheDb: cacheDb,
      );
      final liveState = NitikaraAppState(
        repository: repo,
        locationService: _StubLocationService(coords: (lat: 35.0037, lng: 135.7756)),
        googleAuthService: _FakeGoogleAuthService(),
      );

      final ok = await liveState.signInWithGoogle();
      expect(ok, isTrue);
      expect(liveState.isAuthenticated, isTrue);
      expect(liveState.activeTrip.id, 'trip-server-1');

      await liveState.askCompanion('Rekomendasi hemat');
      expect(liveState.companionError, isNull);
      expect(liveState.chatMessages.last.mode, 'gemini');
      expect(liveState.chatMessages.last.content, contains('Gemini 3.5 Flash'));
    });

    test('filters stays by type/query/price and toggles explore map & splash state',
        () async {
      expect(appState.launchSplashDone, isFalse);
      appState.markLaunchSplashDone();
      expect(appState.launchSplashDone, isTrue);

      expect(appState.showExploreMap, isFalse);
      appState.toggleExploreMap();
      expect(appState.showExploreMap, isTrue);
      appState.toggleExploreMap(false);
      expect(appState.showExploreMap, isFalse);

      expect(appState.stays.length, 2);

      appState.setStaySearchFilters(stayType: 'hostel');
      expect(appState.filteredStays.length, 1);
      expect(appState.filteredStays.first.stayType, 'hostel');

      appState.setStaySearchFilters(
        stayType: 'all',
        minPrice: 4000,
        maxPrice: 5000,
      );
      expect(appState.filteredStays.length, 1);

      appState.setStaySearchFilters(query: 'Kyoto', resetPrices: true);
      expect(appState.filteredStays.length, 1);
      expect(appState.filteredStays.first.city, 'Kyoto');
    });

    test('imports itinerary CSV, sets Travel Mode, caches destination context, and supports dark mode',
        () async {
      final count = await appState.importItinerary(
        format: 'csv',
        content:
            'day,time,category,title,location,cost,notes\n1,09:00,flight,Arrive KIX,Osaka,0,T1\n1,15:00,stay,Check in,Kyoto,0,Anchor',
      );
      expect(count, 2);
      expect(appState.itinerary.length, 2);

      await appState.toggleItineraryDone(appState.itinerary.first.id);
      expect(appState.itinerary.first.isCompleted, isTrue);

      await appState.setTravelMode('travel');
      expect(appState.isTravelMode, isTrue);

      await appState.setDarkMode(true);
      expect(appState.isDarkMode, isTrue);

      // Calling ensureDestinationContextLoaded when already loaded should keep stays without resetting
      final prevCount = appState.stays.length;
      await appState.ensureDestinationContextLoaded();
      expect(appState.stays.length, prevCount);
    });
  });
}
