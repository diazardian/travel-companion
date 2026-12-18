import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../domain/models/companion_models.dart';
import '../../domain/models/discovery_models.dart';
import '../../domain/models/finance_models.dart';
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
  final List<ItineraryItem> itinerary;
  final List<TripBooking> bookings;

  const ServerTripSyncResult({
    required this.trip,
    required this.primaryStay,
    required this.expenses,
    required this.summary,
    required this.chatHistory,
    this.itinerary = const [],
    this.bookings = const [],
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
  static const _kDarkModeKey = 'nitikara_dark_mode';
  static const _kAutoSpeakKey = 'nitikara_voice_autospeak';
  static const _kLocalItineraryKey = 'nitikara_local_itinerary';
  static const _kLocalBookingsKey = 'nitikara_local_bookings';
  static const _kTravelModeKey = 'nitikara_travel_mode';

  bool get isAuthenticated =>
      _apiClient.authToken != null && _apiClient.authToken!.isNotEmpty;

  Future<
      ({
        bool introSeen,
        bool calibrated,
        bool isDarkMode,
        bool autoSpeak,
        String travelMode,
        TravelerProfile profile,
        String? activeTripId,
        List<ItineraryItem> localItinerary,
        List<TripBooking> localBookings,
      })> loadSession({bool fetchRemoteProfile = true}) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_kTokenKey);
    if (token != null && token.isNotEmpty) {
      _apiClient.authToken = token;
    }

    final introSeen = prefs.getBool(_kIntroSeenKey) ?? false;
    final calibrated = prefs.getBool(_kCalibratedKey) ?? false;
    final isDarkMode = prefs.getBool(_kDarkModeKey) ?? false;
    final autoSpeak = prefs.getBool(_kAutoSpeakKey) ?? false;
    final travelMode = prefs.getString(_kTravelModeKey) ?? 'planning';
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

    List<ItineraryItem> localItinerary = [];
    final rawItin = prefs.getString(_kLocalItineraryKey);
    if (rawItin != null && rawItin.isNotEmpty) {
      try {
        localItinerary = (jsonDecode(rawItin) as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(ItineraryItem.fromJson)
            .toList();
      } catch (_) {}
    }

    List<TripBooking> localBookings = [];
    final rawBookings = prefs.getString(_kLocalBookingsKey);
    if (rawBookings != null && rawBookings.isNotEmpty) {
      try {
        localBookings = (jsonDecode(rawBookings) as List<dynamic>)
            .whereType<Map<String, dynamic>>()
            .map(TripBooking.fromJson)
            .toList();
      } catch (_) {}
    }

    return (
      introSeen: introSeen,
      calibrated: calibrated,
      isDarkMode: isDarkMode,
      autoSpeak: autoSpeak,
      travelMode: travelMode,
      profile: profile,
      activeTripId: activeTripId,
      localItinerary: localItinerary,
      localBookings: localBookings,
    );
  }

  Future<void> saveDarkMode(bool dark) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kDarkModeKey, dark);
  }

  Future<void> saveAutoSpeak(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kAutoSpeakKey, enabled);
  }

  Future<void> saveTravelMode(String mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kTravelModeKey, mode);
  }

  Future<void> saveLocalItinerary(List<ItineraryItem> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kLocalItineraryKey,
      jsonEncode(items.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> saveLocalBookings(List<TripBooking> bookings) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kLocalBookingsKey,
      jsonEncode(bookings.map((e) => e.toJson()).toList()),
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
          if (profile.fullName.trim().length >= 2)
            'fullName': profile.fullName.trim(),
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
    Map<String, dynamic>? stayMap =
        activeRes['primaryStay'] as Map<String, dynamic>?;

    if (tripMap == null) {
      final createdRes = await _apiClient.postJson('/api/v1/trips', {
        'title': fallbackTrip.title,
        'destinationCountryCode': fallbackTrip.destinationCountryCode,
        'destinationCity': fallbackTrip.destinationCity,
        'localCurrency': fallbackTrip.localCurrency,
        'startDate': fallbackTrip.startDate.toIso8601String(),
        'endDate': fallbackTrip.endDate.toIso8601String(),
        'totalBudgetHome': fallbackTrip.totalBudgetHome,
        'mode': fallbackTrip.mode,
        'travelersCount': fallbackTrip.travelersCount,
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
    final serverItinerary = (activeRes['itinerary'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(ItineraryItem.fromJson)
        .toList();
    final serverBookings = (activeRes['bookings'] as List<dynamic>? ?? [])
        .whereType<Map<String, dynamic>>()
        .map(TripBooking.fromJson)
        .toList();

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
      } catch (_) {}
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
    final summary =
        summaryMap != null ? BudgetSummary.fromJson(summaryMap) : null;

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
      itinerary: serverItinerary,
      bookings: serverBookings,
    );
  }

  Future<TravelTrip?> updateTripOnServer(TravelTrip trip) async {
    if (!isAuthenticated || trip.id.startsWith('trip-active-')) return null;
    try {
      final res = await _apiClient.patchJson('/api/v1/trips/${trip.id}', {
        'title': trip.title,
        'destinationCountryCode': trip.destinationCountryCode,
        'destinationCity': trip.destinationCity,
        'localCurrency': trip.localCurrency,
        'startDate': trip.startDate.toIso8601String(),
        'endDate': trip.endDate.toIso8601String(),
        'totalBudgetHome': trip.totalBudgetHome,
        'mode': trip.mode,
        'travelersCount': trip.travelersCount,
      });
      if (res['trip'] is Map<String, dynamic>) {
        return TravelTrip.fromJson(res['trip'] as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  Future<StayAnchor?> setStayAnchorOnServer({
    required String tripId,
    required BudgetStay stay,
  }) async {
    if (!isAuthenticated || tripId.startsWith('trip-active-')) return null;
    try {
      final res =
          await _apiClient.postJson('/api/v1/trips/$tripId/stay-anchor', {
        'name': stay.name,
        'address': '${stay.neighborhood}, ${stay.city}',
        'stayType': stay.stayType,
        if (stay.nightlyPriceLocal != null)
          'nightlyPriceLocal': stay.nightlyPriceLocal,
        'currencyLocal': stay.currencyLocal,
        'lat': stay.lat,
        'lng': stay.lng,
      });
      if (res['primaryStay'] is Map<String, dynamic>) {
        return StayAnchor.fromJson(res['primaryStay'] as Map<String, dynamic>);
      }
    } catch (_) {}
    return null;
  }

  // --- Itinerary & Bookings ---

  Future<List<ItineraryItem>> importItinerary({
    required String tripId,
    required String format,
    required String content,
    required String currencyLocal,
    bool replaceExisting = false,
  }) async {
    if (isAuthenticated && !tripId.startsWith('trip-active-')) {
      try {
        final res = await _apiClient.postJson(
          '/api/v1/trips/$tripId/itinerary/import',
          {
            'format': format,
            'content': content,
            'replaceExisting': replaceExisting,
          },
        );
        final items = (res['items'] as List<dynamic>? ?? [])
            .whereType<Map<String, dynamic>>()
            .map(ItineraryItem.fromJson)
            .toList();
        if (items.isNotEmpty) return items;
      } catch (_) {
        // Fall through to deterministic local parser
      }
    }
    return parseItineraryLocally(
      format: format,
      content: content,
      currencyLocal: currencyLocal,
    );
  }

  List<ItineraryItem> parseItineraryLocally({
    required String format,
    required String content,
    required String currencyLocal,
  }) {
    final trimmed = content.trim();
    if (trimmed.isEmpty) return const [];
    if (format == 'json' ||
        trimmed.startsWith('[') ||
        trimmed.startsWith('{')) {
      try {
        final decoded = jsonDecode(trimmed);
        final list = decoded is List
            ? decoded
            : (decoded is Map && decoded['items'] is List)
                ? decoded['items'] as List
                : <dynamic>[];
        final items = list.whereType<Map<String, dynamic>>().map((m) {
          return ItineraryItem.fromJson({
            'id': 'loc-${DateTime.now().microsecondsSinceEpoch}-${m['title']}',
            'currencyLocal': currencyLocal,
            ...m,
          });
        }).toList();
        if (items.isNotEmpty) return items;
      } catch (_) {}
    }

    final lines = trimmed
        .split(RegExp(r'\r?\n'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    if (format == 'csv' || (lines.length >= 2 && lines.first.contains(','))) {
      final start = lines.first.toLowerCase().contains('day') ? 1 : 0;
      final out = <ItineraryItem>[];
      for (var i = start; i < lines.length; i++) {
        final cols = lines[i]
            .split(',')
            .map((c) => c.trim().replaceAll(RegExp(r'^"|"$'), ''))
            .toList();
        if (cols.length < 2) continue;
        final day = int.tryParse(cols[0]) ?? 1;
        final time = RegExp(r'^\d{1,2}:\d{2}').hasMatch(cols[1])
            ? cols[1]
            : '09:00';
        final cat = cols.length > 2 ? cols[2].toLowerCase() : 'activity';
        final title = cols.length > 3 ? cols[3] : cols[1];
        final loc = cols.length > 4 && cols[4].isNotEmpty ? cols[4] : null;
        final cost = cols.length > 5 ? double.tryParse(cols[5]) : null;
        final notes = cols.length > 6 && cols[6].isNotEmpty ? cols[6] : null;
        out.add(
          ItineraryItem(
            id: 'csv-$i-${DateTime.now().microsecondsSinceEpoch}',
            dayNumber: day > 0 ? day : 1,
            startTime: time,
            title: title,
            category: const [
              'flight',
              'stay',
              'food',
              'activity',
              'transit',
              'free',
            ].contains(cat)
                ? cat
                : 'activity',
            locationName: loc,
            estimatedCostLocal: cost,
            currencyLocal: currencyLocal,
            notes: notes,
          ),
        );
      }
      if (out.isNotEmpty) return out;
    }

    var day = 1;
    final items = <ItineraryItem>[];
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i];
      final dayMatch =
          RegExp(r'^(?:day|hari)\s*(\d+)', caseSensitive: false).firstMatch(line);
      if (dayMatch != null) {
        day = int.tryParse(dayMatch.group(1) ?? '1') ?? 1;
        final rest = line
            .replaceFirst(
              RegExp(r'^(?:day|hari)\s*\d+\s*[:.-]?\s*', caseSensitive: false),
              '',
            )
            .trim();
        if (rest.isEmpty) continue;
        items.add(
          ItineraryItem(
            id: 'txt-$i-${DateTime.now().microsecondsSinceEpoch}',
            dayNumber: day,
            startTime: '09:00',
            title: rest,
            category: 'activity',
            currencyLocal: currencyLocal,
          ),
        );
        continue;
      }
      final clean = line.replaceFirst(RegExp(r'^[-*•\d.)]+\s*'), '').trim();
      if (clean.isEmpty) continue;
      final tMatch = RegExp(r'^(\d{1,2}[:.]\d{2})\s*[-–:]?\s*(.+)$').firstMatch(clean);
      items.add(
        ItineraryItem(
          id: 'txt-$i-${DateTime.now().microsecondsSinceEpoch}',
          dayNumber: day,
          startTime: tMatch != null ? tMatch.group(1)!.replaceAll('.', ':') : '10:00',
          title: tMatch != null ? tMatch.group(2)!.trim() : clean,
          category: 'activity',
          currencyLocal: currencyLocal,
        ),
      );
    }
    return items;
  }

  Future<ItineraryItem> addItineraryItem(String tripId, ItineraryItem item) async {
    if (isAuthenticated && !tripId.startsWith('trip-active-')) {
      try {
        final res = await _apiClient.postJson(
          '/api/v1/trips/$tripId/itinerary',
          item.toJson(),
        );
        if (res['item'] is Map<String, dynamic>) {
          return ItineraryItem.fromJson(res['item'] as Map<String, dynamic>);
        }
      } catch (_) {}
    }
    return item;
  }

  Future<void> toggleItineraryCompleted(
    String tripId,
    String itemId,
    bool completed,
  ) async {
    if (isAuthenticated && !tripId.startsWith('trip-active-')) {
      try {
        await _apiClient.patchJson(
          '/api/v1/trips/$tripId/itinerary/$itemId',
          {'isCompleted': completed},
        );
      } catch (_) {}
    }
  }

  Future<void> deleteItineraryItem(String tripId, String itemId) async {
    if (isAuthenticated && !tripId.startsWith('trip-active-')) {
      try {
        await _apiClient.deleteJson('/api/v1/trips/$tripId/itinerary/$itemId');
      } catch (_) {}
    }
  }

  Future<Map<String, dynamic>> parseBookingText({
    required String tripId,
    required String bookingType,
    required String rawText,
  }) async {
    if (isAuthenticated && !tripId.startsWith('trip-active-')) {
      try {
        final res = await _apiClient.postJson(
          '/api/v1/trips/$tripId/bookings/parse',
          {'bookingType': bookingType, 'rawText': rawText},
        );
        if (res['parsed'] is Map<String, dynamic>) {
          return res['parsed'] as Map<String, dynamic>;
        }
      } catch (_) {}
    }
    final pnr = RegExp(
      r'\b(?:PNR|REF|BOOKING|CODE|KODE)[:\s#-]*([A-Z0-9]{5,8})\b',
      caseSensitive: false,
    ).firstMatch(rawText)?.group(1);
    final route = RegExp(r'\b([A-Z]{3})\s*(?:->|→|to|-)\s*([A-Z]{3})\b')
        .firstMatch(rawText);
    final dates = RegExp(r'\b(20\d{2}-\d{2}-\d{2})\b')
        .allMatches(rawText)
        .map((m) => m.group(1)!)
        .toList();
    final firstLine = rawText
        .split(RegExp(r'\r?\n'))
        .map((e) => e.trim())
        .firstWhere((e) => e.length > 2, orElse: () => 'Booking');
    return {
      'title': bookingType == 'flight' && route != null
          ? 'Flight ${route.group(1)} -> ${route.group(2)}'
          : firstLine,
      if (pnr != null) 'confirmationCode': pnr.toUpperCase(),
      if (route != null) 'originCode': route.group(1),
      if (route != null) 'destinationCode': route.group(2),
      if (dates.isNotEmpty && bookingType == 'flight') 'departureTime': dates.first,
      if (dates.isNotEmpty && bookingType == 'hotel') 'checkInDate': dates.first,
      if (dates.length > 1 && bookingType == 'hotel') 'checkOutDate': dates[1],
      if (bookingType == 'hotel') 'address': firstLine,
    };
  }

  Future<({TripBooking booking, StayAnchor? primaryStay})> addBooking(
    String tripId,
    TripBooking booking,
  ) async {
    if (isAuthenticated && !tripId.startsWith('trip-active-')) {
      try {
        final res = await _apiClient.postJson(
          '/api/v1/trips/$tripId/bookings',
          booking.toJson(),
        );
        final saved = res['booking'] is Map<String, dynamic>
            ? TripBooking.fromJson(res['booking'] as Map<String, dynamic>)
            : booking;
        final anchor = res['primaryStay'] is Map<String, dynamic>
            ? StayAnchor.fromJson(res['primaryStay'] as Map<String, dynamic>)
            : null;
        return (booking: saved, primaryStay: anchor);
      } catch (_) {}
    }
    return (booking: booking, primaryStay: null);
  }

  Future<void> deleteBooking(String tripId, String bookingId) async {
    if (isAuthenticated && !tripId.startsWith('trip-active-')) {
      try {
        await _apiClient.deleteJson('/api/v1/trips/$tripId/bookings/$bookingId');
      } catch (_) {}
    }
  }

  // --- Geo Rules ---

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
      final countryCode =
          (reverse?.countryCode ?? profile.homeCountryCode).toUpperCase();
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

  // --- Stays & Attractions (with lazy load pagination) ---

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
          'anchorLat': '$anchorLat',
          'anchorLng': '$anchorLng',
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
    } catch (_) {}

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
            'https://nominatim.openstreetmap.org/search?q=${Uri.encodeQueryComponent(q)}&viewbox=$left,$top,$right,$bottom&bounded=1&format=jsonv2&addressdetails=1&limit=8',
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
        final places = _items(data, 'places')
            .map<DestinationSuggestion>(
              (item) => (
                id: item['id'] as String,
                name: item['name'] as String,
                displayName: item['displayName'] as String,
                kind: item['kind'] as String,
                resolved: null,
              ),
            )
            .toList();
        if (places.isNotEmpty) return places;
      } catch (_) {}
    }
    return (await searchDestinations(query))
        .map<DestinationSuggestion>(
          (place) => (
            id: null,
            name: place.name,
            displayName: place.displayName,
            kind: place.kind,
            resolved: place,
          ),
        )
        .toList();
  }

  Future<LivePlaceSuggestion> resolveDestination(
    DestinationSuggestion suggestion,
  ) async {
    if (suggestion.resolved case final resolved?) return resolved;
    final json =
        await _discovery('places/${Uri.encodeComponent(suggestion.id!)}', {});
    return LivePlaceSuggestion(
      name: suggestion.name,
      displayName: suggestion.displayName,
      kind: suggestion.kind,
      countryCode: json['countryCode'] as String,
      city: json['city'] as String,
      lat: (json['lat'] as num).toDouble(),
      lng: (json['lng'] as num).toDouble(),
    );
  }

  Future<({List<NearbyActivity> items, bool hasMore})> fetchActivities({
    required double lat,
    required double lng,
    required String language,
    required String currency,
    String? from,
    String? to,
    int offset = 0,
    int limit = 10,
  }) async {
    if (isAuthenticated) {
      try {
        final data = await _discovery('activities', {
          'lat': '$lat',
          'lng': '$lng',
          'language': language,
          'currency': currency,
          'offset': '$offset',
          'limit': '$limit',
          'allowOsmFallback': 'true',
          if (from != null && to != null) ...{'from': from, 'to': to},
        });
        final items =
            _items(data, 'activities').map(NearbyActivity.fromJson).toList();
        final hasMore = data['hasMore'] as bool? ?? false;
        if (items.isNotEmpty) return (items: items, hasMore: hasMore);
      } catch (_) {}
    }
    // Free direct Nominatim attraction fallback
    final osm = await _fetchLiveOsmAttractions(lat, lng, currency);
    final sliced = osm.skip(offset).take(limit).toList();
    return (items: sliced, hasMore: offset + limit < osm.length);
  }

  Future<List<NearbyActivity>> _fetchLiveOsmAttractions(
    double lat,
    double lng,
    String currency,
  ) async {
    const delta = 0.05;
    final left = (lng - delta).toStringAsFixed(5);
    final right = (lng + delta).toStringAsFixed(5);
    final top = (lat + delta).toStringAsFixed(5);
    final bottom = (lat - delta).toStringAsFixed(5);
    final out = <NearbyActivity>[];
    final seen = <String>{};
    for (final q in const ['attraction', 'museum', 'park']) {
      try {
        final uri = Uri.parse(
          'https://nominatim.openstreetmap.org/search?q=$q&viewbox=$left,$top,$right,$bottom&bounded=1&format=jsonv2&addressdetails=1&limit=6',
        );
        final raw = await _apiClient.getExternalJson(
          uri,
          timeout: const Duration(seconds: 4),
        );
        if (raw is! List<dynamic>) continue;
        for (final item in raw.whereType<Map<String, dynamic>>()) {
          final name = (item['name'] as String?)?.trim();
          final pLat = double.tryParse('${item['lat'] ?? ''}');
          final pLng = double.tryParse('${item['lon'] ?? ''}');
          if (name == null || name.isEmpty || pLat == null || pLng == null) {
            continue;
          }
          if (!seen.add(name.toLowerCase())) continue;
          final dist = LocationService.haversineMeters(lat, lng, pLat, pLng)
              .round();
          out.add(
            NearbyActivity(
              id: 'osm-a-${item['osm_id'] ?? name}',
              title: name,
              description: (item['display_name'] as String?) ?? '',
              placeDetails: (item['type'] as String?) ?? q,
              currency: currency,
              distanceMeters: dist,
              lat: pLat,
              lng: pLng,
              category: q,
              source: 'osm_nominatim',
            ),
          );
        }
      } catch (_) {}
    }
    out.sort((a, b) => (a.distanceMeters ?? 0).compareTo(b.distanceMeters ?? 0));
    return out;
  }

  Future<List<DiscoveryAirport>> fetchAirports(
    String query, {
    double? lat,
    double? lng,
  }) async {
    if (isAuthenticated && query.trim().length >= 2) {
      try {
        final data = await _discovery('airports', {
          'q': query,
          if (lat != null && lng != null) ...{'lat': '$lat', 'lng': '$lng'},
        });
        final list =
            _items(data, 'airports').map(DiscoveryAirport.fromJson).toList();
        if (list.isNotEmpty) return list;
      } catch (_) {}
    }
    final q = query.trim().toLowerCase();
    final filtered = DiscoveryAirport.popularCatalog
        .where(
          (a) =>
              q.isEmpty ||
              a.code.toLowerCase().contains(q) ||
              a.city.toLowerCase().contains(q) ||
              a.name.toLowerCase().contains(q),
        )
        .map(
          (a) => DiscoveryAirport(
            code: a.code,
            name: a.name,
            city: a.city,
            lat: a.lat,
            lng: a.lng,
            distanceMeters: lat != null && lng != null
                ? LocationService.haversineMeters(lat, lng, a.lat, a.lng)
                    .round()
                : null,
          ),
        )
        .toList();
    if (lat != null && lng != null) {
      filtered.sort(
        (a, b) => (a.distanceMeters ?? 0).compareTo(b.distanceMeters ?? 0),
      );
    }
    return filtered;
  }

  Future<List<FlightOption>> fetchFlights({
    required String origin,
    required String destination,
    required String date,
    required int adults,
    required String currency,
  }) async {
    final data = await _apiClient.postJson('/api/v1/discovery/flights', {
      'origin': origin,
      'destination': destination,
      'date': date,
      'adults': adults,
      'currency': currency,
    });
    return _items(data, 'flights').map(FlightOption.fromJson).toList();
  }

  Future<Map<String, dynamic>> _discovery(
    String path,
    Map<String, String> params,
  ) =>
      _apiClient.getJson(
        Uri(path: '/api/v1/discovery/$path', queryParameters: params)
            .toString(),
      );

  Iterable<Map<String, dynamic>> _items(Map<String, dynamic> data, String key) =>
      (data[key] as List<dynamic>? ?? const []).whereType<Map<String, dynamic>>();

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
          final displayName =
              (item['display_name'] as String?) ?? '$name, $city';
          final kind = (item['type'] as String?) ??
              (item['category'] as String?) ??
              'place';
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

  // --- Live Multi-Currency Exchange Rates (Free Internet APIs, Zero JPY Lock) ---

  Future<LiveCurrencyRate> fetchLiveRate({
    required String baseCurrency,
    required String targetCurrency,
    bool forceRefresh = false,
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

    // 1. Backend live FX (Open ER-API -> Frankfurter -> Fawaz CDN -> Redis/DB)
    try {
      final res = await _apiClient.getJson(
        '/api/v1/currency/live?base=$base&target=$target${forceRefresh ? '&forceRefresh=true' : ''}',
      );
      final rate = LiveCurrencyRate.fromJson(res);
      await _cacheDb.saveRate(rate);
      return rate;
    } catch (_) {}

    // 2. Direct Open ER-API free internet feed (160+ currencies, no key)
    try {
      final uri = Uri.parse('https://open.er-api.com/v6/latest/$base');
      final json = await _apiClient.getExternalJson(uri);
      if (json is Map<String, dynamic>) {
        final ratesMap = json['rates'] as Map<String, dynamic>?;
        final val = (ratesMap?[target] as num?)?.toDouble();
        if (val != null && val > 0) {
          final rate = LiveCurrencyRate(
            base: base,
            target: target,
            rate: val,
            provider: 'open_er_api',
            fetchedAt: DateTime.now().toIso8601String(),
          );
          await _cacheDb.saveRate(rate);
          return rate;
        }
      }
    } catch (_) {}

    // 3. Direct Frankfurter ECB live feed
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
            provider: 'frankfurter_ecb',
            fetchedAt: DateTime.now().toIso8601String(),
          );
          await _cacheDb.saveRate(rate);
          return rate;
        }
      }
    } catch (_) {}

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

  Future<MultiCurrencyRates?> fetchMultiRates({
    required String baseCurrency,
    bool forceRefresh = false,
  }) async {
    final base = baseCurrency.trim().toUpperCase();
    try {
      final res = await _apiClient.getJson(
        '/api/v1/currency/rates?base=$base${forceRefresh ? '&forceRefresh=true' : ''}',
      );
      return MultiCurrencyRates.fromJson(res);
    } catch (_) {}

    // Direct free Open ER-API fallback
    try {
      final uri = Uri.parse('https://open.er-api.com/v6/latest/$base');
      final json = await _apiClient.getExternalJson(uri);
      if (json is Map<String, dynamic> && json['rates'] is Map<String, dynamic>) {
        return MultiCurrencyRates.fromJson({
          'base': base,
          'rates': json['rates'],
          'provider': 'open_er_api',
          'fetchedAt': DateTime.now().toIso8601String(),
        });
      }
    } catch (_) {}

    return null;
  }

  // --- Transit Decoder (with OSRM routePoints & waypoints) ---

  Future<TransitGuide> decodeTransit({
    required double originLat,
    required double originLng,
    required String originName,
    required double destLat,
    required double destLng,
    required String destName,
    required String homeCurrency,
    String preference = 'fewest_transfers',
    String lang = 'id',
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
      'lang': lang,
    });
    return TransitGuide.fromJson(res['guide'] as Map<String, dynamic>);
  }

  // --- Finance & Koinu Readiness ---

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

    if (isAuthenticated && !tripId.startsWith('trip-active-')) {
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

  Future<void> deleteExpense(String expenseId) async {
    await _cacheDb.deleteExpense(expenseId);
    if (isAuthenticated) {
      try {
        await _apiClient.deleteJson('/api/v1/finance/expenses/$expenseId');
      } catch (_) {}
    }
  }

  Future<BudgetSummary?> fetchServerBudgetSummary(String tripId) async {
    if (!isAuthenticated || tripId.startsWith('trip-active-')) return null;
    try {
      final res = await _apiClient.getJson('/api/v1/finance/summary/$tripId');
      final map = res['summary'] as Map<String, dynamic>?;
      return map != null ? BudgetSummary.fromJson(map) : null;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> fetchKoinuExportPreview(String tripId) async {
    if (!isAuthenticated || tripId.startsWith('trip-active-')) return null;
    try {
      final res = await _apiClient.postJson(
        '/api/v1/finance/koinu/export-preview',
        {'tripId': tripId},
      );
      return res['koinuLedgerPayload'] as Map<String, dynamic>?;
    } catch (_) {
      return null;
    }
  }

  Future<List<TravelExpense>> getLocalExpenses(String tripId) =>
      _cacheDb.getExpenses(tripId);

  Future<Set<String>> getSavedStayIds() => _cacheDb.getSavedStayIds();

  Future<void> toggleSavedStay(String stayId) =>
      _cacheDb.toggleSavedStay(stayId);

  // --- AI Companion ---

  Future<CompanionMessage> askCompanion({
    required String message,
    required double lat,
    required double lng,
    String? tripId,
    String lang = 'id',
    String travelMode = 'planning',
  }) async {
    final res = await _apiClient.postJson('/api/v1/companion/chat', {
      'message': message,
      'lat': lat,
      'lng': lng,
      'lang': lang,
      'travelMode': travelMode,
      if (tripId != null && tripId.isNotEmpty) 'tripId': tripId,
    });
    final mode = res['mode'] as String? ?? 'gemini';
    return CompanionMessage.fromJson(
      res['message'] as Map<String, dynamic>,
      mode: mode,
    );
  }

  Future<void> clearCompanionHistory({String? tripId}) async {
    if (!isAuthenticated) return;
    try {
      final q = tripId != null && !tripId.startsWith('trip-active-')
          ? '?tripId=$tripId'
          : '';
      await _apiClient.deleteJson('/api/v1/companion/history$q');
    } catch (_) {}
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
      case 'PH':
        return 'PHP';
      case 'CN':
        return 'CNY';
      case 'HK':
        return 'HKD';
      case 'TW':
        return 'TWD';
      case 'GB':
        return 'GBP';
      case 'AU':
        return 'AUD';
      case 'CH':
        return 'CHF';
      case 'AE':
        return 'AED';
      case 'SA':
        return 'SAR';
      case 'TR':
        return 'TRY';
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
