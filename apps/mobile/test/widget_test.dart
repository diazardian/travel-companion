import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nitikara/data/local/offline_cache_db.dart';
import 'package:nitikara/data/repositories/travel_repository.dart';
import 'package:nitikara/data/services/api_client.dart';
import 'package:nitikara/data/services/google_auth_service.dart';
import 'package:nitikara/data/services/location_service.dart';
import 'package:nitikara/main.dart';
import 'package:nitikara/ui/core/app_state.dart';
import 'package:nitikara/ui/core/widgets/travel_map.dart';
import 'package:nitikara/ui/features/home/home_screen.dart';
import 'package:nitikara/ui/features/profile/profile_screen.dart';
import 'package:nitikara/ui/features/transit/transit_screen.dart';
import 'package:nitikara/ui/features/wallet_kurs/wallet_kurs_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _TestLocationService extends LocationService {
  @override
  Future<DeviceGpsResult> readDeviceGps() async => const DeviceGpsResult(
        lat: 35.0037,
        lng: 135.7756,
        status: GpsReadStatus.ready,
      );
}

class _TestGoogleAuthService extends GoogleAuthService {
  @override
  Future<String> signInAndGetIdToken() async => 'test-google-id-token';

  @override
  Future<void> signOut() async {}
}

MockClient _buildLiveMockHttp() {
  return MockClient((req) async {
    if (req.url.host == 'nominatim.openstreetmap.org') {
      if (req.url.path == '/search') {
        final q = req.url.queryParameters['q'] ?? '';
        if (q.toLowerCase().contains('station')) {
          return http.Response(
            jsonEncode([
              {
                'osm_id': 101,
                'lat': '34.9671',
                'lon': '135.7727',
                'name': 'Inari Station',
                'display_name': 'Inari Station, Fushimi, Kyoto',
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
              'osm_id': 202,
              'lat': '35.6762',
              'lon': '139.6503',
              'name': 'Tokyo',
              'display_name': 'Tokyo, Kanto, Japan',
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
    if (path == '/api/v1/auth/register' || path == '/api/v1/auth/google') {
      return http.Response(
        jsonEncode({
          'token': 'jwt-test-token',
          'user': {
            'id': 'u-test-1',
            'email': 'diaz@nitikara.dev',
            'fullName': 'Diaz Traveler',
            'authProvider': 'email',
            'homeCountryCode': 'ID',
            'homeCity': 'Jakarta',
            'homeLat': -6.2088,
            'homeLng': 106.8456,
            'homeCurrency': 'IDR',
            'preferredLang': 'id',
          },
        }),
        201,
      );
    }
    if (path == '/api/v1/auth/profile') {
      return http.Response(jsonEncode({'user': <String, dynamic>{}}), 200);
    }
    if (path == '/api/v1/auth/me') {
      return http.Response(
        jsonEncode({
          'user': {
            'id': 'u-test-1',
            'email': 'diaz@nitikara.dev',
            'fullName': 'Diaz Kembali',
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
            'id': 'trip-live-1',
            'title': 'Perjalanan Kyoto',
            'destinationCountryCode': 'JP',
            'destinationCity': 'Kyoto',
            'localCurrency': 'JPY',
            'startDate': DateTime.now().toIso8601String(),
            'endDate':
                DateTime.now().add(const Duration(days: 5)).toIso8601String(),
            'totalBudgetHome': 12000000,
            'mode': 'planning',
          },
          'primaryStay': null,
          'itinerary': <dynamic>[],
          'bookings': <dynamic>[],
        }),
        200,
      );
    }
    if (path == '/api/v1/trips/trip-live-1' && req.method == 'PATCH') {
      final decoded = jsonDecode(req.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'trip': {
            'id': 'trip-live-1',
            'title': decoded['title'] ?? 'Perjalanan Kyoto',
            'destinationCountryCode': 'JP',
            'destinationCity': 'Kyoto',
            'localCurrency': 'JPY',
            'startDate': DateTime.now().toIso8601String(),
            'endDate':
                DateTime.now().add(const Duration(days: 5)).toIso8601String(),
            'totalBudgetHome': decoded['totalBudgetHome'] ?? 12000000,
            'mode': decoded['mode'] ?? 'planning',
          },
        }),
        200,
      );
    }
    if (path.endsWith('/stay-anchor')) {
      final decoded = jsonDecode(req.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'primaryStay': {
            'id': 'anchor-server-1',
            'tripId': 'trip-live-1',
            'name': decoded['name'],
            'address': decoded['address'],
            'stayType': decoded['stayType'],
            'nightlyPriceLocal': decoded['nightlyPriceLocal'],
            'currencyLocal': decoded['currencyLocal'],
            'lat': decoded['lat'],
            'lng': decoded['lng'],
          },
        }),
        200,
      );
    }
    if (path == '/api/v1/rules/check') {
      final lng = double.tryParse(req.url.queryParameters['lng'] ?? '') ?? 0;
      final isTokyo = lng > 138.0;
      return http.Response(
        jsonEncode({
          'detected': {
            'countryCode': 'JP',
            'city': isTokyo ? 'Tokyo' : 'Kyoto',
            'currency': 'JPY',
          },
          'isOutsideHome': true,
          'rules': [
            {
              'id': 'rule-gion',
              'countryCode': 'JP',
              'regionName': isTokyo ? 'Tokyo' : 'Kyoto',
              'category': 'legal_fine',
              'severity': 'critical',
              'title': 'Larangan Foto Gang Privat Gion',
              'dontSummary': 'Jangan masuk gang privat.',
              'doInstead': 'Gunakan jalan utama Hanamikoji.',
              'centerLat': 35.0037,
              'centerLng': 135.7756,
              'radiusMeters': 4000,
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
              'id': 'stay-kyoto-kamo',
              'countryCode': 'JP',
              'city': 'Kyoto',
              'name': 'Kamo River Pocket Homestay',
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
              'amenities': ['WiFi', 'Bicycle'],
              'summary': 'Homestay tenang di pinggir Sungai Kamo.',
              'imageUrl': '',
              'bookingUrl': '',
              'source': 'curated',
            },
            {
              'id': 'stay-tokyo-asakusa',
              'countryCode': 'JP',
              'city': 'Tokyo',
              'name': 'Asakusa Kuramae Bunk Stay',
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
              'amenities': ['WiFi', 'Locker'],
              'summary': 'Bunk stay bersih dekat stasiun Toei Asakusa.',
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
      return http.Response(
        jsonEncode({
          'base': req.url.queryParameters['base'] ?? 'USD',
          'target': req.url.queryParameters['target'] ?? 'IDR',
          'rate': 106.0,
          'provider': 'open_er_api',
        }),
        200,
      );
    }
    if (path == '/api/v1/currency/rates') {
      return http.Response(
        jsonEncode({
          'base': req.url.queryParameters['base'] ?? 'JPY',
          'rates': {'IDR': 106.0, 'USD': 0.0065, 'SGD': 0.0087, 'EUR': 0.006},
          'provider': 'open_er_api',
        }),
        200,
      );
    }
    if (path == '/api/v1/transit/decode') {
      return http.Response(
        jsonEncode({
          'guide': {
            'title': 'Asakusa Kuramae Bunk Stay -> Inari Station',
            'operatorName': 'JR Nara Line',
            'lineColorHex': '#B97836',
            'totalDurationMin': 14,
            'totalFareLocal': 150,
            'currencyLocal': 'JPY',
            'icCardTip': 'Gunakan Suica atau ICOCA.',
            'passSuggestion': 'Tidak perlu pass harian untuk rute ini.',
            'sourceUrl': 'https://www.westjr.co.jp',
            'routePoints': [
              {'lat': 35.0037, 'lng': 135.7756},
              {'lat': 34.9671, 'lng': 135.7727},
            ],
            'waypoints': [
              {
                'name': 'Inari Station',
                'lat': 34.9671,
                'lng': 135.7727,
                'kind': 'station',
                'stepOrder': 1,
              },
            ],
            'steps': [
              {
                'order': 1,
                'mode': 'rail',
                'lineName': 'JR Nara Line (Local)',
                'lineColorHex': '#B97836',
                'instruction': 'Naik kereta Local menuju Inari.',
                'platformHint': 'Peron 8',
                'trainTypeWarning':
                    'Jangan naik Miyakoji Rapid Express karena tidak berhenti di Inari.',
                'exitGate': 'East Exit',
                'durationMin': 8,
                'fareLocal': 150,
                'lat': 34.9671,
                'lng': 135.7727,
              },
            ],
          },
        }),
        200,
      );
    }
    if (path == '/api/v1/companion/chat') {
      return http.Response(
        jsonEncode({
          'mode': 'gemini',
          'message': {
            'id': 'ai-live-1',
            'role': 'assistant',
            'content':
                'Rekomendasi hemat dekat Asakusa Kuramae Bunk Stay tersedia.',
            'actionCards': <dynamic>[],
            'createdAt': DateTime.now().toIso8601String(),
          },
        }),
        200,
      );
    }
    if (path == '/api/v1/finance/expenses') {
      return http.Response(
        jsonEncode({
          'expense': {
            'id': 'exp-live-1',
            'amountHome': 58300,
          },
        }),
        201,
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
    if (path == '/api/v1/trips/trip-live-1/itinerary/import') {
      return http.Response(
        jsonEncode({
          'importedCount': 2,
          'items': [
            {
              'id': 'it-1',
              'tripId': 'trip-live-1',
              'dayNumber': 1,
              'startTime': '09:30',
              'title': 'Arrive at Airport',
              'category': 'flight',
              'locationName': 'Kansai Airport (KIX)',
              'isCompleted': false,
            },
            {
              'id': 'it-2',
              'tripId': 'trip-live-1',
              'dayNumber': 1,
              'startTime': '14:00',
              'title': 'Hotel Check-in',
              'category': 'stay',
              'locationName': 'Higashiyama Kyoto',
              'isCompleted': false,
            },
          ],
        }),
        201,
      );
    }
    if (path == '/api/v1/trips/trip-live-1/bookings' && req.method == 'POST') {
      final decoded = jsonDecode(req.body) as Map<String, dynamic>;
      return http.Response(
        jsonEncode({
          'booking': {
            'id': 'bk-1',
            'tripId': 'trip-live-1',
            'bookingType': decoded['bookingType'] ?? 'hotel',
            'title': decoded['title'] ?? 'Booked Hotel',
            'provider': decoded['provider'] ?? 'Agoda',
            'confirmationCode': decoded['confirmationCode'] ?? 'HTL999',
            'locationAddress': decoded['locationAddress'] ?? 'Gion Kyoto',
            'isAnchor': decoded['setAsAnchor'] == true,
          },
          if (decoded['setAsAnchor'] == true)
            'primaryStay': {
              'id': 'anchor-bk-1',
              'tripId': 'trip-live-1',
              'name': decoded['title'] ?? 'Booked Hotel',
              'address': decoded['locationAddress'] ?? 'Gion Kyoto',
              'stayType': 'hotel',
              'nightlyPriceLocal': 9000,
              'currencyLocal': 'JPY',
              'lat': 35.0037,
              'lng': 135.7756,
            },
        }),
        201,
      );
    }
    if (path == '/api/v1/discovery/flights') {
      return http.Response(
        jsonEncode({
          'flights': [
            {
              'airline': 'ANA',
              'flightNumber': 'NH 836',
              'origin': 'CGK',
              'destination': 'KIX',
              'departureAt': '2026-12-20T06:55:00',
              'arrivalAt': '2026-12-20T16:15:00',
              'durationMinutes': 440,
              'stops': 0,
              'price': 6450000,
              'currency': 'IDR',
              'provider': 'skyscanner',
            },
          ],
        }),
        200,
      );
    }
    if (path == '/api/v1/discovery/activities') {
      return http.Response(
        jsonEncode({
          'activities': [
            {
              'id': 'act-1',
              'title': 'Kiyomizu-dera Temple Walk',
              'category': 'culture',
              'distanceMeters': 650,
              'price': 400,
              'currency': 'JPY',
              'lat': 34.9949,
              'lng': 135.7850,
              'provider': 'osm_overpass',
            },
          ],
          'hasMore': false,
          'total': 1,
        }),
        200,
      );
    }
    if (path == '/api/v1/finance/koinu/export-preview') {
      return http.Response(
        jsonEncode({
          'schemaVersion': 'koinu-sync-v1',
          'connected': false,
          'tripId': 'trip-live-1',
          'summary': {'totalBudgetHome': 12000000, 'homeCurrency': 'IDR'},
        }),
        200,
      );
    }
    return http.Response(jsonEncode({}), 404);
  });
}

void main() {
  testWidgets(
      'Nitikara full revamped journey: Splash -> Onboarding -> Auth -> Calibration -> Explore/Travel Mode/Flights/Transit/AI/Live Kurs/Profile Dark Mode & Confirm Logout',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final cacheDb = InMemoryCacheStore();
    final repo = TravelRepository(
      apiClient:
          ApiClient(client: _buildLiveMockHttp(), baseUrl: 'http://127.0.0.1:9999'),
      cacheDb: cacheDb,
    );
    final appState = NitikaraAppState(
      repository: repo,
      locationService: _TestLocationService(),
      googleAuthService: _TestGoogleAuthService(),
    );
    await appState.initialize();

    await tester.pumpWidget(
      NitikaraApp(
        appState: appState,
        allowNetworkFont: false,
        renderMapTiles: false,
        splashDuration: const Duration(milliseconds: 300),
      ),
    );

    // 0. Logged-out splash -> Onboarding
    await tester.pump(const Duration(milliseconds: 80));
    expect(find.textContaining('Teman perjalanan pintar'), findsOneWidget);
    await tester.pumpAndSettle();

    // 1. Bilingual toggle works on Onboarding, then continue in ID
    await tester.tap(find.text('EN'));
    await tester.pumpAndSettle();
    expect(find.text('Skip'), findsOneWidget);
    await tester.tap(find.text('ID'));
    await tester.pumpAndSettle();
    expect(find.text('Lewati'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Masuk atau Daftar Akun'));
    await tester.pumpAndSettle();

    // 2. Auth Gate -> Register
    expect(find.text('Masuk untuk mulai perjalanan'), findsOneWidget);
    await tester.tap(find.text('Daftar Akun'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama Lengkap'),
      'Diaz Traveler',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Email'),
      'diaz@nitikara.dev',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Kata Sandi'),
      'password123',
    );
    await tester.tap(find.text('Buat Akun'));
    await tester.pumpAndSettle();

    // 3. Calibration Grid -> Enter Main App (resolves live GPS in Kyoto)
    expect(find.text('Di mana basis asalmu?'), findsOneWidget);
    await tester.tap(find.text('Simpan & Lanjutkan'));
    await tester.pumpAndSettle();

    // 4. Home Live Hero rendered cleanly with ZERO overflow
    expect(find.text('Siap jelajah Kyoto, Diaz?'), findsOneWidget);
    expect(find.text('Kyoto, JP'), findsWidgets);
    expect(find.text('Kamo River Pocket Homestay'), findsWidgets);
    expect(find.textContaining('aturan lokal di Kyoto'), findsOneWidget);

    // 4b. Open WhereToSheet & PriceRangeSheet
    await tester.tap(find.text('Ke mana berikutnya?'));
    await tester.pumpAndSettle();
    expect(find.text('Gunakan Lokasi GPS Saya Saat Ini'), findsOneWidget);
    await tester.tap(find.text('Tampilkan hasil'));
    await tester.pumpAndSettle();

    // 4c. Switch to Travel Mode via confirmation dialog!
    await tester.tap(find.text('Mode Rencana'));
    await tester.pumpAndSettle();
    expect(find.text('Aktifkan Mode Travel'), findsOneWidget);
    await tester.tap(find.text('Konfirmasi'));
    await tester.pumpAndSettle();
    expect(find.text('Mode Travel Aktif'), findsOneWidget);

    // 4d. Toggle floating Map pill -> Map mode -> back to List mode
    await tester.tap(find.text('Peta'));
    await tester.pumpAndSettle();
    expect(find.text('Daftar'), findsOneWidget);
    expect(tester.getSize(find.byType(TravelMap)).height, greaterThan(300));
    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    // 5. Open Unwritten Rules Hub via Alert Banner
    await tester.tap(find.textContaining('aturan lokal di Kyoto'));
    await tester.pumpAndSettle();
    expect(find.text('Larangan Tidak Tertulis'), findsOneWidget);
    expect(find.textContaining('Gang Privat Gion'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    // 6. Open Stay Detail Screen & set Stay Anchor to Tokyo
    final homeScroll = find
        .descendant(
          of: find.byType(HomeScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    final asakusaCard = find.text('Asakusa Kuramae Bunk Stay');
    await tester.scrollUntilVisible(asakusaCard, 250, scrollable: homeScroll);
    await tester.drag(homeScroll, const Offset(0, -180));
    await tester.pumpAndSettle();
    await tester.tap(asakusaCard);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Jadikan Stay Anchor'));
    await tester.pumpAndSettle();
    expect(find.text('Anchor Aktif'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(appState.rulesCheck.detectedCity, 'Tokyo');

    // 7. Interactive Transit tab -> tap live station chip 'Inari Station' -> Guided Mode
    await tester.tap(find.byTooltip('Transit & Map'));
    await tester.pumpAndSettle();
    final stationChip = find.text('Inari Station');
    await tester.ensureVisible(stationChip);
    await tester.tap(stationChip);
    await tester.pumpAndSettle();
    final transitWarning = find.textContaining('Miyakoji Rapid Express');
    await tester.scrollUntilVisible(
      transitWarning,
      200,
      scrollable: find
          .descendant(
            of: find.byType(TransitScreen),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(transitWarning, findsOneWidget);

    // 8. Nitikara AI Companion tab -> sends live Gemini request
    await tester.tap(find.byTooltip('Nitikara AI'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Lagi lapar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Asakusa Kuramae Bunk Stay'), findsWidgets);

    // 9. Live Kurs & Budget tab -> log expense & verify Koinu card exists
    await tester.tap(find.byTooltip('Kurs & Budget'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Catat'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama Pengeluaran (mis. Makan siang)'),
      'Matcha Latte',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Nominal (JPY)'),
      '550',
    );
    await tester.tap(find.text('Simpan Pengeluaran'));
    await tester.pumpAndSettle();
    final walletScroll = find
        .descendant(
          of: find.byType(WalletKursScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Matcha Latte'),
      250,
      scrollable: walletScroll,
    );
    expect(find.text('Matcha Latte'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sinkronisasi Anggaran Koinu'),
      250,
      scrollable: walletScroll,
    );
    expect(find.text('Sinkronisasi Anggaran Koinu'), findsOneWidget);

    // 10. Revamped Profile -> Dark Mode toggle + Logout confirmation dialog -> /auth
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    final profileScroll = find
        .descendant(
          of: find.byType(ProfileScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    final darkSwitch = find.text('Mode Gelap');
    await tester.scrollUntilVisible(darkSwitch, 200, scrollable: profileScroll);
    await tester.ensureVisible(darkSwitch);
    await tester.pumpAndSettle();
    await tester.tap(darkSwitch);
    await tester.pumpAndSettle();
    expect(appState.isDarkMode, isTrue);

    final logoutBtn = find.text('Keluar Akun');
    await tester.scrollUntilVisible(logoutBtn, 250, scrollable: profileScroll);
    await tester.ensureVisible(logoutBtn);
    await tester.pumpAndSettle();
    await tester.tap(logoutBtn);
    await tester.pumpAndSettle();
    // Verify confirmation dialog prevents accidental logout
    expect(find.text('Keluar dari Nitikara?'), findsOneWidget);
    await tester.tap(find.text('Keluar Akun').last);
    await tester.pumpAndSettle();
    expect(find.text('Masuk untuk mulai perjalanan'), findsOneWidget);

    await cacheDb.close();
  });

  testWidgets(
      'Authenticated session displays personalized logged-in splash before Home',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({
      'nitikara_intro_seen': true,
      'nitikara_calibrated': true,
      'nitikara_jwt': 'jwt-returning-user',
      'nitikara_home_country': 'ID',
      'nitikara_home_city': 'Jakarta',
      'nitikara_home_currency': 'IDR',
      'nitikara_lang': 'id',
    });

    final cacheDb = InMemoryCacheStore();
    final repo = TravelRepository(
      apiClient:
          ApiClient(client: _buildLiveMockHttp(), baseUrl: 'http://127.0.0.1:9999'),
      cacheDb: cacheDb,
    );
    final appState = NitikaraAppState(
      repository: repo,
      locationService: _TestLocationService(),
      googleAuthService: _TestGoogleAuthService(),
    );
    await appState.initialize();

    await tester.pumpWidget(
      NitikaraApp(
        appState: appState,
        allowNetworkFont: false,
        renderMapTiles: false,
        splashDuration: const Duration(milliseconds: 350),
      ),
    );

    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Selamat datang kembali, Diaz'), findsOneWidget);

    await tester.pumpAndSettle();
    expect(find.text('Siap jelajah Kyoto, Diaz?'), findsOneWidget);

    await cacheDb.close();
  });

  testWidgets(
      'English mode: Trip Setup template import, Attractions lazy-load, Flights swap/search/tickets, Live Kurs swap & Koinu preview',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({
      'nitikara_intro_seen': true,
      'nitikara_calibrated': true,
      'nitikara_jwt': 'jwt-en-user',
      'nitikara_home_country': 'ID',
      'nitikara_home_city': 'Jakarta',
      'nitikara_home_currency': 'IDR',
      'nitikara_lang': 'en',
    });

    final cacheDb = InMemoryCacheStore();
    final repo = TravelRepository(
      apiClient: ApiClient(
        client: _buildLiveMockHttp(),
        baseUrl: 'http://127.0.0.1:9999',
      ),
      cacheDb: cacheDb,
    );
    final appState = NitikaraAppState(
      repository: repo,
      locationService: _TestLocationService(),
      googleAuthService: _TestGoogleAuthService(),
    );
    await appState.initialize();
    await appState.updateLanguage('en');

    await tester.pumpWidget(
      NitikaraApp(
        appState: appState,
        allowNetworkFont: false,
        renderMapTiles: false,
        splashDuration: const Duration(milliseconds: 200),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Verify English Home screen & lazy-load Attractions tab
    expect(find.text('Ready to explore Kyoto, Diaz?'), findsOneWidget);
    await tester.tap(find.text('Attractions'));
    await tester.pumpAndSettle();
    expect(find.text('Kiyomizu-dera Temple Walk'), findsOneWidget);

    // 2. Open Trip Setup -> Already have a plan -> Copy template & Import
    await tester.tap(find.text('Plan'));
    await tester.pumpAndSettle();
    expect(find.text('Set Up Your Trip'), findsOneWidget);
    await tester.tap(find.text('I already have an itinerary or bookings'));
    await tester.pumpAndSettle();
    final setupScroll = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('Copy Template'),
      200,
      scrollable: setupScroll,
    );
    await tester.ensureVisible(find.text('Copy Template'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Copy Template'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Import to Trip'),
      200,
      scrollable: setupScroll,
    );
    await tester.ensureVisible(find.text('Import to Trip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Import to Trip'));
    await tester.pumpAndSettle();
    expect(appState.itinerary.length, 2);

    // Navigate back to chooser then Home
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    // 3. Open Flights tab from 3D strip -> Search Flights -> Swap -> Search -> My Tickets
    await tester.tap(find.text('Flights'));
    await tester.pumpAndSettle();
    final homeScroll = find
        .descendant(
          of: find.byType(HomeScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Search Flights'),
      200,
      scrollable: homeScroll,
    );
    await tester.ensureVisible(find.text('Search Flights'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search Flights'));
    await tester.pumpAndSettle();
    expect(find.text('CGK'), findsOneWidget);
    await tester.tap(find.byTooltip('Swap airports'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Swap airports'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Search Flights').last);
    await tester.pumpAndSettle();
    expect(find.textContaining('ANA'), findsWidgets);

    // Switch to My Tickets & attach a booked hotel as Stay Anchor
    await tester.tap(find.textContaining('My Tickets & Hotels'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add Booked Hotel / Anchor'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Hotel / Homestay Name'),
      'Kyoto Ryokan Blossom',
    );
    await tester.ensureVisible(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(appState.primaryStay?.name, 'Kyoto Ryokan Blossom');

    // Back to Home -> Wallet & Live Kurs -> Swap currency & Koinu preview
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Kurs & Budget'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Swap Currencies'));
    await tester.pumpAndSettle();
    final walletScroll = find
        .descendant(
          of: find.byType(WalletKursScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    await tester.scrollUntilVisible(
      find.text('Preview Koinu Export Payload'),
      250,
      scrollable: walletScroll,
    );
    await tester.ensureVisible(find.text('Preview Koinu Export Payload'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preview Koinu Export Payload'));
    await tester.pumpAndSettle();
    expect(find.textContaining('schemaVersion'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    await cacheDb.close();
  });
}
