import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/models/companion_models.dart';
import '../../domain/models/finance_models.dart';
import '../../domain/models/discovery_models.dart';
import '../../domain/models/local_rule.dart';
import '../../domain/models/transit_models.dart';
import '../../domain/models/traveler_profile.dart';
import '../../domain/models/trip_models.dart';
import '../local/offline_cache_db.dart';
import '../services/api_client.dart';
import '../services/google_auth_service.dart';
import '../services/location_service.dart';

class LivePlaceSuggestion {
  final String name;
  final String displayName;
  final String countryCode;
  final String city;
  final double lat;
  final double lng;
  final String kind;

  const LivePlaceSuggestion({
    required this.name,
    required this.displayName,
    required this.countryCode,
    required this.city,
    required this.lat,
    required this.lng,
    required this.kind,
  });
}

typedef DestinationSuggestion = ({
  String? id,
  String name,
  String displayName,
  String kind,
  LivePlaceSuggestion? resolved,
});

class ServerTripSyncResult {
  final TravelTrip trip;
  final StayAnchor? primaryStay;
  final List<TravelExpense> expenses;
  final BudgetSummary? summary;
  final List<CompanionMessage> chatHistory;

  const ServerTripSyncResult({
    required this.trip,
    required this.primaryStay,
    required this.expenses,
    required this.summary,
    required this.chatHistory,
  });
}

class TravelRepository {
  TravelRepository({
    required this._apiClient,
    required this._cacheDb,
  });

  final ApiClient _apiClient;
  final CacheStore _cacheDb;

  static const _kTokenKey = 'nitikara_jwt';
  static const _kIntroSeenKey = 'nitikara_intro_seen';
  static const _kCalibratedKey = 'nitikara_calibrated';
  static const _kHomeCountryKey = 'nitikara_home_country';
  static const _kHomeCityKey = 'nitikara_home_city';
  static const _kHomeLatKey = 'nitikara_home_lat';
  static const _kHomeLngKey = 'nitikara_home_lng';
  static const _kHomeCurrencyKey = 'nitikara_home_currency';
  static const _kLangKey = 'nitikara_lang';
  static const _kActiveTripIdKey = 'nitikara_active_trip_id';

  bool get isAuthenticated =>
      _apiClient.authToken != null && _apiClient.authToken!.isNotEmpty;

  Future<
      ({
        bool introSeen,
        bool calibrated,
        TravelerProfile profile,
        String? activeTripId,
      })> loadSession({bool fetchRemoteProfile = true}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kTokenKey);
    if (token != null && token.isNotEmpty) {
      _apiClient.authToken = token;
    }

    final introSeen = prefs.getBool(_kIntroSeenKey) ?? false;
    final calibrated = prefs.getBool(_kCalibratedKey) ?? false;
    final activeTripId = prefs.getString(_kActiveTripIdKey);
    var profile = TravelerProfile.guestDefault().copyWith(
      homeCountryCode: prefs.getString(_kHomeCountryKey) ?? 'ID',
      homeCity: prefs.getString(_kHomeCityKey) ?? 'Jakarta',
      homeLat: prefs.getDouble(_kHomeLatKey) ?? -6.2088,
      homeLng: prefs.getDouble(_kHomeLngKey) ?? 106.8456,
      homeCurrency: prefs.getString(_kHomeCurrencyKey) ?? 'IDR',
      preferredLang: prefs.getString(_kLangKey) ?? 'id',
    );

    if (fetchRemoteProfile && token != null && token.isNotEmpty) {
      profile = await fetchRemoteProfileOrKeep(profile);
    }

    return (
      introSeen: introSeen,
      calibrated: calibrated,
      profile: profile,
      activeTripId: activeTripId,
    );
  }

  Future<TravelerProfile> fetchRemoteProfileOrKeep(
    TravelerProfile fallback,
  ) async {
    if (!isAuthenticated) return fallback;
    final prefs = await SharedPreferences.getInstance();
    try {
      final me = await _apiClient.getJson('/api/v1/auth/me');
      if (me['user'] is Map<String, dynamic>) {
        return TravelerProfile.fromJson(me['user'] as Map<String, dynamic>);
      }
    } catch (err) {
      if (err is ApiException && err.statusCode == 401) {
        _apiClient.authToken = null;
        await prefs.remove(_kTokenKey);
      }
    }
    return fallback;
  }

  Future<void> markIntroSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIntroSeenKey, true);
  }

  Future<TravelerProfile> loginWithGoogle({
    required GoogleAuthService googleAuth,
    required TravelerProfile currentPrefs,
  }) async {
    final idToken = await googleAuth.signInAndGetIdToken();
    final res = await _apiClient.postJson('/api/v1/auth/google', {
      'idToken': idToken,
      'homeCountryCode': currentPrefs.homeCountryCode,
      'homeCity': currentPrefs.homeCity,
      'homeLat': currentPrefs.homeLat,
      'homeLng': currentPrefs.homeLng,
      'homeCurrency': currentPrefs.homeCurrency,
      'preferredLang': currentPrefs.preferredLang,
    });
    return _persistAuthResponse(res);
  }

  Future<TravelerProfile> loginWithEmail({
    required String email,
    required String password,
  }) async {
    final res = await _apiClient.postJson('/api/v1/auth/login', {
      'email': email.trim(),
      'password': password,
    });
    return _persistAuthResponse(res);
  }

  Future<TravelerProfile> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
    required TravelerProfile currentPrefs,
  }) async {
    final res = await _apiClient.postJson('/api/v1/auth/register', {
      'fullName': fullName.trim(),
      'email': email.trim(),
      'password': password,
      'homeCountryCode': currentPrefs.homeCountryCode,
      'homeCity': currentPrefs.homeCity,
      'homeLat': currentPrefs.homeLat,
      'homeLng': currentPrefs.homeLng,
      'homeCurrency': currentPrefs.homeCurrency,
      'preferredLang': currentPrefs.preferredLang,
    });
    return _persistAuthResponse(res);
  }

  Future<TravelerProfile> _persistAuthResponse(Map<String, dynamic> res) async {
    final token = res['token'] as String? ?? '';
    final userMap = res['user'] as Map<String, dynamic>? ?? {};
    final profile = TravelerProfile.fromJson(userMap);

    _apiClient.authToken = token;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTokenKey, token);
    await prefs.setBool(_kIntroSeenKey, true);
    await prefs.setString(_kHomeCountryKey, profile.homeCountryCode);
    await prefs.setString(_kHomeCityKey, profile.homeCity);
    await prefs.setDouble(_kHomeLatKey, profile.homeLat);
    await prefs.setDouble(_kHomeLngKey, profile.homeLng);
    await prefs.setString(_kHomeCurrencyKey, profile.homeCurrency);
    await prefs.setString(_kLangKey, profile.preferredLang);
    return profile;
  }

  Future<void> logout(GoogleAuthService googleAuth) async {
    _apiClient.authToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kTokenKey);
    await prefs.remove(_kActiveTripIdKey);
    await googleAuth.signOut();
  }

  Future<void> saveOnboardingPreferences(TravelerProfile profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kIntroSeenKey, true);
    await prefs.setBool(_kCalibratedKey, true);
    await prefs.setString(_kHomeCountryKey, profile.homeCountryCode);
    await prefs.setString(_kHomeCityKey, profile.homeCity);
    await prefs.setDouble(_kHomeLatKey, profile.homeLat);
    await prefs.setDouble(_kHomeLngKey, profile.homeLng);
    await prefs.setString(_kHomeCurrencyKey, profile.homeCurrency);
    await prefs.setString(_kLangKey, profile.preferredLang);

    if (isAuthenticated) {
      try {
        await _apiClient.patchJson('/api/v1/auth/profile', {
          'homeCountryCode': profile.homeCountryCode,
          'homeCity': profile.homeCity,
          'homeLat': profile.homeLat,
          'homeLng': profile.homeLng,
          'homeCurrency': profile.homeCurrency,
          'preferredLang': profile.preferredLang,
        });
      } catch (_) {
        // Offline-safe: persisted locally.
      }
    }
  }

  Future<ServerTripSyncResult?> syncActiveTripAndFinance({
    required TravelTrip fallbackTrip,
    required StayAnchor? fallbackStay,
    required List<TravelExpense> localExpenses,
  }) async {
    if (!isAuthenticated) return null;

    final activeRes = await _apiClient.getJson('/api/v1/trips/active');
    Map<String, dynamic>? tripMap = activeRes['trip'] as Map<String, dynamic>?;
    Map<String, dynamic>? stayMap = activeRes['primaryStay'] as Map<String, dynamic>?;

    if (tripMap == null) {
      final createdRes = await _apiClient.postJson('/api/v1/trips', {
        'title': fallbackTrip.title,
        'destinationCountryCode': fallbackTrip.destinationCountryCode,
        'destinationCity': fallbackTrip.destinationCity,
        'localCurrency': fallbackTrip.localCurrency,
        'startDate': fallbackTrip.startDate.toIso8601String(),
        'endDate': fallbackTrip.endDate.toIso8601String(),
        'totalBudgetHome': fallbackTrip.totalBudgetHome,
        'isActive': true,
        if (fallbackStay != null)
          'stayAnchor': {
            'name': fallbackStay.name,
            'address': fallbackStay.address,
            'stayType': fallbackStay.stayType,
            if (fallbackStay.nightlyPriceLocal != null)
              'nightlyPriceLocal': fallbackStay.nightlyPriceLocal,
            'lat': fallbackStay.lat,
            'lng': fallbackStay.lng,
          },
      });
      tripMap = createdRes['trip'] as Map<String, dynamic>;
      stayMap = createdRes['primaryStay'] as Map<String, dynamic>?;
    }

    final trip = TravelTrip.fromJson(tripMap);
    final primaryStay = stayMap != null ? StayAnchor.fromJson(stayMap) : null;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kActiveTripIdKey, trip.id);

    for (final pending in localExpenses.where((e) => e.pendingSync)) {
      try {
        final expRes = await _apiClient.postJson('/api/v1/finance/expenses', {
          'tripId': trip.id,
          'category': pending.category,
          'title': pending.title,
          'amountLocal': pending.amountLocal,
          'currencyLocal': pending.currencyLocal,
        });
        final syncedMap = expRes['expense'] as Map<String, dynamic>;
        await _cacheDb.saveExpense(
          trip.id,
          TravelExpense.fromJson({...syncedMap, 'pendingSync': false}),
        );
      } catch (_) {
        // Keep queued for next sync attempt.
      }
    }

    Future<Map<String, dynamic>> safeGet(String path) async {
      try {
        return await _apiClient.getJson(path);
      } catch (_) {
        return <String, dynamic>{};
      }
    }

    final [expListRes, summaryRes, historyRes] = await Future.wait([
      safeGet('/api/v1/finance/expenses/${trip.id}'),
      safeGet('/api/v1/finance/summary/${trip.id}'),
      safeGet('/api/v1/companion/history?tripId=${trip.id}'),
    ]);

    final serverExpenses = (expListRes['expenses'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map((e) => TravelExpense.fromJson({...e, 'pendingSync': false}))
        .toList();

    for (final exp in serverExpenses) {
      await _cacheDb.saveExpense(trip.id, exp);
    }

    final summaryMap = summaryRes['summary'] as Map<String, dynamic>?;
    final summary = summaryMap != null ? BudgetSummary.fromJson(summaryMap) : null;

    final history = (historyRes['messages'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map((m) => CompanionMessage.fromJson(m, mode: 'gemini'))
        .toList();

    return ServerTripSyncResult(
      trip: trip,
      primaryStay: primaryStay,
      expenses: serverExpenses,
      summary: summary,
      chatHistory: history,
    );
  }

  Future<StayAnchor?> setStayAnchorOnServer({
    required String tripId,
    required BudgetStay stay,
  }) async {
    if (!isAuthenticated) return null;
    try {
      final res = await _apiClient.postJson('/api/v1/trips/$tripId/stay-anchor', {
        'name': stay.name,
        'address': '${stay.neighborhood}, ${stay.city}',
        'stayType': stay.stayType,
        if (stay.nightlyPriceLocal != null) 'nightlyPriceLocal': stay.nightlyPriceLocal,
        'currencyLocal': stay.currencyLocal,
        'lat': stay.lat,
        'lng': stay.lng,
      });
      if (res['primaryStay'] is Map<String, dynamic>) {
        return StayAnchor.fromJson(res['primaryStay'] as Map<String, dynamic>);
      }
    } catch (_) {
      // Caller still keeps local primaryStay updated immediately.
    }
    return null;
  }

  Future<GeoRulesCheckResult> checkGeoRules({
    required double lat,
    required double lng,
    required TravelerProfile profile,
  }) async {
    try {
      final res = await _apiClient.getJson(
        '/api/v1/rules/check?lat=$lat&lng=$lng&homeCountryCode=${profile.homeCountryCode}&homeCity=${Uri.encodeComponent(profile.homeCity)}&homeLat=${profile.homeLat}&homeLng=${profile.homeLng}',
      );
      final detected = res['detected'] as Map<String, dynamic>? ?? {};
      final countryCode =
          (detected['countryCode'] as String? ?? profile.homeCountryCode)
              .toUpperCase();
      final city = detected['city'] as String? ?? profile.homeCity;
      final currency =
          (detected['currency'] as String? ?? _currencyForCountry(countryCode))
              .toUpperCase();
      final isOutside = res['isOutsideHome'] as bool? ?? false;
      final rules = (res['rules'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(LocalRule.fromJson)
          .toList();

      if (rules.isNotEmpty) {
        await _cacheDb.saveRulesPack(countryCode, rules);
      }

      return GeoRulesCheckResult(
        detectedCountryCode: countryCode,
        detectedCity: city,
        detectedCurrency: currency,
        isOutsideHome: isOutside,
        rules: rules,
        fromOfflineCache: false,
      );
    } catch (_) {
      final reverse = await _reverseGeocodeNominatim(lat, lng);
      final countryCode = (reverse?.countryCode ?? profile.homeCountryCode).toUpperCase();
      final city = reverse?.city ?? profile.homeCity;
      final currency = _currencyForCountry(countryCode);
      final distFromHome = LocationService.haversineMeters(
        lat,
        lng,
        profile.homeLat,
        profile.homeLng,
      );
      final isOutside =
          countryCode != profile.homeCountryCode || distFromHome > 45000;

      final cachedRules = await _cacheDb.getRulesForCountry(countryCode);
      final activeRules = isOutside
          ? cachedRules
              .where((r) =>
                  r.regionName.toLowerCase() == 'national' ||
                  LocationService.haversineMeters(
                          lat, lng, r.centerLat, r.centerLng) <=
                      r.radiusMeters)
              .toList()
          : <LocalRule>[];

      return GeoRulesCheckResult(
        detectedCountryCode: countryCode,
        detectedCity: city,
        detectedCurrency: currency,
        isOutsideHome: isOutside,
        rules: activeRules,
        fromOfflineCache: true,
      );
    }
  }

  Future<({String countryCode, String city})?> _reverseGeocodeNominatim(
    double lat,
    double lng,
  ) async {
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/reverse?format=jsonv2&lat=$lat&lon=$lng&zoom=10&addressdetails=1',
      );
      final data = await _apiClient.getExternalJson(uri);
      if (data is! Map<String, dynamic>) return null;
      final addr = data['address'] as Map<String, dynamic>?;
      if (addr == null) return null;
      final cc = (addr['country_code'] as String?)?.toUpperCase();
      final city = (addr['city'] as String?) ??
          (addr['town'] as String?) ??
          (addr['state_district'] as String?) ??
          (addr['state'] as String?);
      if (cc == null || cc.isEmpty) return null;
      return (countryCode: cc, city: city ?? cc);
    } catch (_) {
      return null;
    }
  }

  Future<int> downloadCountryPack(String countryCode) async {
    final res = await _apiClient.getJson('/api/v1/rules/pack/$countryCode');
    final rules = (res['rules'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(LocalRule.fromJson)
        .toList();
    await _cacheDb.saveRulesPack(countryCode, rules);
    return rules.length;
  }

  Future<List<String>> getDownloadedCountryPacks() =>
      _cacheDb.getCachedCountryCodes();

  Future<List<BudgetStay>> fetchBudgetStays({
    required String countryCode,
    required String city,
    required double lat,
    required double lng,
    double? anchorLat,
    double? anchorLng,
    required String homeCurrency,
    HotelRateSearch? rateSearch,
    String? guestNationality,
  }) async {
    try {
      final path = Uri(path: '/api/v1/stays/budget', queryParameters: {
        'countryCode': countryCode,
        if (city.trim().isNotEmpty) 'city': city.trim(),
        'lat': '$lat',
        'lng': '$lng',
        if (anchorLat != null && anchorLng != null) ...{
          'anchorLat': '$anchorLat', 'anchorLng': '$anchorLng',
        },
        'homeCurrency': homeCurrency,
        'includeOsm': 'true',
        'radius': '5000',
        if (rateSearch != null && guestNationality != null) ...{
          'checkin': rateSearch.checkin,
          'checkout': rateSearch.checkout,
          'adults': '${rateSearch.adults}',
          'guestNationality': guestNationality,
        },
      });
      final res = await _apiClient.getJson(
        path.toString(),
        timeout: Duration(seconds: rateSearch == null ? 6 : 24),
      );
      final stays = (res['stays'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(BudgetStay.fromJson)
          .toList();
      if (stays.isNotEmpty) return stays;
    } catch (_) {
      // Fall through to direct OpenStreetMap Nominatim lookup.
    }

    return _fetchLiveOsmNominatimStays(
      countryCode: countryCode,
      city: city,
      lat: anchorLat ?? lat,
      lng: anchorLng ?? lng,
      anchorLat: anchorLat,
      anchorLng: anchorLng,
      homeCurrency: homeCurrency,
    );
  }

  Future<List<BudgetStay>> _fetchLiveOsmNominatimStays({
    required String countryCode,
    required String city,
    required double lat,
    required double lng,
    double? anchorLat,
    double? anchorLng,
    required String homeCurrency,
  }) async {
    final refLat = anchorLat ?? lat;
    final refLng = anchorLng ?? lng;
    const delta = 0.045;
    final left = (lng - delta).toStringAsFixed(5);
    final right = (lng + delta).toStringAsFixed(5);
    final top = (lat + delta).toStringAsFixed(5);
    final bottom = (lat - delta).toStringAsFixed(5);
    final localCurrency = _currencyForCountry(countryCode);

    const queries = [
      ('hostel', 'hostel'),
      ('guest house', 'homestay'),
      ('hotel', 'hotel'),
    ];

    final seenIds = <String>{};
    final stays = <BudgetStay>[];

    final results = await Future.wait(
      queries.map((pair) async {
        final (q, stayType) = pair;
        try {
          final uri = Uri.parse(
            'https://nominatim.openstreetmap.org/search?q=${Uri.encodeQueryComponent(q)}&viewbox=$left,$top,$right,$bottom&bounded=1&format=jsonv2&addressdetails=1&limit=6',
          );
          final raw = await _apiClient.getExternalJson(
            uri,
            timeout: const Duration(seconds: 4),
          );
          if (raw is! List<dynamic>) {
            return const <({String stayType, Map<String, dynamic> item})>[];
          }
          return raw
              .whereType<Map<String, dynamic>>()
              .map((item) => (stayType: stayType, item: item))
              .toList();
        } catch (_) {
          return const <({String stayType, Map<String, dynamic> item})>[];
        }
      }),
    );

    for (final entry in results.expand((list) => list)) {
      final stayType = entry.stayType;
      final item = entry.item;
      final placeLat = double.tryParse('${item['lat'] ?? ''}');
      final placeLng = double.tryParse('${item['lon'] ?? ''}');
      final name = (item['name'] as String?)?.trim();
      if (placeLat == null ||
          placeLng == null ||
          name == null ||
          name.isEmpty) {
        continue;
      }

      final osmId = '${item['osm_id'] ?? item['place_id'] ?? name}';
      final stayId = 'osm-$osmId';
      if (!seenIds.add(stayId)) continue;

      final addr = item['address'] as Map<String, dynamic>? ?? {};
      final placeCity = (addr['city'] as String?) ??
          (addr['town'] as String?) ??
          (addr['state_district'] as String?) ??
          city;
      final neighborhood = (addr['suburb'] as String?) ??
          (addr['village'] as String?) ??
          (addr['neighbourhood'] as String?) ??
          (addr['road'] as String?) ??
          placeCity;
      final cc = (addr['country_code'] as String?)?.toUpperCase() ??
          countryCode.toUpperCase();

      final dist = LocationService.haversineMeters(
        refLat,
        refLng,
        placeLat,
        placeLng,
      ).round();

      if (dist > 5000) continue;

      final displayAddress =
          (item['display_name'] as String?) ?? '$neighborhood, $placeCity';
      stays.add(
        BudgetStay(
          id: stayId,
          countryCode: cc,
          city: placeCity,
          name: name,
          stayType: stayType,
          neighborhood: neighborhood,
          rating: null,
          nightlyPriceLocal: null,
          currencyLocal: localCurrency,
          nightlyPriceHome: null,
          homeCurrency: homeCurrency.toUpperCase(),
          lat: placeLat,
          lng: placeLng,
          distanceFromAnchorMeters: dist,
          amenities: const ['OpenStreetMap Live POI'],
          summary: displayAddress,
          imageUrl: '',
          bookingUrl:
              'https://www.openstreetmap.org/?mlat=$placeLat&mlon=$placeLng#map=17/$placeLat/$placeLng',
          source: 'osm_nominatim',
        ),
      );
    }

    stays.sort(
      (a, b) => (a.distanceFromAnchorMeters ?? 0)
          .compareTo(b.distanceFromAnchorMeters ?? 0),
    );
    return stays;
  }

  Future<List<DestinationSuggestion>> suggestDestinations(String query) async {
    if (isAuthenticated) {
      try {
        final data = await _discovery('places', {'q': query});
        final places = _items(data, 'places').map<DestinationSuggestion>((item) => (
          id: item['id'] as String,
          name: item['name'] as String,
          displayName: item['displayName'] as String,
          kind: item['kind'] as String,
          resolved: null,
        )).toList();
        if (places.isNotEmpty) return places;
      } catch (_) {
        // The device can still search if its backend is offline.
      }
    }
    return (await searchDestinations(query)).map<DestinationSuggestion>((place) => (
      id: null, name: place.name, displayName: place.displayName,
      kind: place.kind, resolved: place,
    )).toList();
  }

  Future<LivePlaceSuggestion> resolveDestination(DestinationSuggestion suggestion) async {
    if (suggestion.resolved case final resolved?) return resolved;
    final json = await _discovery('places/${Uri.encodeComponent(suggestion.id!)}', {});
    return LivePlaceSuggestion(
      name: suggestion.name, displayName: suggestion.displayName, kind: suggestion.kind,
      countryCode: json['countryCode'] as String, city: json['city'] as String,
      lat: (json['lat'] as num).toDouble(), lng: (json['lng'] as num).toDouble(),
    );
  }

  Future<List<NearbyActivity>> fetchActivities({
    required double lat, required double lng, required String language,
    required String currency, String? from, String? to,
  }) async {
    final data = await _discovery('activities', {
      'lat': '$lat', 'lng': '$lng', 'language': language, 'currency': currency,
      if (from != null && to != null) ...{'from': from, 'to': to},
    });
    return _items(data, 'activities').map(NearbyActivity.fromJson).toList();
  }

  Future<List<DiscoveryAirport>> fetchAirports(String query, {double? lat, double? lng}) async {
    final data = await _discovery('airports', {
      'q': query, if (lat != null && lng != null) ...{'lat': '$lat', 'lng': '$lng'},
    });
    return _items(data, 'airports').map(DiscoveryAirport.fromJson).toList();
  }

  Future<List<FlightOption>> fetchFlights({
    required String origin, required String destination, required String date,
    required int adults, required String currency,
  }) async {
    final data = await _apiClient.postJson('/api/v1/discovery/flights', {
      'origin': origin, 'destination': destination, 'date': date,
      'adults': adults, 'currency': currency,
    });
    return _items(data, 'flights').map(FlightOption.fromJson).toList();
  }

  Future<Map<String, dynamic>> _discovery(String path, Map<String, String> params) =>
      _apiClient.getJson(Uri(path: '/api/v1/discovery/$path', queryParameters: params).toString());

  Iterable<Map<String, dynamic>> _items(Map<String, dynamic> data, String key) =>
      (data[key] as List<dynamic>).whereType<Map<String, dynamic>>();

  Future<List<LivePlaceSuggestion>> searchDestinations(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];
    final uri = Uri.parse(
      'https://nominatim.openstreetmap.org/search?q=${Uri.encodeQueryComponent(trimmed)}&format=jsonv2&addressdetails=1&limit=8',
    );
    final raw = await _apiClient.getExternalJson(uri);
    if (raw is! List<dynamic>) return const [];

    return raw
        .whereType<Map<String, dynamic>>()
        .map((item) {
          final lat = double.tryParse('${item['lat'] ?? ''}');
          final lng = double.tryParse('${item['lon'] ?? ''}');
          if (lat == null || lng == null) return null;
          final addr = item['address'] as Map<String, dynamic>? ?? {};
          final cc = (addr['country_code'] as String?)?.toUpperCase() ?? '';
          final city = (addr['city'] as String?) ??
              (addr['town'] as String?) ??
              (addr['village'] as String?) ??
              (addr['state_district'] as String?) ??
              (addr['state'] as String?) ??
              ((item['name'] as String?) ?? trimmed);
          final name = ((item['name'] as String?) ?? '').trim().isNotEmpty
              ? (item['name'] as String).trim()
              : city;
          final displayName = (item['display_name'] as String?) ?? '$name, $city';
          final kind = (item['type'] as String?) ?? (item['category'] as String?) ?? 'place';
          return LivePlaceSuggestion(
            name: name,
            displayName: displayName,
            countryCode: cc,
            city: city,
            lat: lat,
            lng: lng,
            kind: kind,
          );
        })
        .whereType<LivePlaceSuggestion>()
        .toList();
  }

  Future<List<LivePlaceSuggestion>> findNearbyTransitStations(
    double lat,
    double lng,
  ) async {
    const delta = 0.035;
    final left = (lng - delta).toStringAsFixed(5);
    final right = (lng + delta).toStringAsFixed(5);
    final top = (lat + delta).toStringAsFixed(5);
    final bottom = (lat - delta).toStringAsFixed(5);
    try {
      final uri = Uri.parse(
        'https://nominatim.openstreetmap.org/search?q=station&viewbox=$left,$top,$right,$bottom&bounded=1&format=jsonv2&addressdetails=1&limit=6',
      );
      final raw = await _apiClient.getExternalJson(uri);
      if (raw is! List<dynamic>) return const [];
      return raw
          .whereType<Map<String, dynamic>>()
          .map((item) {
            final pLat = double.tryParse('${item['lat'] ?? ''}');
            final pLng = double.tryParse('${item['lon'] ?? ''}');
            final name = ((item['name'] as String?) ?? '').trim();
            if (pLat == null || pLng == null || name.isEmpty) return null;
            final addr = item['address'] as Map<String, dynamic>? ?? {};
            final cc = (addr['country_code'] as String?)?.toUpperCase() ?? '';
            final city = (addr['city'] as String?) ??
                (addr['town'] as String?) ??
                (addr['state'] as String?) ??
                name;
            return LivePlaceSuggestion(
              name: name,
              displayName: (item['display_name'] as String?) ?? name,
              countryCode: cc,
              city: city,
              lat: pLat,
              lng: pLng,
              kind: (item['type'] as String?) ?? 'station',
            );
          })
          .whereType<LivePlaceSuggestion>()
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<LiveCurrencyRate> fetchLiveRate({
    required String baseCurrency,
    required String targetCurrency,
  }) async {
    final base = baseCurrency.trim().toUpperCase();
    final target = targetCurrency.trim().toUpperCase();
    if (base == target) {
      return LiveCurrencyRate(
        base: base,
        target: target,
        rate: 1.0,
        provider: 'identity',
        fetchedAt: DateTime.now().toIso8601String(),
      );
    }

    try {
      final res = await _apiClient.getJson(
        '/api/v1/currency/live?base=$base&target=$target',
      );
      final rate = LiveCurrencyRate.fromJson(res);
      await _cacheDb.saveRate(rate);
      return rate;
    } catch (_) {
      // Secondary live fallback directly from Frankfurter ECB feed
      try {
        final uri = Uri.parse(
          'https://api.frankfurter.dev/v1/latest?from=$base&to=$target',
        );
        final json = await _apiClient.getExternalJson(uri);
        if (json is Map<String, dynamic>) {
          final ratesMap = json['rates'] as Map<String, dynamic>?;
          final val = (ratesMap?[target] as num?)?.toDouble();
          if (val != null && val > 0) {
            final rate = LiveCurrencyRate(
              base: base,
              target: target,
              rate: val,
              provider: 'frankfurter_live',
              fetchedAt: DateTime.now().toIso8601String(),
            );
            await _cacheDb.saveRate(rate);
            return rate;
          }
        }
      } catch (_) {
        // Fall through to SQLite cached live rate.
      }

      final cached = await _cacheDb.getRate(base, target);
      if (cached != null) return cached;

      return LiveCurrencyRate(
        base: base,
        target: target,
        rate: 0,
        provider: 'unavailable',
        fetchedAt: DateTime.now().toIso8601String(),
        isCached: false,
        isStaleFallback: true,
      );
    }
  }

  Future<TransitGuide> decodeTransit({
    required double originLat,
    required double originLng,
    required String originName,
    required double destLat,
    required double destLng,
    required String destName,
    required String homeCurrency,
    String preference = 'fewest_transfers',
  }) async {
    final res = await _apiClient.postJson('/api/v1/transit/decode', {
      'originLat': originLat,
      'originLng': originLng,
      'originName': originName,
      'destLat': destLat,
      'destLng': destLng,
      'destName': destName,
      'homeCurrency': homeCurrency,
      'preference': preference,
    });
    return TransitGuide.fromJson(res['guide'] as Map<String, dynamic>);
  }

  Future<TravelExpense> logExpense({
    required String tripId,
    required String category,
    required String title,
    required double amountLocal,
    required String currencyLocal,
    required double exchangeRateToHome,
  }) async {
    var amountHome =
        double.parse((amountLocal * exchangeRateToHome).toStringAsFixed(2));
    var pendingSync = true;
    var id = DateTime.now().microsecondsSinceEpoch.toString();

    if (isAuthenticated) {
      try {
        final res = await _apiClient.postJson('/api/v1/finance/expenses', {
          'tripId': tripId,
          'category': category,
          'title': title,
          'amountLocal': amountLocal,
          'currencyLocal': currencyLocal,
        });
        final exp = res['expense'] as Map<String, dynamic>;
        id = exp['id'] as String? ?? id;
        amountHome = (exp['amountHome'] as num?)?.toDouble() ?? amountHome;
        pendingSync = false;
      } catch (_) {
        pendingSync = true;
      }
    }

    final expense = TravelExpense(
      id: id,
      category: category,
      title: title,
      amountLocal: amountLocal,
      currencyLocal: currencyLocal,
      exchangeRateToHome: exchangeRateToHome,
      amountHome: amountHome,
      spentAt: DateTime.now(),
      pendingSync: pendingSync,
    );
    await _cacheDb.saveExpense(tripId, expense);
    return expense;
  }

  Future<BudgetSummary?> fetchServerBudgetSummary(String tripId) async {
    if (!isAuthenticated) return null;
    try {
      final res = await _apiClient.getJson('/api/v1/finance/summary/$tripId');
      final map = res['summary'] as Map<String, dynamic>?;
      return map != null ? BudgetSummary.fromJson(map) : null;
    } catch (_) {
      return null;
    }
  }

  Future<List<TravelExpense>> getLocalExpenses(String tripId) =>
      _cacheDb.getExpenses(tripId);

  Future<Set<String>> getSavedStayIds() => _cacheDb.getSavedStayIds();

  Future<void> toggleSavedStay(String stayId) =>
      _cacheDb.toggleSavedStay(stayId);

  Future<CompanionMessage> askCompanion({
    required String message,
    required double lat,
    required double lng,
    String? tripId,
  }) async {
    final res = await _apiClient.postJson('/api/v1/companion/chat', {
      'message': message,
      'lat': lat,
      'lng': lng,
      if (tripId != null && tripId.isNotEmpty) 'tripId': tripId,
    });
    final mode = res['mode'] as String? ?? 'gemini';
    return CompanionMessage.fromJson(
      res['message'] as Map<String, dynamic>,
      mode: mode,
    );
  }

  static String currencyForCountry(String countryCode) =>
      _currencyForCountry(countryCode);

  static String _currencyForCountry(String countryCode) {
    switch (countryCode.toUpperCase()) {
      case 'ID':
        return 'IDR';
      case 'JP':
        return 'JPY';
      case 'SG':
        return 'SGD';
      case 'TH':
        return 'THB';
      case 'MY':
        return 'MYR';
      case 'KR':
        return 'KRW';
      case 'VN':
        return 'VND';
      case 'GB':
        return 'GBP';
      case 'AU':
        return 'AUD';
      case 'DE':
      case 'FR':
      case 'IT':
      case 'ES':
      case 'NL':
        return 'EUR';
      default:
        return 'USD';
    }
  }
}
