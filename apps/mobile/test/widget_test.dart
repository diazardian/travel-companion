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
          },
          'primaryStay': null,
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
          'base': req.url.queryParameters['base'] ?? 'JPY',
          'target': req.url.queryParameters['target'] ?? 'IDR',
          'rate': 106.0,
          'provider': 'frankfurter',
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
    return http.Response(jsonEncode({}), 404);
  });
}

void main() {
  testWidgets(
      'Nitikara live data & real GPS flow: Splash -> Intro -> Auth -> Calibration -> Live Home/OSM Search/Map -> Logout',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390 * 2, 844 * 2);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues({});
    final cacheDb = InMemoryCacheStore();
    final repo = TravelRepository(
      apiClient: ApiClient(client: _buildLiveMockHttp(), baseUrl: 'http://127.0.0.1:9999'),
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
    expect(find.textContaining('Teman jalan hemat'), findsOneWidget);
    await tester.pumpAndSettle();

    // 1. Intro Slide 1 -> Slide 2 -> Slide 3 -> Auth Gate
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
    await tester.tap(find.text('Simpan & Masuk Aplikasi'));
    await tester.pumpAndSettle();

    // 4. Home Live Hero rendered with live GPS location & API stays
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

    final priceChip = find.text('Rentang Harga');
    await tester.ensureVisible(priceChip);
    await tester.tap(priceChip);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan harga'));
    await tester.pumpAndSettle();
    expect(find.text('Harga Aktif'), findsOneWidget);
    await tester.tap(find.text('Reset filter'));
    await tester.pumpAndSettle();

    expect(find.text('Atraksi dan aktivitas'), findsNothing);

    // 4c. Toggle floating Map pill -> Map mode -> back to List mode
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

    // 6. Open Stay Detail Screen & switch Stay Anchor to Tokyo
    final homeScroll = find
        .descendant(of: find.byType(HomeScreen), matching: find.byType(Scrollable))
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
    await tester.scrollUntilVisible(
      find.text('Tokyo, JP'),
      -300,
      scrollable: homeScroll,
    );
    expect(find.text('Tokyo, JP'), findsWidgets);

    // 7. Navigate to Transit Decoder tab -> tap live station chip 'Inari Station'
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
          .descendant(of: find.byType(TransitScreen), matching: find.byType(Scrollable))
          .first,
    );
    expect(transitWarning, findsOneWidget);

    // 8. Navigate to Nitikara AI Companion tab -> sends live Gemini request
    await tester.tap(find.byTooltip('Nitikara AI'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Makan malam hemat dekat homestay'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Asakusa Kuramae Bunk Stay'), findsWidgets);

    // 9. Navigate to Live Kurs & Wallet tab and log an expense
    await tester.tap(find.byTooltip('Kurs & Budget'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Catat'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Nama Pengeluaran (mis. Ramen)'),
      'Matcha Latte',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Nominal (JPY)'),
      '550',
    );
    await tester.tap(find.text('Simpan Pengeluaran'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Matcha Latte'),
      250,
      scrollable: find
          .descendant(of: find.byType(WalletKursScreen), matching: find.byType(Scrollable))
          .first,
    );
    expect(find.text('Matcha Latte'), findsOneWidget);

    // 10. Navigate to Profile tab -> verify Real GPS card & Logout -> /auth
    await tester.tap(find.byTooltip('Profile'));
    await tester.pumpAndSettle();
    final profileScroll = find
        .descendant(of: find.byType(ProfileScreen), matching: find.byType(Scrollable))
        .first;
    final gpsBtn = find.text('Perbarui Lokasi GPS Perangkat');
    await tester.scrollUntilVisible(gpsBtn, 250, scrollable: profileScroll);
    await tester.ensureVisible(gpsBtn);
    await tester.pumpAndSettle();
    await tester.tap(gpsBtn);
    await tester.pumpAndSettle();
    expect(appState.isUsingDeviceGps, isTrue);

    final logoutBtn = find.text('Keluar Akun');
    await tester.scrollUntilVisible(logoutBtn, -250, scrollable: profileScroll);
    await tester.ensureVisible(logoutBtn);
    await tester.pumpAndSettle();
    await tester.tap(logoutBtn);
    await tester.pumpAndSettle();
    expect(find.text('Masuk untuk mulai perjalanan'), findsOneWidget);

    await cacheDb.close();
  });

  testWidgets('Authenticated session displays personalized logged-in splash before Home',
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
      apiClient: ApiClient(client: _buildLiveMockHttp(), baseUrl: 'http://127.0.0.1:9999'),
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
}
