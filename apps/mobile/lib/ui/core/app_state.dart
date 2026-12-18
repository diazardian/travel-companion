import 'dart:math';
import 'package:flutter/material.dart';
import '../../data/repositories/travel_repository.dart';
import '../../data/services/api_client.dart';
import '../../data/services/google_auth_service.dart';
import '../../data/services/location_service.dart';
import '../../domain/models/companion_models.dart';
import '../../domain/models/finance_models.dart';
import '../../domain/models/discovery_models.dart';
import '../../domain/models/local_rule.dart';
import '../../domain/models/transit_models.dart';
import '../../domain/models/traveler_profile.dart';
import '../../domain/models/trip_models.dart';

class NitikaraAppState extends ChangeNotifier {
  NitikaraAppState({
    required this._repository,
    LocationService? locationService,
    GoogleAuthService? googleAuthService,
  })  : _locationService = locationService ?? LocationService(),
        _googleAuthService = googleAuthService ?? GoogleAuthService();

  final TravelRepository _repository;
  final LocationService _locationService;
  final GoogleAuthService _googleAuthService;

  bool isInitialized = false;
  bool isIntroSeen = false;
  bool isCalibrated = false;
  bool isBusy = false;
  bool showExploreMap = false;
  bool launchSplashDone = false;
  bool isUsingDeviceGps = false;
  GpsReadStatus gpsStatus = GpsReadStatus.unavailable;

  String? authError;
  String? transitError;
  String? companionError;
  String stayQuery = '';
  String stayTypeFilter = 'all';
  double? minPriceLocal;
  double? maxPriceLocal;

  TravelerProfile profile = TravelerProfile.guestDefault();
  double currentLat = -6.2088;
  double currentLng = 106.8456;

  TravelTrip activeTrip = TravelTrip(
    id: 'trip-active-local',
    title: 'Perjalanan Aktif',
    destinationCountryCode: 'ID',
    destinationCity: 'Jakarta',
    localCurrency: 'IDR',
    startDate: DateTime.now(),
    endDate: DateTime.now().add(const Duration(days: 5)),
    totalBudgetHome: 12000000,
  );

  StayAnchor? primaryStay;

  GeoRulesCheckResult rulesCheck = const GeoRulesCheckResult(
    detectedCountryCode: 'ID',
    detectedCity: 'Jakarta',
    detectedCurrency: 'IDR',
    isOutsideHome: false,
    rules: [],
    fromOfflineCache: false,
  );

  List<BudgetStay> stays = [];
  List<LivePlaceSuggestion> nearbyStations = [];
  Set<String> savedStayIds = {};
  List<String> downloadedPacks = [];

  LiveCurrencyRate liveRate = const LiveCurrencyRate(
    base: 'IDR',
    target: 'IDR',
    rate: 1,
    provider: 'loading',
    fetchedAt: '',
  );

  List<TravelExpense> expenses = [];
  BudgetSummary? _serverBudgetSummary;
  TransitGuide? transitGuide;
  List<CompanionMessage> chatMessages = [];

  bool get isAuthenticated => _repository.isAuthenticated;

  List<BudgetStay> get filteredStays {
    final normalizedQuery = stayQuery.trim().toLowerCase();
    return stays.where((stay) {
      if (stayTypeFilter != 'all' &&
          stay.stayType.toLowerCase() != stayTypeFilter) {
        return false;
      }
      if (normalizedQuery.isNotEmpty) {
        final haystack =
            '${stay.name} ${stay.city} ${stay.neighborhood} ${stay.summary}'
                .toLowerCase();
        if (!haystack.contains(normalizedQuery)) {
          return false;
        }
      }
      if (minPriceLocal != null || maxPriceLocal != null) {
        final price = stay.nightlyPriceLocal;
        if (price == null) return false;
        if (minPriceLocal != null && price < minPriceLocal!) return false;
        if (maxPriceLocal != null && price > maxPriceLocal!) return false;
      }
      return true;
    }).toList();
  }

  void setStaySearchFilters({
    String? query,
    String? stayType,
    double? minPrice,
    double? maxPrice,
    bool resetPrices = false,
  }) {
    if (query != null) stayQuery = query;
    if (stayType != null) stayTypeFilter = stayType;
    if (resetPrices) {
      minPriceLocal = null;
      maxPriceLocal = null;
    } else {
      if (minPrice != null) minPriceLocal = minPrice;
      if (maxPrice != null) maxPriceLocal = maxPrice;
    }
    notifyListeners();
  }

  void toggleExploreMap([bool? value]) {
    final next = value ?? !showExploreMap;
    if (showExploreMap == next) return;
    showExploreMap = next;
    notifyListeners();
  }

  void markLaunchSplashDone() {
    if (launchSplashDone) return;
    launchSplashDone = true;
    notifyListeners();
  }

  bool isStayAnchor(BudgetStay stay) {
    final anchor = primaryStay;
    if (anchor == null) return false;
    if (anchor.id == stay.id) return true;
    return anchor.name == stay.name &&
        (anchor.lat - stay.lat).abs() < 0.0005 &&
        (anchor.lng - stay.lng).abs() < 0.0005;
  }

  Future<void> initialize() async {
    await initializeLocal();
    await refreshLiveStartupData();
  }

  /// Fast local session & SQLite hydration (< 20ms) so the UI renders immediately.
  Future<void> initializeLocal() async {
    if (isInitialized) return;
    isBusy = true;

    final session = await _repository.loadSession(fetchRemoteProfile: false);
    isIntroSeen = session.introSeen;
    isCalibrated = session.calibrated;
    profile = session.profile;
    currentLat = profile.homeLat;
    currentLng = profile.homeLng;
    savedStayIds = await _repository.getSavedStayIds();
    downloadedPacks = await _repository.getDownloadedCountryPacks();
    expenses = await _repository.getLocalExpenses(
      session.activeTripId ?? activeTrip.id,
    );
    isInitialized = true;
    notifyListeners();
  }

  /// Async live GPS, profile sync, rules, OpenStreetMap stays, and FX hydration.
  Future<void> refreshLiveStartupData() async {
    isBusy = true;
    notifyListeners();
    try {
      final profileFuture = _repository.fetchRemoteProfileOrKeep(profile);
      final gpsFuture = _locationService.readDeviceGps();

      final loadedProfile = await profileFuture;
      profile = loadedProfile;

      final gps = await gpsFuture;
      gpsStatus = gps.status;
      if (gps.hasCoordinates) {
        currentLat = gps.lat!;
        currentLng = gps.lng!;
        isUsingDeviceGps = true;
      } else {
        currentLat = profile.homeLat;
        currentLng = profile.homeLng;
        isUsingDeviceGps = false;
      }

      if (isAuthenticated) {
        await _syncTripAndFinance();
      }
      await refreshDestinationContext();
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> completeIntro() async {
    isIntroSeen = true;
    await _repository.markIntroSeen();
    notifyListeners();
  }

  Future<bool> signInWithGoogle() async {
    authError = null;
    isBusy = true;
    notifyListeners();
    try {
      profile = await _repository.loginWithGoogle(
        googleAuth: _googleAuthService,
        currentPrefs: profile,
      );
      isIntroSeen = true;
      await _syncTripAndFinance();
      await refreshDestinationContext();
      return true;
    } catch (err) {
      authError = _friendlyError(err);
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    authError = null;
    isBusy = true;
    notifyListeners();
    try {
      profile = await _repository.loginWithEmail(email: email, password: password);
      isIntroSeen = true;
      await _syncTripAndFinance();
      await refreshDestinationContext();
      return true;
    } catch (err) {
      authError = _friendlyError(err);
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> registerWithEmail({
    required String fullName,
    required String email,
    required String password,
  }) async {
    authError = null;
    isBusy = true;
    notifyListeners();
    try {
      profile = await _repository.registerWithEmail(
        fullName: fullName,
        email: email,
        password: password,
        currentPrefs: profile,
      );
      isIntroSeen = true;
      await _syncTripAndFinance();
      await refreshDestinationContext();
      return true;
    } catch (err) {
      authError = _friendlyError(err);
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await _repository.logout(_googleAuthService);
    profile = TravelerProfile.guestDefault().copyWith(
      homeCountryCode: profile.homeCountryCode,
      homeCity: profile.homeCity,
      homeLat: profile.homeLat,
      homeLng: profile.homeLng,
      homeCurrency: profile.homeCurrency,
      preferredLang: profile.preferredLang,
    );
    _nearbyActivities = null;
    _nearbyActivitiesQuery = null;
    hotelRateSearch = null;
    primaryStay = null;
    transitGuide = null;
    chatMessages = [];
    _serverBudgetSummary = null;
    showExploreMap = false;
    stayQuery = '';
    stayTypeFilter = 'all';
    minPriceLocal = null;
    maxPriceLocal = null;
    notifyListeners();
  }

  Future<void> _syncTripAndFinance() async {
    try {
      final detectedCountry = rulesCheck.detectedCountryCode;
      final detectedCity = rulesCheck.detectedCity;
      final fallbackForSync = TravelTrip(
        id: activeTrip.id,
        title: 'Perjalanan $detectedCity',
        destinationCountryCode: detectedCountry,
        destinationCity: detectedCity,
        localCurrency: rulesCheck.detectedCurrency,
        startDate: activeTrip.startDate,
        endDate: activeTrip.endDate,
        totalBudgetHome: activeTrip.totalBudgetHome,
      );

      final synced = await _repository.syncActiveTripAndFinance(
        fallbackTrip: fallbackForSync,
        fallbackStay: primaryStay,
        localExpenses: expenses,
      );
      if (synced != null) {
        activeTrip = synced.trip;
        final syncedAnchor = synced.primaryStay;
        if (syncedAnchor != null &&
            syncedAnchor.name == 'Kamo River Pocket Homestay' &&
            LocationService.haversineMeters(
                  currentLat,
                  currentLng,
                  syncedAnchor.lat,
                  syncedAnchor.lng,
                ) >
                500000) {
          primaryStay = null;
        } else {
          primaryStay = syncedAnchor;
        }
        expenses = synced.expenses;
        _serverBudgetSummary = synced.summary;
        if (synced.chatHistory.isNotEmpty) {
          chatMessages = synced.chatHistory;
        }
      }
    } catch (_) {
      // Keep local state resilient when network temporarily drops.
    }
  }

  Future<void> completeCalibration({
    required String homeCountryCode,
    required String homeCity,
    double? homeLat,
    double? homeLng,
    required String homeCurrency,
    required String preferredLang,
  }) async {
    final gps = await _locationService.readDeviceGps();
    gpsStatus = gps.status;

    profile = profile.copyWith(
      homeCountryCode: homeCountryCode,
      homeCity: homeCity,
      homeLat: homeLat ?? profile.homeLat,
      homeLng: homeLng ?? profile.homeLng,
      homeCurrency: homeCurrency,
      preferredLang: preferredLang,
    );
    isIntroSeen = true;
    isCalibrated = true;
    await _repository.saveOnboardingPreferences(profile);

    if (gps.hasCoordinates) {
      currentLat = gps.lat!;
      currentLng = gps.lng!;
      isUsingDeviceGps = true;
    } else {
      currentLat = profile.homeLat;
      currentLng = profile.homeLng;
      isUsingDeviceGps = false;
    }

    await refreshDestinationContext();
    notifyListeners();
  }

  Future<void> updateLanguage(String lang) async {
    profile = profile.copyWith(preferredLang: lang);
    await _repository.saveOnboardingPreferences(profile);
    notifyListeners();
  }

  Future<void> switchLocation(
    double lat,
    double lng, {
    bool fromDeviceGps = false,
  }) async {
    currentLat = lat;
    currentLng = lng;
    isUsingDeviceGps = fromDeviceGps;
    transitGuide = null;
    transitError = null;
    isBusy = true;
    notifyListeners();
    try {
      await refreshDestinationContext();
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> selectDestination(LivePlaceSuggestion place) async {
    await switchLocation(place.lat, place.lng, fromDeviceGps: false);
  }

  Future<bool> syncDeviceGps() async {
    final gps = await _locationService.readDeviceGps();
    gpsStatus = gps.status;
    if (!gps.hasCoordinates) {
      notifyListeners();
      return false;
    }
    await switchLocation(gps.lat!, gps.lng!, fromDeviceGps: true);
    return true;
  }

  Future<List<LivePlaceSuggestion>> searchPlaces(String query) =>
      _repository.searchDestinations(query);

  Future<List<DestinationSuggestion>> suggestDestinations(String query) =>
      _repository.suggestDestinations(query);

  Future<void> selectSuggestedDestination(DestinationSuggestion suggestion) async {
    await selectDestination(await _repository.resolveDestination(suggestion));
  }

  double get discoveryLat => primaryStay?.lat ?? currentLat;
  double get discoveryLng => primaryStay?.lng ?? currentLng;
  String get discoveryCity {
    final address = primaryStay?.address;
    if (address != null && address.contains(',')) return address.split(',').last.trim();
    return primaryStay == null ? rulesCheck.detectedCity : activeTrip.destinationCity;
  }

  HotelRateSearch? hotelRateSearch;
  int _destinationRefresh = 0;

  Future<void> searchHotelRates(HotelRateSearch search) async {
    hotelRateSearch = search;
    isBusy = true;
    notifyListeners();
    try {
      await refreshDestinationContext();
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<List<NearbyActivity>>? _nearbyActivities;
  Object? _nearbyActivitiesQuery;

  Future<List<NearbyActivity>> loadNearbyActivities({bool retry = false}) {
    if (!nuiteeExperiencesEnabled) return Future.value(const []);
    final today = DateUtils.dateOnly(DateTime.now());
    final from = activeTrip.startDate.isBefore(today) ? today : activeTrip.startDate;
    final useDates = !activeTrip.id.startsWith('trip-active-') && !activeTrip.endDate.isBefore(from);
    final query = (
      lat: discoveryLat, lng: discoveryLng,
      language: profile.preferredLang == 'id' ? 'id' : 'en',
      currency: profile.homeCurrency,
      from: useDates ? travelDate(from) : null,
      to: useDates ? travelDate(activeTrip.endDate) : null,
    );

    if (retry || query != _nearbyActivitiesQuery) {
      _nearbyActivitiesQuery = query;
      _nearbyActivities = _repository.fetchActivities(
        lat: query.lat, lng: query.lng, language: query.language,
        currency: query.currency, from: query.from, to: query.to,
      );
    }
    return _nearbyActivities!;
  }

  Future<List<DiscoveryAirport>> searchAirports(String query, {required bool nearAnchor}) =>
      _repository.fetchAirports(query,
        lat: nearAnchor ? discoveryLat : null, lng: nearAnchor ? discoveryLng : null);

  Future<List<FlightOption>> searchFlights(DiscoveryAirport origin, DiscoveryAirport destination,
      DateTime date, int adults) =>
      _repository.fetchFlights(origin: origin.code, destination: destination.code,
        date: travelDate(date), adults: adults, currency: profile.homeCurrency);

  Future<void> refreshDestinationContext() async {
    final request = ++_destinationRefresh;
    final result = await _repository.checkGeoRules(
      lat: currentLat,
      lng: currentLng,
      profile: profile,
    );
    if (request != _destinationRefresh) return;
    rulesCheck = result;

    final [staysResult, rateResult, stationsResult] = await Future.wait([
      _repository.fetchBudgetStays(
        countryCode: result.detectedCountryCode,
        city: discoveryCity,
        rateSearch: hotelRateSearch,
        guestNationality: profile.homeCountryCode,
        lat: currentLat,
        lng: currentLng,
        anchorLat: primaryStay?.lat,
        anchorLng: primaryStay?.lng,
        homeCurrency: profile.homeCurrency,
      ),
      _repository.fetchLiveRate(
        baseCurrency: result.detectedCurrency,
        targetCurrency: profile.homeCurrency,
      ),
      _repository.findNearbyTransitStations(currentLat, currentLng),
    ]);

    if (request != _destinationRefresh) return;
    stays = staysResult as List<BudgetStay>;
    liveRate = rateResult as LiveCurrencyRate;
    nearbyStations = stationsResult as List<LivePlaceSuggestion>;
    notifyListeners();
  }

  Future<void> fetchLiveRateForBase(String baseCurrency) async {
    isBusy = true;
    notifyListeners();
    try {
      liveRate = await _repository.fetchLiveRate(
        baseCurrency: baseCurrency,
        targetCurrency: profile.homeCurrency,
      );
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> setStayAnchor(BudgetStay stay) async {
    final serverAnchor = await _repository.setStayAnchorOnServer(
      tripId: activeTrip.id,
      stay: stay,
    );
    primaryStay = serverAnchor ??
        StayAnchor(
          id: stay.id,
          tripId: activeTrip.id,
          name: stay.name,
          address: '${stay.neighborhood}, ${stay.city}',
          stayType: stay.stayType,
          nightlyPriceLocal: stay.nightlyPriceLocal,
          currencyLocal: stay.currencyLocal,
          lat: stay.lat,
          lng: stay.lng,
        );
    currentLat = stay.lat;
    currentLng = stay.lng;
    isUsingDeviceGps = false;
    await refreshDestinationContext();
    notifyListeners();
  }

  Future<void> toggleFavoriteStay(String stayId) async {
    if (savedStayIds.contains(stayId)) {
      savedStayIds = {...savedStayIds}..remove(stayId);
    } else {
      savedStayIds = {...savedStayIds, stayId};
    }
    notifyListeners();
    await _repository.toggleSavedStay(stayId);
  }

  Future<void> decodeTransit({
    required double destLat,
    required double destLng,
    required String destName,
    String preference = 'fewest_transfers',
  }) async {
    transitError = null;
    isBusy = true;
    notifyListeners();
    try {
      transitGuide = await _repository.decodeTransit(
        originLat: primaryStay?.lat ?? currentLat,
        originLng: primaryStay?.lng ?? currentLng,
        originName: primaryStay?.name ?? rulesCheck.detectedCity,
        destLat: destLat,
        destLng: destLng,
        destName: destName,
        homeCurrency: profile.homeCurrency,
        preference: preference,
      );
    } catch (err) {
      transitError = _friendlyError(err);
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> logExpense({
    required String category,
    required String title,
    required double amountLocal,
  }) async {
    final effectiveRate = liveRate.rate > 0 ? liveRate.rate : 1.0;
    final created = await _repository.logExpense(
      tripId: activeTrip.id,
      category: category,
      title: title,
      amountLocal: amountLocal,
      currencyLocal: liveRate.base,
      exchangeRateToHome: effectiveRate,
    );
    expenses = [created, ...expenses];
    _serverBudgetSummary =
        await _repository.fetchServerBudgetSummary(activeTrip.id);
    notifyListeners();
  }

  Future<void> downloadOfflinePack(String countryCode) async {
    await _repository.downloadCountryPack(countryCode);
    downloadedPacks = await _repository.getDownloadedCountryPacks();
    notifyListeners();
  }

  Future<void> askCompanion(String prompt) async {
    final trimmed = prompt.trim();
    if (trimmed.isEmpty) return;

    companionError = null;
    final userMsg = CompanionMessage(
      id: 'u-${DateTime.now().microsecondsSinceEpoch}',
      role: 'user',
      content: trimmed,
      actionCards: const [],
      mode: 'gemini',
      createdAt: DateTime.now(),
    );
    chatMessages = [...chatMessages, userMsg];
    isBusy = true;
    notifyListeners();

    try {
      final reply = await _repository.askCompanion(
        message: trimmed,
        lat: currentLat,
        lng: currentLng,
        tripId: activeTrip.id.startsWith('trip-active-') ? null : activeTrip.id,
      );
      chatMessages = [...chatMessages, reply];
    } catch (err) {
      companionError = _friendlyError(err);
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  BudgetSummary computeBudgetSummary() {
    if (_serverBudgetSummary != null) {
      return _serverBudgetSummary!;
    }

    final totalDays =
        max(1, activeTrip.endDate.difference(activeTrip.startDate).inDays + 1);
    final elapsedDays = min(
      totalDays,
      max(1, DateTime.now().difference(activeTrip.startDate).inDays + 1),
    );
    final remainingDays = max(1, totalDays - elapsedDays + 1);

    var totalSpentHome = 0.0;
    var totalSpentLocal = 0.0;
    var foodHome = 0.0;
    var transitHome = 0.0;

    for (final e in expenses) {
      totalSpentHome += e.amountHome;
      totalSpentLocal += e.amountLocal;
      if (e.category == 'food') foodHome += e.amountHome;
      if (e.category == 'transit') transitHome += e.amountHome;
    }

    final remainingHome = max(0.0, activeTrip.totalBudgetHome - totalSpentHome);
    final rate = liveRate.rate > 0 ? liveRate.rate : 1.0;
    final remainingLocal = remainingHome / rate;
    final safeDailyHome = remainingHome / remainingDays;
    final safeDailyLocal = safeDailyHome / rate;

    final idealRatio = elapsedDays / totalDays;
    final actualRatio = activeTrip.totalBudgetHome > 0
        ? totalSpentHome / activeTrip.totalBudgetHome
        : 0.0;

    var paceStatus = 'on_track';
    if (actualRatio > idealRatio + 0.12 ||
        totalSpentHome > activeTrip.totalBudgetHome) {
      paceStatus = 'over_pace';
    } else if (actualRatio < idealRatio - 0.1) {
      paceStatus = 'under_pace';
    }

    final suggestions = <FinancialSuggestion>[
      FinancialSuggestion(
        code: paceStatus == 'over_pace' ? 'PACE_HIGH' : 'PACE_HEALTHY',
        severity: paceStatus == 'over_pace' ? 'warning' : 'info',
        title: paceStatus == 'over_pace'
            ? 'Belanja harian melampaui target'
            : 'Ritme anggaran aman',
        detail:
            'Batas aman harian untuk $remainingDays hari tersisa: ${safeDailyLocal.round()} ${liveRate.base} (~${safeDailyHome.round()} ${profile.homeCurrency}).',
      ),
    ];

    if (totalSpentHome > 0 && transitHome / totalSpentHome > 0.22) {
      suggestions.add(
        FinancialSuggestion(
          code: 'TRANSIT_PASS',
          severity: 'saving',
          title: 'Pertimbangkan Day Pass Transportasi',
          detail:
              'Porsi biaya transit >22%. Bandingkan tarif single-trip dengan 1-Day Pass operator lokal.',
          estimatedSavingHome: (transitHome * 0.25).roundToDouble(),
        ),
      );
    }

    if (totalSpentHome > 0 && foodHome / totalSpentHome > 0.35) {
      final stayLabel = primaryStay?.name ?? rulesCheck.detectedCity;
      suggestions.add(
        FinancialSuggestion(
          code: 'LOCAL_FOOD_SWAP',
          severity: 'saving',
          title: 'Opsi makan hemat di $stayLabel',
          detail:
              'Belanja makan >35% total pengeluaran. Cari set menu makan siang lokal di sekitar penginapan.',
          estimatedSavingHome: (foodHome * 0.3).roundToDouble(),
        ),
      );
    }

    return BudgetSummary(
      homeCurrency: profile.homeCurrency,
      localCurrency: liveRate.base,
      exchangeRateLocalToHome: rate,
      totalBudgetHome: activeTrip.totalBudgetHome,
      totalSpentHome: totalSpentHome,
      totalSpentLocal: totalSpentLocal,
      remainingBudgetHome: remainingHome,
      remainingBudgetLocal: remainingLocal,
      totalDays: totalDays,
      elapsedDays: elapsedDays,
      remainingDays: remainingDays,
      safeDailyBudgetHome: safeDailyHome,
      safeDailyBudgetLocal: safeDailyLocal,
      paceStatus: paceStatus,
      suggestions: suggestions,
    );
  }

  String _friendlyError(Object err) {
    if (err is ApiException) return err.message;
    if (err is GoogleAuthException) return err.message;
    return err.toString();
  }
}


String travelDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
