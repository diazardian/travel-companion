import 'dart:math';
import 'package:flutter/material.dart';
import '../../data/repositories/travel_repository.dart';
import '../../data/services/api_client.dart';
import '../../data/services/google_auth_service.dart';
import '../../data/services/location_service.dart';
import '../../data/services/voice_service.dart';
import '../../domain/models/companion_models.dart';
import '../../domain/models/discovery_models.dart';
import '../../domain/models/finance_models.dart';
import '../../domain/models/local_rule.dart';
import '../../domain/models/transit_models.dart';
import '../../domain/models/traveler_profile.dart';
import '../../domain/models/trip_models.dart';

class NitikaraAppState extends ChangeNotifier {
  NitikaraAppState({
    required this._repository,
    LocationService? locationService,
    GoogleAuthService? googleAuthService,
    VoiceService? voiceService,
  })  : _locationService = locationService ?? LocationService(),
        _googleAuthService = googleAuthService ?? GoogleAuthService(),
        voiceService = voiceService ?? VoiceService();

  final TravelRepository _repository;
  final LocationService _locationService;
  final GoogleAuthService _googleAuthService;
  final VoiceService voiceService;

  static const int staysPageSize = 6;
  static const int activitiesPageSize = 6;

  bool isInitialized = false;
  bool isIntroSeen = false;
  bool isCalibrated = false;
  bool isBusy = false;
  bool isLoadingContext = false;
  bool isLoadingMoreStays = false;
  bool isLoadingActivities = false;
  bool isLoadingMoreActivities = false;
  bool isLoadingRates = false;
  bool isLoadingTransit = false;
  bool isLoadingCompanion = false;
  bool isSavingTrip = false;

  bool showExploreMap = false;
  bool launchSplashDone = false;
  bool isUsingDeviceGps = false;
  bool isDarkMode = false;
  GpsReadStatus gpsStatus = GpsReadStatus.unavailable;

  String? authError;
  String? transitError;
  String? companionError;
  String? activitiesError;
  String stayQuery = '';
  String stayTypeFilter = 'all';
  double? minPriceLocal;
  double? maxPriceLocal;

  // Smart cache keys so we ONLY load data when not already loaded!
  String? _loadedContextKey;
  String? _loadedMultiRatesKey;
  String? _loadedActivitiesKey;
  bool _hasCompletedStartupSync = false;

  // Lazy load pagination windows
  int _visibleStaysLimit = staysPageSize;
  int _activitiesOffset = 0;
  bool _hasMoreActivitiesFromServer = false;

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
    mode: 'planning',
    travelersCount: 1,
  );

  StayAnchor? primaryStay;
  List<ItineraryItem> itinerary = [];
  List<TripBooking> bookings = [];

  GeoRulesCheckResult rulesCheck = const GeoRulesCheckResult(
    detectedCountryCode: 'ID',
    detectedCity: 'Jakarta',
    detectedCurrency: 'IDR',
    isOutsideHome: false,
    rules: [],
    fromOfflineCache: false,
  );

  List<BudgetStay> stays = [];
  List<NearbyActivity> activities = [];
  List<LivePlaceSuggestion> nearbyStations = [];
  Set<String> savedStayIds = {};
  List<String> downloadedPacks = [];

  LiveCurrencyRate liveRate = const LiveCurrencyRate(
    base: 'USD',
    target: 'IDR',
    rate: 16200,
    provider: 'loading',
    fetchedAt: '',
  );
  MultiCurrencyRates? multiRates;

  List<TravelExpense> expenses = [];
  BudgetSummary? _serverBudgetSummary;
  TransitGuide? transitGuide;
  ({String name, double lat, double lng})? pendingTransitTarget;
  List<CompanionMessage> chatMessages = [];

  bool get isAuthenticated => _repository.isAuthenticated;
  bool get isTravelMode => activeTrip.isTravelMode;
  ThemeMode get themeMode => isDarkMode ? ThemeMode.dark : ThemeMode.light;

  List<TripBooking> get flightBookings =>
      bookings.where((b) => b.isFlight).toList();
  List<TripBooking> get hotelBookings =>
      bookings.where((b) => b.isHotel).toList();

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

  /// Lazy-loaded slice of stays shown in Explore feed.
  List<BudgetStay> get visibleStays {
    final all = filteredStays;
    if (all.length <= _visibleStaysLimit) return all;
    return all.sublist(0, _visibleStaysLimit);
  }

  bool get hasMoreStays => filteredStays.length > _visibleStaysLimit;
  bool get hasMoreActivities => _hasMoreActivitiesFromServer;

  Future<void> loadMoreStays() async {
    if (!hasMoreStays || isLoadingMoreStays) return;
    isLoadingMoreStays = true;
    notifyListeners();
    await Future<void>.delayed(const Duration(milliseconds: 180));
    _visibleStaysLimit += staysPageSize;
    isLoadingMoreStays = false;
    notifyListeners();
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
    _visibleStaysLimit = staysPageSize;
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

  Future<void> setDarkMode(bool dark) async {
    if (isDarkMode == dark) return;
    isDarkMode = dark;
    await _repository.saveDarkMode(dark);
    notifyListeners();
  }

  Future<void> setVoiceAutoSpeak(bool enabled) async {
    voiceService.setAutoSpeak(enabled);
    await _repository.saveAutoSpeak(enabled);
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
    isDarkMode = session.isDarkMode;
    voiceService.setAutoSpeak(session.autoSpeak);
    profile = session.profile;
    currentLat = profile.homeLat;
    currentLng = profile.homeLng;
    itinerary = session.localItinerary;
    bookings = session.localBookings;
    activeTrip = activeTrip.copyWith(mode: session.travelMode);
    savedStayIds = await _repository.getSavedStayIds();
    downloadedPacks = await _repository.getDownloadedCountryPacks();
    expenses = await _repository.getLocalExpenses(
      session.activeTripId ?? activeTrip.id,
    );
    isInitialized = true;
    notifyListeners();
  }

  /// Async live GPS, profile sync, rules, stays, and FX hydration (runs ONCE unless forced).
  Future<void> refreshLiveStartupData({bool forceRefresh = false}) async {
    if (_hasCompletedStartupSync && !forceRefresh) return;
    isBusy = true;
    isLoadingContext = true;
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
      await refreshDestinationContext(forceRefresh: forceRefresh);
      _hasCompletedStartupSync = true;
    } finally {
      isBusy = false;
      isLoadingContext = false;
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
      await refreshDestinationContext(forceRefresh: true);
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
      profile = await _repository.loginWithEmail(
        email: email,
        password: password,
      );
      isIntroSeen = true;
      await _syncTripAndFinance();
      await refreshDestinationContext(forceRefresh: true);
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
      await refreshDestinationContext(forceRefresh: true);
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
    await voiceService.stopSpeaking();
    await _repository.logout(_googleAuthService);
    profile = TravelerProfile.guestDefault().copyWith(
      homeCountryCode: profile.homeCountryCode,
      homeCity: profile.homeCity,
      homeLat: profile.homeLat,
      homeLng: profile.homeLng,
      homeCurrency: profile.homeCurrency,
      preferredLang: profile.preferredLang,
    );
    _loadedContextKey = null;
    _loadedActivitiesKey = null;
    _loadedMultiRatesKey = null;
    _hasCompletedStartupSync = false;
    hotelRateSearch = null;
    primaryStay = null;
    transitGuide = null;
    chatMessages = [];
    activities = [];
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
        title: profile.preferredLang == 'en'
            ? '$detectedCity Trip'
            : 'Perjalanan $detectedCity',
        destinationCountryCode: detectedCountry,
        destinationCity: detectedCity,
        localCurrency: rulesCheck.detectedCurrency,
        startDate: activeTrip.startDate,
        endDate: activeTrip.endDate,
        totalBudgetHome: activeTrip.totalBudgetHome,
        mode: activeTrip.mode,
        travelersCount: activeTrip.travelersCount,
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
        if (synced.itinerary.isNotEmpty) {
          itinerary = synced.itinerary;
          await _repository.saveLocalItinerary(itinerary);
        }
        if (synced.bookings.isNotEmpty) {
          bookings = synced.bookings;
          await _repository.saveLocalBookings(bookings);
        }
      }
    } catch (_) {}
  }

  Future<void> completeCalibration({
    required String homeCountryCode,
    required String homeCity,
    double? homeLat,
    double? homeLng,
    required String homeCurrency,
    required String preferredLang,
  }) async {
    isSavingTrip = true;
    notifyListeners();
    try {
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

      await refreshDestinationContext(forceRefresh: true);
    } finally {
      isSavingTrip = false;
      notifyListeners();
    }
  }

  Future<void> updateProfile({
    String? fullName,
    String? homeCountryCode,
    String? homeCity,
    double? homeLat,
    double? homeLng,
    String? homeCurrency,
  }) async {
    isSavingTrip = true;
    notifyListeners();
    try {
      final currencyChanged =
          homeCurrency != null && homeCurrency != profile.homeCurrency;
      profile = profile.copyWith(
        fullName: fullName,
        homeCountryCode: homeCountryCode,
        homeCity: homeCity,
        homeLat: homeLat,
        homeLng: homeLng,
        homeCurrency: homeCurrency,
      );
      await _repository.saveOnboardingPreferences(profile);
      if (currencyChanged) {
        _loadedContextKey = null;
        _loadedMultiRatesKey = null;
        await refreshDestinationContext(forceRefresh: true);
      }
    } finally {
      isSavingTrip = false;
      notifyListeners();
    }
  }

  Future<void> updateLanguage(String lang) async {
    if (profile.preferredLang == lang) return;
    profile = profile.copyWith(preferredLang: lang);
    await _repository.saveOnboardingPreferences(profile);
    notifyListeners();
  }

  // --- Travel Mode, Trip Editing, Itinerary & Bookings ---

  Future<void> setTravelMode(String mode) async {
    if (activeTrip.mode == mode) return;
    activeTrip = activeTrip.copyWith(mode: mode);
    await _repository.saveTravelMode(mode);
    notifyListeners();
    await _repository.updateTripOnServer(activeTrip);
  }

  Future<void> updateActiveTrip({
    String? title,
    String? destinationCity,
    String? destinationCountryCode,
    String? localCurrency,
    DateTime? startDate,
    DateTime? endDate,
    double? totalBudgetHome,
    int? travelersCount,
  }) async {
    isSavingTrip = true;
    notifyListeners();
    try {
      activeTrip = activeTrip.copyWith(
        title: title,
        destinationCity: destinationCity,
        destinationCountryCode: destinationCountryCode,
        localCurrency: localCurrency,
        startDate: startDate,
        endDate: endDate,
        totalBudgetHome: totalBudgetHome,
        travelersCount: travelersCount,
      );
      final updated = await _repository.updateTripOnServer(activeTrip);
      if (updated != null) activeTrip = updated;
      _serverBudgetSummary =
          await _repository.fetchServerBudgetSummary(activeTrip.id);
    } finally {
      isSavingTrip = false;
      notifyListeners();
    }
  }

  Future<int> importItinerary({
    required String format,
    required String content,
    bool replaceExisting = false,
  }) async {
    isSavingTrip = true;
    notifyListeners();
    try {
      final imported = await _repository.importItinerary(
        tripId: activeTrip.id,
        format: format,
        content: content,
        currencyLocal: liveRate.base,
        replaceExisting: replaceExisting,
      );
      if (replaceExisting) {
        itinerary = imported;
      } else {
        itinerary = [...itinerary, ...imported];
      }
      itinerary.sort((a, b) {
        final d = a.dayNumber.compareTo(b.dayNumber);
        return d != 0 ? d : a.startTime.compareTo(b.startTime);
      });
      await _repository.saveLocalItinerary(itinerary);
      return imported.length;
    } finally {
      isSavingTrip = false;
      notifyListeners();
    }
  }

  Future<void> addItineraryItems(List<ItineraryItem> newItems) async {
    if (newItems.isEmpty) return;
    isSavingTrip = true;
    notifyListeners();
    try {
      final savedList = <ItineraryItem>[];
      for (final item in newItems) {
        final saved = await _repository.addItineraryItem(activeTrip.id, item);
        savedList.add(saved);
      }
      itinerary = [...itinerary, ...savedList]..sort((a, b) {
          final d = a.dayNumber.compareTo(b.dayNumber);
          return d != 0 ? d : a.startTime.compareTo(b.startTime);
        });
      await _repository.saveLocalItinerary(itinerary);
    } finally {
      isSavingTrip = false;
      notifyListeners();
    }
  }

  Future<void> toggleItineraryDone(String itemId) async {
    final idx = itinerary.indexWhere((i) => i.id == itemId);
    if (idx < 0) return;
    final nextDone = !itinerary[idx].isCompleted;
    itinerary = [
      for (final item in itinerary)
        if (item.id == itemId) item.copyWith(isCompleted: nextDone) else item,
    ];
    notifyListeners();
    await _repository.saveLocalItinerary(itinerary);
    await _repository.toggleItineraryCompleted(activeTrip.id, itemId, nextDone);
  }

  Future<void> deleteItineraryItem(String itemId) async {
    itinerary = itinerary.where((i) => i.id != itemId).toList();
    notifyListeners();
    await _repository.saveLocalItinerary(itinerary);
    await _repository.deleteItineraryItem(activeTrip.id, itemId);
  }

  Future<Map<String, dynamic>> parseBookingDocument({
    required String bookingType,
    required String rawText,
  }) =>
      _repository.parseBookingText(
        tripId: activeTrip.id,
        bookingType: bookingType,
        rawText: rawText,
      );

  Future<void> addTripBooking(TripBooking booking) async {
    isSavingTrip = true;
    notifyListeners();
    try {
      final result = await _repository.addBooking(activeTrip.id, booking);
      bookings = [result.booking, ...bookings];
      await _repository.saveLocalBookings(bookings);
      if (result.primaryStay != null) {
        primaryStay = result.primaryStay;
      } else if (booking.isHotel && booking.isAnchor) {
        primaryStay = StayAnchor(
          id: booking.id,
          tripId: activeTrip.id,
          name: booking.title,
          address: booking.address ?? rulesCheck.detectedCity,
          stayType: 'hotel',
          nightlyPriceLocal: booking.priceLocal,
          currencyLocal: booking.currencyLocal,
          lat: booking.lat ?? currentLat,
          lng: booking.lng ?? currentLng,
        );
      }
    } finally {
      isSavingTrip = false;
      notifyListeners();
    }
  }

  Future<void> deleteTripBooking(String bookingId) async {
    bookings = bookings.where((b) => b.id != bookingId).toList();
    notifyListeners();
    await _repository.saveLocalBookings(bookings);
    await _repository.deleteBooking(activeTrip.id, bookingId);
  }

  // --- Location & Smart Context Caching ---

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
    isLoadingContext = true;
    notifyListeners();
    try {
      await refreshDestinationContext(forceRefresh: true);
    } finally {
      isBusy = false;
      isLoadingContext = false;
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

  Future<void> selectSuggestedDestination(
    DestinationSuggestion suggestion,
  ) async {
    await selectDestination(await _repository.resolveDestination(suggestion));
  }

  double get discoveryLat => primaryStay?.lat ?? currentLat;
  double get discoveryLng => primaryStay?.lng ?? currentLng;
  String get discoveryCity {
    final address = primaryStay?.address;
    if (address != null && address.contains(',')) {
      return address.split(',').last.trim();
    }
    return primaryStay == null
        ? rulesCheck.detectedCity
        : activeTrip.destinationCity;
  }

  HotelRateSearch? hotelRateSearch;
  int _destinationRefresh = 0;

  String _computeContextKey() =>
      '${currentLat.toStringAsFixed(3)}_${currentLng.toStringAsFixed(3)}_${primaryStay?.id ?? ''}_${profile.homeCurrency}_${hotelRateSearch?.checkin ?? ''}_${hotelRateSearch?.checkout ?? ''}_${hotelRateSearch?.adults ?? 0}';

  Future<void> searchHotelRates(HotelRateSearch search) async {
    hotelRateSearch = search;
    isBusy = true;
    isLoadingContext = true;
    notifyListeners();
    try {
      await refreshDestinationContext(forceRefresh: true);
    } finally {
      isBusy = false;
      isLoadingContext = false;
      notifyListeners();
    }
  }

  /// Lazy-load nearby attractions ONLY when not yet loaded for current destination.
  Future<void> ensureActivitiesLoaded({bool forceRefresh = false}) async {
    final key =
        '${discoveryLat.toStringAsFixed(3)}_${discoveryLng.toStringAsFixed(3)}_${profile.preferredLang}_${profile.homeCurrency}';
    if (!forceRefresh && _loadedActivitiesKey == key && activities.isNotEmpty) {
      return;
    }
    if (isLoadingActivities) return;
    isLoadingActivities = true;
    activitiesError = null;
    _activitiesOffset = 0;
    notifyListeners();
    try {
      final today = DateUtils.dateOnly(DateTime.now());
      final from = activeTrip.startDate.isBefore(today)
          ? today
          : activeTrip.startDate;
      final useDates = !activeTrip.id.startsWith('trip-active-') &&
          !activeTrip.endDate.isBefore(from);
      final res = await _repository.fetchActivities(
        lat: discoveryLat,
        lng: discoveryLng,
        language: profile.preferredLang == 'en' ? 'en' : 'id',
        currency: profile.homeCurrency,
        from: useDates ? travelDate(from) : null,
        to: useDates ? travelDate(activeTrip.endDate) : null,
        offset: 0,
        limit: activitiesPageSize,
      );
      activities = res.items;
      _hasMoreActivitiesFromServer = res.hasMore;
      _activitiesOffset = res.items.length;
      _loadedActivitiesKey = key;
    } catch (err) {
      activitiesError = _friendlyError(err);
    } finally {
      isLoadingActivities = false;
      notifyListeners();
    }
  }

  Future<void> loadMoreActivities() async {
    if (!_hasMoreActivitiesFromServer || isLoadingMoreActivities) return;
    isLoadingMoreActivities = true;
    notifyListeners();
    try {
      final res = await _repository.fetchActivities(
        lat: discoveryLat,
        lng: discoveryLng,
        language: profile.preferredLang == 'en' ? 'en' : 'id',
        currency: profile.homeCurrency,
        offset: _activitiesOffset,
        limit: activitiesPageSize,
      );
      activities = [...activities, ...res.items];
      _hasMoreActivitiesFromServer = res.hasMore;
      _activitiesOffset = activities.length;
    } finally {
      isLoadingMoreActivities = false;
      notifyListeners();
    }
  }

  Future<List<DiscoveryAirport>> searchAirports(
    String query, {
    required bool nearAnchor,
  }) =>
      _repository.fetchAirports(
        query,
        lat: nearAnchor ? discoveryLat : null,
        lng: nearAnchor ? discoveryLng : null,
      );

  Future<List<FlightOption>> searchFlights(
    DiscoveryAirport origin,
    DiscoveryAirport destination,
    DateTime date,
    int adults,
  ) =>
      _repository.fetchFlights(
        origin: origin.code,
        destination: destination.code,
        date: travelDate(date),
        adults: adults,
        currency: profile.homeCurrency,
      );

  /// Only fetches destination context when coordinates/filters changed OR forceRefresh is true.
  Future<void> ensureDestinationContextLoaded() async {
    final key = _computeContextKey();
    if (_loadedContextKey == key && stays.isNotEmpty) return;
    await refreshDestinationContext(forceRefresh: false);
  }

  Future<void> refreshDestinationContext({bool forceRefresh = true}) async {
    final key = _computeContextKey();
    if (!forceRefresh && _loadedContextKey == key && stays.isNotEmpty) {
      return;
    }
    final request = ++_destinationRefresh;
    isLoadingContext = true;
    notifyListeners();
    try {
      final result = await _repository.checkGeoRules(
        lat: currentLat,
        lng: currentLng,
        profile: profile,
      );
      if (request != _destinationRefresh) return;
      rulesCheck = result;

      // Pick sensible FX base: destination currency if different from home, else USD (never force JPY!).
      final fxBase = result.detectedCurrency == profile.homeCurrency
          ? (profile.homeCurrency == 'USD' ? 'EUR' : 'USD')
          : result.detectedCurrency;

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
          baseCurrency: fxBase,
          targetCurrency: profile.homeCurrency,
          forceRefresh: forceRefresh,
        ),
        _repository.findNearbyTransitStations(currentLat, currentLng),
      ]);

      if (request != _destinationRefresh) return;
      stays = staysResult as List<BudgetStay>;
      _visibleStaysLimit = staysPageSize;
      liveRate = rateResult as LiveCurrencyRate;
      nearbyStations = stationsResult as List<LivePlaceSuggestion>;
      _loadedContextKey = key;
    } finally {
      if (request == _destinationRefresh) {
        isLoadingContext = false;
        notifyListeners();
      }
    }
  }

  // --- Live Multi-Currency Converter (Free APIs, Any Pair, Smart Cached) ---

  Future<void> ensureMultiRatesLoaded({bool forceRefresh = false}) async {
    final key = liveRate.base;
    if (!forceRefresh && _loadedMultiRatesKey == key && multiRates != null) {
      return;
    }
    if (isLoadingRates) return;
    isLoadingRates = true;
    notifyListeners();
    try {
      final res = await _repository.fetchMultiRates(
        baseCurrency: key,
        forceRefresh: forceRefresh,
      );
      if (res != null) {
        multiRates = res;
        _loadedMultiRatesKey = key;
      }
    } finally {
      isLoadingRates = false;
      notifyListeners();
    }
  }

  Future<void> fetchLiveRatePair({
    required String baseCurrency,
    required String targetCurrency,
    bool forceRefresh = false,
  }) async {
    if (!forceRefresh &&
        liveRate.base == baseCurrency.toUpperCase() &&
        liveRate.target == targetCurrency.toUpperCase() &&
        liveRate.rate > 0 &&
        liveRate.provider != 'loading') {
      return;
    }
    isLoadingRates = true;
    isBusy = true;
    notifyListeners();
    try {
      liveRate = await _repository.fetchLiveRate(
        baseCurrency: baseCurrency,
        targetCurrency: targetCurrency,
        forceRefresh: forceRefresh,
      );
      final multi = await _repository.fetchMultiRates(
        baseCurrency: liveRate.base,
        forceRefresh: forceRefresh,
      );
      if (multi != null) {
        multiRates = multi;
        _loadedMultiRatesKey = liveRate.base;
      }
    } finally {
      isLoadingRates = false;
      isBusy = false;
      notifyListeners();
    }
  }

  Future<void> fetchLiveRateForBase(String baseCurrency) => fetchLiveRatePair(
        baseCurrency: baseCurrency,
        targetCurrency: liveRate.target,
      );

  Future<void> swapCurrencyPair() => fetchLiveRatePair(
        baseCurrency: liveRate.target,
        targetCurrency: liveRate.base,
      );

  Future<void> setStayAnchor(BudgetStay stay) async {
    isSavingTrip = true;
    notifyListeners();
    try {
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
      _loadedActivitiesKey = null;
      await refreshDestinationContext(forceRefresh: true);
    } finally {
      isSavingTrip = false;
      notifyListeners();
    }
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

  void queueTransitDestination({
    required String name,
    required double lat,
    required double lng,
  }) {
    pendingTransitTarget = (name: name, lat: lat, lng: lng);
    notifyListeners();
  }

  Future<void> decodeTransit({
    required double destLat,
    required double destLng,
    required String destName,
    String preference = 'fewest_transfers',
    bool useLiveGpsOrigin = false,
  }) async {
    transitError = null;
    isBusy = true;
    isLoadingTransit = true;
    notifyListeners();
    try {
      final originLat = useLiveGpsOrigin
          ? currentLat
          : (primaryStay?.lat ?? currentLat);
      final originLng = useLiveGpsOrigin
          ? currentLng
          : (primaryStay?.lng ?? currentLng);
      final originName = useLiveGpsOrigin
          ? rulesCheck.detectedCity
          : (primaryStay?.name ?? rulesCheck.detectedCity);

      transitGuide = await _repository.decodeTransit(
        originLat: originLat,
        originLng: originLng,
        originName: originName,
        destLat: destLat,
        destLng: destLng,
        destName: destName,
        homeCurrency: profile.homeCurrency,
        preference: preference,
        lang: profile.preferredLang == 'en' ? 'en' : 'id',
      );
    } catch (err) {
      transitError = _friendlyError(err);
    } finally {
      isBusy = false;
      isLoadingTransit = false;
      notifyListeners();
    }
  }

  Future<void> logExpense({
    required String category,
    required String title,
    required double amountLocal,
    String? currencyOverride,
  }) async {
    isSavingTrip = true;
    notifyListeners();
    try {
      final currency = (currencyOverride ?? liveRate.base).toUpperCase();
      var effectiveRate = liveRate.rate > 0 ? liveRate.rate : 1.0;
      if (currency == profile.homeCurrency) {
        effectiveRate = 1.0;
      } else if (currency != liveRate.base) {
        final fx = await _repository.fetchLiveRate(
          baseCurrency: currency,
          targetCurrency: profile.homeCurrency,
        );
        if (fx.rate > 0) effectiveRate = fx.rate;
      }

      final created = await _repository.logExpense(
        tripId: activeTrip.id,
        category: category,
        title: title,
        amountLocal: amountLocal,
        currencyLocal: currency,
        exchangeRateToHome: effectiveRate,
      );
      expenses = [created, ...expenses];
      _serverBudgetSummary =
          await _repository.fetchServerBudgetSummary(activeTrip.id);
    } finally {
      isSavingTrip = false;
      notifyListeners();
    }
  }

  Future<void> deleteExpense(String expenseId) async {
    expenses = expenses.where((e) => e.id != expenseId).toList();
    notifyListeners();
    await _repository.deleteExpense(expenseId);
    _serverBudgetSummary =
        await _repository.fetchServerBudgetSummary(activeTrip.id);
    notifyListeners();
  }

  Future<Map<String, dynamic>> buildKoinuExportPreview() async {
    final server = await _repository.fetchKoinuExportPreview(activeTrip.id);
    if (server != null) return server;
    final summary = computeBudgetSummary();
    return {
      'schemaVersion': '1.0',
      'sourceApp': 'nitikara',
      'exportedAt': DateTime.now().toIso8601String(),
      'tripId': activeTrip.id,
      'tripTitle': activeTrip.title,
      'homeCurrency': summary.homeCurrency,
      'totalBudgetHome': summary.totalBudgetHome,
      'totalSpentHome': summary.totalSpentHome,
      'transactions': expenses
          .map(
            (e) => {
              'externalId': e.id,
              'title': e.title,
              'category': e.category,
              'amountLocal': e.amountLocal,
              'currencyLocal': e.currencyLocal,
              'amountHome': e.amountHome,
              'spentAt': e.spentAt.toIso8601String(),
            },
          )
          .toList(),
    };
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
    isLoadingCompanion = true;
    notifyListeners();

    try {
      final reply = await _repository.askCompanion(
        message: trimmed,
        lat: currentLat,
        lng: currentLng,
        tripId: activeTrip.id.startsWith('trip-active-') ? null : activeTrip.id,
        lang: profile.preferredLang == 'en' ? 'en' : 'id',
        travelMode: activeTrip.mode,
      );
      chatMessages = [...chatMessages, reply];
      if (voiceService.autoSpeak) {
        await voiceService.speak(
          messageId: reply.id,
          text: reply.content,
          lang: profile.preferredLang,
        );
      }
    } catch (err) {
      companionError = _friendlyError(err);
    } finally {
      isBusy = false;
      isLoadingCompanion = false;
      notifyListeners();
    }
  }

  Future<void> clearCompanionChat() async {
    await voiceService.stopSpeaking();
    chatMessages = [];
    companionError = null;
    notifyListeners();
    await _repository.clearCompanionHistory(tripId: activeTrip.id);
  }

  BudgetSummary computeBudgetSummary() {
    final localCurr = rulesCheck.detectedCurrency;
    if (_serverBudgetSummary != null &&
        _serverBudgetSummary!.localCurrency == localCurr &&
        _serverBudgetSummary!.homeCurrency == profile.homeCurrency) {
      return _serverBudgetSummary!;
    }

    final isEn = profile.preferredLang == 'en';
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

    final remainingHome =
        max(0.0, activeTrip.totalBudgetHome - totalSpentHome);
    final rate = (localCurr == profile.homeCurrency)
        ? 1.0
        : (liveRate.base == localCurr &&
                liveRate.target == profile.homeCurrency &&
                liveRate.rate > 0
            ? liveRate.rate
            : (liveRate.target == localCurr &&
                    liveRate.base == profile.homeCurrency &&
                    liveRate.rate > 0
                ? 1.0 / liveRate.rate
                : 1.0));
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
            ? (isEn
                ? 'Daily spending is above pace'
                : 'Belanja harian melampaui target')
            : (isEn ? 'Budget pace looks healthy' : 'Ritme anggaran aman'),
        detail: isEn
            ? 'Safe daily limit for $remainingDays day(s) left: ${safeDailyLocal.round()} $localCurr (~${safeDailyHome.round()} ${profile.homeCurrency}).'
            : 'Batas aman harian untuk $remainingDays hari tersisa: ${safeDailyLocal.round()} $localCurr (~${safeDailyHome.round()} ${profile.homeCurrency}).',
      ),
    ];

    if (totalSpentHome > 0 && transitHome / totalSpentHome > 0.22) {
      suggestions.add(
        FinancialSuggestion(
          code: 'TRANSIT_PASS',
          severity: 'saving',
          title: isEn
              ? 'Consider a local transit Day Pass'
              : 'Pertimbangkan Day Pass Transportasi',
          detail: isEn
              ? 'Transit exceeds 22% of total spend. Compare single rides against a local 1-Day Pass.'
              : 'Porsi biaya transit >22%. Bandingkan tarif single-trip dengan 1-Day Pass operator lokal.',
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
          title: isEn
              ? 'Budget dining picks near $stayLabel'
              : 'Opsi makan hemat di $stayLabel',
          detail: isEn
              ? 'Food exceeds 35% of spending. Try neighborhood lunch sets near your stay.'
              : 'Belanja makan >35% total pengeluaran. Cari set menu makan siang lokal di sekitar penginapan.',
          estimatedSavingHome: (foodHome * 0.3).roundToDouble(),
        ),
      );
    }

    return BudgetSummary(
      homeCurrency: profile.homeCurrency,
      localCurrency: localCurr,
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
