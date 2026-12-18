// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Nitikara';

  @override
  String get appTagline =>
      'Your smart travel buddy to plan, navigate, and enjoy every city';

  @override
  String get onboardingTitlePrefix => 'Enjoy your trip with ';

  @override
  String get onboardingSubtitle =>
      'Organize itineraries, compare hotels and flights, check live exchange rates, and chat with your AI travel buddy.';

  @override
  String get onboardingSlide2Title => 'Have a Plan or Starting Fresh?';

  @override
  String get onboardingSlide2Subtitle =>
      'Upload your itinerary, flight tickets, and booked hotels as Stay Anchors, or let Nitikara AI build your plan and budget from scratch.';

  @override
  String get onboardingSlide3Title => 'Live Travel Mode & Local Guidance';

  @override
  String get onboardingSlide3Subtitle =>
      'Interactive transit direction maps, geo-triggered local etiquette alerts, live multi-currency rates, and a bilingual voice AI buddy.';

  @override
  String get skip => 'Skip';

  @override
  String get next => 'Next';

  @override
  String get back => 'Back';

  @override
  String get close => 'Close';

  @override
  String get cancel => 'Cancel';

  @override
  String get confirm => 'Confirm';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get edit => 'Edit';

  @override
  String get apply => 'Apply';

  @override
  String get reset => 'Reset';

  @override
  String get search => 'Search';

  @override
  String get retry => 'Retry';

  @override
  String get refresh => 'Refresh';

  @override
  String get loading => 'Loading...';

  @override
  String get saving => 'Saving...';

  @override
  String get done => 'Done';

  @override
  String get all => 'All';

  @override
  String get seeAll => 'See all';

  @override
  String get loadMore => 'Load more';

  @override
  String get noMoreItems => 'You have reached the end';

  @override
  String get getStarted => 'Start Planning Trip';

  @override
  String get signInOrRegister => 'Sign In or Create Account';

  @override
  String get signInTitle => 'Sign in to start your trip';

  @override
  String get registerTitle => 'Create your traveler account';

  @override
  String get authSubtitle =>
      'Sync your itineraries, flight tickets, Stay Anchors, local rules, and AI travel buddy across trips.';

  @override
  String get continueWithGoogle => 'Continue with Google';

  @override
  String get orUseEmail => 'or continue with email';

  @override
  String get signInTab => 'Sign In';

  @override
  String get registerTab => 'Sign Up';

  @override
  String get fullNameLabel => 'Full Name';

  @override
  String get emailLabel => 'Email';

  @override
  String get passwordLabel => 'Password';

  @override
  String get signInAction => 'Sign In';

  @override
  String get registerAction => 'Create Account';

  @override
  String get invalidEmail => 'Please enter a valid email address.';

  @override
  String get invalidPassword => 'Password must be at least 6 characters.';

  @override
  String get invalidName => 'Full name must be at least 2 characters.';

  @override
  String welcomeBack(String name) {
    return 'Welcome back, $name';
  }

  @override
  String get calibrationTitle => 'Where is your home base?';

  @override
  String calibrationSubtitle(String name) {
    return 'Hi $name, Nitikara compares your live location against your home city to trigger local rules and live currency conversion.';
  }

  @override
  String get pickHomeCityCurrency => 'Choose Home City & Currency';

  @override
  String get appLanguage => 'App Language';

  @override
  String get saveAndContinue => 'Save & Continue';

  @override
  String get tripSetupTitle => 'Set Up Your Trip';

  @override
  String get tripSetupSubtitle =>
      'Tell us where you are in your journey so Nitikara tailors the best flow for you.';

  @override
  String get hasPlanTitle => 'I already have an itinerary or bookings';

  @override
  String get hasPlanSubtitle =>
      'Upload your itinerary using our template, plus flight tickets and booked hotels as your Stay Anchor.';

  @override
  String get noPlanTitle => 'I don\'t have a travel plan yet';

  @override
  String get noPlanSubtitle =>
      'Browse hotels, attractions, flights, and budget estimates, or let Nitikara AI build a full plan.';

  @override
  String get importItineraryTitle => 'Upload / Import Itinerary';

  @override
  String get importItineraryHint =>
      'Pick a JSON/CSV/TXT file or paste your schedule below.';

  @override
  String get copyTemplate => 'Copy Template';

  @override
  String get templateCopied => 'Template copied to clipboard.';

  @override
  String get uploadFile => 'Pick File (JSON / CSV / TXT)';

  @override
  String get importNow => 'Import to Trip';

  @override
  String get attachBookingsTitle => 'Upload Tickets & Booked Hotels';

  @override
  String get attachFlight => 'Add Flight Ticket';

  @override
  String get attachHotel => 'Add Booked Hotel / Anchor';

  @override
  String get buildWithAi => 'Build Plan with AI';

  @override
  String get exploreFirst => 'Explore Stays, Attractions & Flights';

  @override
  String get budgetEstimateTitle => 'Estimated Trip Budget';

  @override
  String get navExplore => 'Explore';

  @override
  String get navFlights => 'Flights';

  @override
  String get navTransit => 'Transit';

  @override
  String get navAi => 'AI Buddy';

  @override
  String get navWallet => 'Rates';

  @override
  String get navProfile => 'Profile';

  @override
  String get modePlanning => 'Planning Mode';

  @override
  String get modeTravel => 'Travel Mode';

  @override
  String get switchToTravelMode => 'Switch to Travel Mode';

  @override
  String get switchToPlanningMode => 'Back to Planning Mode';

  @override
  String get travelModeActiveBanner => 'Travel Mode Active';

  @override
  String get travelModeHint =>
      'Live on-the-ground guidance with your schedule, Stay Anchor, and spontaneous AI tips.';

  @override
  String get spontaneousHungry => 'I\'m hungry now';

  @override
  String get spontaneousFun => 'Spontaneous fun nearby';

  @override
  String get spontaneousBackToStay => 'Route back to hotel';

  @override
  String get spontaneousLocalTips => 'Local rules here';

  @override
  String get nowAndNext => 'Now & Up Next';

  @override
  String get noItineraryYet => 'No itinerary stops yet';

  @override
  String get addStop => 'Add Stop';

  @override
  String get tripReadiness => 'Trip Readiness';

  @override
  String readyExploreCity(String city, String name) {
    return 'Ready to explore $city, $name?';
  }

  @override
  String get whereNext => 'Where to next?';

  @override
  String get searchStayOrArea => 'Search stays, neighborhoods, or cities';

  @override
  String get currentLocation => 'Current location';

  @override
  String get useMyGps => 'Use My Current GPS Location';

  @override
  String get gpsUpdated => 'Location synced to your live device GPS.';

  @override
  String get gpsUnavailable =>
      'GPS permission is not enabled or location signal is unavailable.';

  @override
  String get quickToolsTitle => 'Travel tools';

  @override
  String get bestStaysTitle => 'Featured stays';

  @override
  String get staysNearAnchor => 'Stays near your anchor';

  @override
  String get attractionsTitle => 'Attractions & Activities';

  @override
  String get flightsTitle => 'Flights';

  @override
  String get itineraryTitle => 'Itinerary & Tickets';

  @override
  String get toolPass => 'Pass & Tickets';

  @override
  String get toolStays => 'Budget Stays';

  @override
  String get toolRules => 'Local Rules';

  @override
  String get toolRail => 'Rail & Transit';

  @override
  String get unwrittenRulesTitle => 'Unwritten Local Rules';

  @override
  String get viewRules => 'View Rules';

  @override
  String rulesActiveSummary(int count, String city) {
    return '$count local rules in $city';
  }

  @override
  String safeHomeZone(String city) {
    return 'You are in your home region ($city) · Local rules stay ready to browse.';
  }

  @override
  String get mapView => 'Map';

  @override
  String get listView => 'List';

  @override
  String get priceRange => 'Price Range';

  @override
  String get priceActive => 'Price Active';

  @override
  String get resetFilter => 'Reset filters';

  @override
  String optionsCount(int count) {
    return '$count options';
  }

  @override
  String get checkHotelRates => 'Check live hotel rates';

  @override
  String get setAsStayAnchor => 'Set as Stay Anchor';

  @override
  String get activeAnchor => 'Active Anchor';

  @override
  String get confirmChangeAnchorTitle => 'Switch Stay Anchor?';

  @override
  String confirmChangeAnchorBody(String name) {
    return 'Set $name as your primary home base for transit, nearby spots, and AI recommendations?';
  }

  @override
  String anchorUpdated(String name) {
    return '$name is now your active Stay Anchor.';
  }

  @override
  String get priceUnavailable => 'Rate unavailable';

  @override
  String get perNight => '/ night';

  @override
  String get noStaysFound => 'No matching stays found';

  @override
  String get noStaysHint =>
      'Try adjusting the price range, stay type, or searching another destination.';

  @override
  String get showAllStays => 'Show all stays';

  @override
  String get noAttractionsFound => 'No attractions found nearby yet.';

  @override
  String get openGoogleMaps => 'Open route in Google Maps';

  @override
  String get tabOverview => 'Overview';

  @override
  String get tabRules => 'Local Rules';

  @override
  String get tabTransit => 'Transit';

  @override
  String get tabCosts => 'Costs';

  @override
  String get flightsSearchTab => 'Search Flights';

  @override
  String get myTicketsTab => 'My Tickets & Hotels';

  @override
  String get fromLabel => 'From';

  @override
  String get toLabel => 'To';

  @override
  String get selectOriginAirport => 'Select departure airport';

  @override
  String get selectDestAirport => 'Select arrival airport';

  @override
  String get oneWay => 'One Way';

  @override
  String get roundTrip => 'Round Trip';

  @override
  String get passengersLabel => 'Passengers';

  @override
  String adultsCount(int count) {
    return '$count Adult(s)';
  }

  @override
  String get cabinEconomy => 'Economy';

  @override
  String get cabinBusiness => 'Business';

  @override
  String get departureDate => 'Departure Date';

  @override
  String get searchFlightsAction => 'Search Flights';

  @override
  String get searchingFlights => 'Searching flight schedules and live fares...';

  @override
  String get availableFlights => 'Available Flights';

  @override
  String get filterBest => 'Best';

  @override
  String get filterCheapest => 'Cheapest';

  @override
  String get filterFastest => 'Fastest';

  @override
  String get filterNonStop => 'Non-stop';

  @override
  String get nonStop => 'Non-stop';

  @override
  String stopsCount(int count) {
    return '$count stop(s)';
  }

  @override
  String get noFlightsFound => 'No flights found for this route and date.';

  @override
  String get saveToMyTickets => 'Save to My Tickets';

  @override
  String get uploadTicketOrHotel => 'Upload / Add Ticket or Hotel';

  @override
  String get pasteTicketHint =>
      'Paste your e-ticket or hotel confirmation text, or pick a file for smart extraction.';

  @override
  String get parseWithAi => 'Auto Extract';

  @override
  String get noTicketsYet => 'No saved flight tickets or hotel bookings yet';

  @override
  String get noTicketsHint =>
      'Upload booked flights and hotels so Nitikara displays your boarding passes and sets your Stay Anchor.';

  @override
  String get confirmDeleteBookingTitle => 'Delete Booking?';

  @override
  String confirmDeleteBookingBody(String title) {
    return 'Remove \"$title\" from your trip bookings?';
  }

  @override
  String get transitTitle => 'Interactive Transit Guide';

  @override
  String get searchStationHint => 'Search station, attraction, or destination';

  @override
  String get routeAction => 'Guide';

  @override
  String get calculatingRoute => 'Calculating route and interactive map...';

  @override
  String fromOrigin(String origin) {
    return 'From: $origin';
  }

  @override
  String get nearbyTargets => 'Nearby Stations & Stops';

  @override
  String get fewestTransfers => 'Fewest Transfers';

  @override
  String get cheapest => 'Cheapest';

  @override
  String get fastest => 'Fastest';

  @override
  String get startGuidedMode => 'Start Step-by-Step Guide';

  @override
  String guidedModeActive(int done, int total) {
    return 'Guided Mode ($done/$total done)';
  }

  @override
  String get stepByStepGuide => 'Step-by-Step Directions';

  @override
  String get icCardLabel => 'IC / Tap Card';

  @override
  String get passTipLabel => 'Pass Tip';

  @override
  String platformLabel(String platform) {
    return 'Platform: $platform';
  }

  @override
  String exitGateLabel(String gate) {
    return 'Exit Gate: $gate';
  }

  @override
  String get transitReadyTitle => 'Interactive Route Map Ready';

  @override
  String get transitReadyBody =>
      'Pick a nearby station, itinerary stop, or search a destination above to view live mapped directions.';

  @override
  String calculateRouteTo(String name) {
    return 'Guide Me to $name';
  }

  @override
  String get companionTitle => 'Nitikara AI Buddy';

  @override
  String get askCompanionAi => 'Ask Nitikara AI';

  @override
  String get aiInputHint =>
      'Ask anything about your trip, food, transit, or budget...';

  @override
  String get aiThinking => 'Nitikara is thinking for you...';

  @override
  String get aiVoiceAutoSpeak => 'Auto Voice';

  @override
  String aiListening(String lang) {
    return 'Listening ($lang)...';
  }

  @override
  String get aiSpeaking => 'Speaking...';

  @override
  String get aiVoiceUnavailable =>
      'Voice recognition is unavailable on this device.';

  @override
  String get clearChat => 'Clear Chat';

  @override
  String get confirmClearChatTitle => 'Clear Chat History?';

  @override
  String get confirmClearChatBody =>
      'All Nitikara AI messages for this trip will be cleared.';

  @override
  String get applyPlanAction => 'Apply Plan to My Trip';

  @override
  String get confirmApplyPlanTitle => 'Apply AI Plan?';

  @override
  String confirmApplyPlanBody(int count) {
    return 'Add $count stops from Nitikara AI to your active trip itinerary?';
  }

  @override
  String get planAppliedSuccess => 'AI plan added to your itinerary!';

  @override
  String get walletTitle => 'Live Rates & Budget';

  @override
  String get liveCurrencyConverter => 'Live Currency Converter';

  @override
  String get liveRateBadge => 'Live Rate';

  @override
  String get offlineCacheBadge => 'Offline Cache';

  @override
  String get swapCurrencies => 'Swap Currencies';

  @override
  String get selectCurrency => 'Select Currency';

  @override
  String get popularRates => 'Today\'s Live Rates';

  @override
  String get refreshingRates => 'Refreshing live exchange rates...';

  @override
  String tripBudgetTitle(int days) {
    return 'Trip Budget ($days days left)';
  }

  @override
  String get editBudget => 'Edit Budget';

  @override
  String get remainingLabel => 'Remaining';

  @override
  String get safeDailyLabel => 'Safe daily spend';

  @override
  String get smartSuggestions => 'Smart Financial Tips';

  @override
  String get expenseHistory => 'Expense History';

  @override
  String get logExpense => 'Add';

  @override
  String get addExpenseTitle => 'Log Expense';

  @override
  String get expenseNameLabel => 'Expense Name (e.g. Street Lunch)';

  @override
  String expenseAmountLabel(String currency) {
    return 'Amount ($currency)';
  }

  @override
  String get saveExpense => 'Save Expense';

  @override
  String get confirmDeleteExpenseTitle => 'Delete Expense?';

  @override
  String confirmDeleteExpenseBody(String title) {
    return 'Remove \"$title\" from your trip budget?';
  }

  @override
  String get noExpensesYet =>
      'No expenses logged yet. Tap \"Add\" to track spending with automatic live rate conversion.';

  @override
  String get koinuTitle => 'Koinu Budget Sync';

  @override
  String get koinuSubtitle =>
      'Direct budget and wallet sync with Koinu is planned next. You can preview the Koinu-ready export payload now.';

  @override
  String get koinuStatusPending => 'Koinu API Setup Pending';

  @override
  String get koinuPreviewAction => 'Preview Koinu Export Payload';

  @override
  String get profileTitle => 'Profile & Settings';

  @override
  String get editProfile => 'Edit Profile';

  @override
  String get sectionTravelSetup => 'Travel Setup';

  @override
  String get sectionPreferences => 'Preferences';

  @override
  String get sectionOfflineTools => 'Offline & Location Tools';

  @override
  String get sectionAccount => 'Account & About';

  @override
  String get homeRegionLabel => 'Home Region & Currency';

  @override
  String get darkModeLabel => 'Dark Mode';

  @override
  String get voiceSettingsLabel => 'AI Voice Buddy (ID & EN)';

  @override
  String get offlinePacksLabel => 'Offline Rule Packs';

  @override
  String get gpsToolsLabel => 'GPS & Active Location';

  @override
  String get savedStaysLabel => 'Saved Stays';

  @override
  String get aboutNitikara => 'About Nitikara';

  @override
  String get signOut => 'Sign Out';

  @override
  String get confirmSignOutTitle => 'Sign Out of Nitikara?';

  @override
  String get confirmSignOutBody =>
      'Your offline cache stays safe, and you can sign back in anytime to sync your trips.';

  @override
  String confirmDownloadPackTitle(String code) {
    return 'Download $code Offline Pack?';
  }

  @override
  String confirmDownloadPackBody(String code) {
    return 'Save verified unwritten local rules for $code to SQLite so they work offline.';
  }

  @override
  String packSavedSuccess(String code) {
    return '$code rules pack saved to offline SQLite cache.';
  }

  @override
  String get packDownloadFailed =>
      'Failed to download rules pack. Please check your connection.';
}
