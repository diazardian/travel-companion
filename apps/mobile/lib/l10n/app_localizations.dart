import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_id.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('id'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Nitikara'**
  String get appName;

  /// No description provided for @appTagline.
  ///
  /// In en, this message translates to:
  /// **'Your smart travel buddy to plan, navigate, and enjoy every city'**
  String get appTagline;

  /// No description provided for @onboardingTitlePrefix.
  ///
  /// In en, this message translates to:
  /// **'Enjoy your trip with '**
  String get onboardingTitlePrefix;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Organize itineraries, compare hotels and flights, check live exchange rates, and chat with your AI travel buddy.'**
  String get onboardingSubtitle;

  /// No description provided for @onboardingSlide2Title.
  ///
  /// In en, this message translates to:
  /// **'Have a Plan or Starting Fresh?'**
  String get onboardingSlide2Title;

  /// No description provided for @onboardingSlide2Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Upload your itinerary, flight tickets, and booked hotels as Stay Anchors, or let Nitikara AI build your plan and budget from scratch.'**
  String get onboardingSlide2Subtitle;

  /// No description provided for @onboardingSlide3Title.
  ///
  /// In en, this message translates to:
  /// **'Live Travel Mode & Local Guidance'**
  String get onboardingSlide3Title;

  /// No description provided for @onboardingSlide3Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Interactive transit direction maps, geo-triggered local etiquette alerts, live multi-currency rates, and a bilingual voice AI buddy.'**
  String get onboardingSlide3Subtitle;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get next;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading...'**
  String get loading;

  /// No description provided for @saving.
  ///
  /// In en, this message translates to:
  /// **'Saving...'**
  String get saving;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @seeAll.
  ///
  /// In en, this message translates to:
  /// **'See all'**
  String get seeAll;

  /// No description provided for @loadMore.
  ///
  /// In en, this message translates to:
  /// **'Load more'**
  String get loadMore;

  /// No description provided for @noMoreItems.
  ///
  /// In en, this message translates to:
  /// **'You have reached the end'**
  String get noMoreItems;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Start Planning Trip'**
  String get getStarted;

  /// No description provided for @signInOrRegister.
  ///
  /// In en, this message translates to:
  /// **'Sign In or Create Account'**
  String get signInOrRegister;

  /// No description provided for @signInTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to start your trip'**
  String get signInTitle;

  /// No description provided for @registerTitle.
  ///
  /// In en, this message translates to:
  /// **'Create your traveler account'**
  String get registerTitle;

  /// No description provided for @authSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sync your itineraries, flight tickets, Stay Anchors, local rules, and AI travel buddy across trips.'**
  String get authSubtitle;

  /// No description provided for @continueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get continueWithGoogle;

  /// No description provided for @orUseEmail.
  ///
  /// In en, this message translates to:
  /// **'or continue with email'**
  String get orUseEmail;

  /// No description provided for @signInTab.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signInTab;

  /// No description provided for @registerTab.
  ///
  /// In en, this message translates to:
  /// **'Sign Up'**
  String get registerTab;

  /// No description provided for @fullNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Full Name'**
  String get fullNameLabel;

  /// No description provided for @emailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get emailLabel;

  /// No description provided for @passwordLabel.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get passwordLabel;

  /// No description provided for @signInAction.
  ///
  /// In en, this message translates to:
  /// **'Sign In'**
  String get signInAction;

  /// No description provided for @registerAction.
  ///
  /// In en, this message translates to:
  /// **'Create Account'**
  String get registerAction;

  /// No description provided for @invalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Please enter a valid email address.'**
  String get invalidEmail;

  /// No description provided for @invalidPassword.
  ///
  /// In en, this message translates to:
  /// **'Password must be at least 6 characters.'**
  String get invalidPassword;

  /// No description provided for @invalidName.
  ///
  /// In en, this message translates to:
  /// **'Full name must be at least 2 characters.'**
  String get invalidName;

  /// No description provided for @welcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back, {name}'**
  String welcomeBack(String name);

  /// No description provided for @calibrationTitle.
  ///
  /// In en, this message translates to:
  /// **'Where is your home base?'**
  String get calibrationTitle;

  /// No description provided for @calibrationSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Hi {name}, Nitikara compares your live location against your home city to trigger local rules and live currency conversion.'**
  String calibrationSubtitle(String name);

  /// No description provided for @pickHomeCityCurrency.
  ///
  /// In en, this message translates to:
  /// **'Choose Home City & Currency'**
  String get pickHomeCityCurrency;

  /// No description provided for @appLanguage.
  ///
  /// In en, this message translates to:
  /// **'App Language'**
  String get appLanguage;

  /// No description provided for @saveAndContinue.
  ///
  /// In en, this message translates to:
  /// **'Save & Continue'**
  String get saveAndContinue;

  /// No description provided for @tripSetupTitle.
  ///
  /// In en, this message translates to:
  /// **'Set Up Your Trip'**
  String get tripSetupTitle;

  /// No description provided for @tripSetupSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tell us where you are in your journey so Nitikara tailors the best flow for you.'**
  String get tripSetupSubtitle;

  /// No description provided for @hasPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'I already have an itinerary or bookings'**
  String get hasPlanTitle;

  /// No description provided for @hasPlanSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Upload your itinerary using our template, plus flight tickets and booked hotels as your Stay Anchor.'**
  String get hasPlanSubtitle;

  /// No description provided for @noPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'I don\'t have a travel plan yet'**
  String get noPlanTitle;

  /// No description provided for @noPlanSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Browse hotels, attractions, flights, and budget estimates, or let Nitikara AI build a full plan.'**
  String get noPlanSubtitle;

  /// No description provided for @importItineraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Upload / Import Itinerary'**
  String get importItineraryTitle;

  /// No description provided for @importItineraryHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a JSON/CSV/TXT file or paste your schedule below.'**
  String get importItineraryHint;

  /// No description provided for @copyTemplate.
  ///
  /// In en, this message translates to:
  /// **'Copy Template'**
  String get copyTemplate;

  /// No description provided for @templateCopied.
  ///
  /// In en, this message translates to:
  /// **'Template copied to clipboard.'**
  String get templateCopied;

  /// No description provided for @uploadFile.
  ///
  /// In en, this message translates to:
  /// **'Pick File (JSON / CSV / TXT)'**
  String get uploadFile;

  /// No description provided for @importNow.
  ///
  /// In en, this message translates to:
  /// **'Import to Trip'**
  String get importNow;

  /// No description provided for @attachBookingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Upload Tickets & Booked Hotels'**
  String get attachBookingsTitle;

  /// No description provided for @attachFlight.
  ///
  /// In en, this message translates to:
  /// **'Add Flight Ticket'**
  String get attachFlight;

  /// No description provided for @attachHotel.
  ///
  /// In en, this message translates to:
  /// **'Add Booked Hotel / Anchor'**
  String get attachHotel;

  /// No description provided for @buildWithAi.
  ///
  /// In en, this message translates to:
  /// **'Build Plan with AI'**
  String get buildWithAi;

  /// No description provided for @exploreFirst.
  ///
  /// In en, this message translates to:
  /// **'Explore Stays, Attractions & Flights'**
  String get exploreFirst;

  /// No description provided for @budgetEstimateTitle.
  ///
  /// In en, this message translates to:
  /// **'Estimated Trip Budget'**
  String get budgetEstimateTitle;

  /// No description provided for @navExplore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get navExplore;

  /// No description provided for @navFlights.
  ///
  /// In en, this message translates to:
  /// **'Flights'**
  String get navFlights;

  /// No description provided for @navTransit.
  ///
  /// In en, this message translates to:
  /// **'Transit'**
  String get navTransit;

  /// No description provided for @navAi.
  ///
  /// In en, this message translates to:
  /// **'AI Buddy'**
  String get navAi;

  /// No description provided for @navWallet.
  ///
  /// In en, this message translates to:
  /// **'Rates'**
  String get navWallet;

  /// No description provided for @navProfile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get navProfile;

  /// No description provided for @modePlanning.
  ///
  /// In en, this message translates to:
  /// **'Planning Mode'**
  String get modePlanning;

  /// No description provided for @modeTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel Mode'**
  String get modeTravel;

  /// No description provided for @switchToTravelMode.
  ///
  /// In en, this message translates to:
  /// **'Switch to Travel Mode'**
  String get switchToTravelMode;

  /// No description provided for @switchToPlanningMode.
  ///
  /// In en, this message translates to:
  /// **'Back to Planning Mode'**
  String get switchToPlanningMode;

  /// No description provided for @travelModeActiveBanner.
  ///
  /// In en, this message translates to:
  /// **'Travel Mode Active'**
  String get travelModeActiveBanner;

  /// No description provided for @travelModeHint.
  ///
  /// In en, this message translates to:
  /// **'Live on-the-ground guidance with your schedule, Stay Anchor, and spontaneous AI tips.'**
  String get travelModeHint;

  /// No description provided for @spontaneousHungry.
  ///
  /// In en, this message translates to:
  /// **'I\'m hungry now'**
  String get spontaneousHungry;

  /// No description provided for @spontaneousFun.
  ///
  /// In en, this message translates to:
  /// **'Spontaneous fun nearby'**
  String get spontaneousFun;

  /// No description provided for @spontaneousBackToStay.
  ///
  /// In en, this message translates to:
  /// **'Route back to hotel'**
  String get spontaneousBackToStay;

  /// No description provided for @spontaneousLocalTips.
  ///
  /// In en, this message translates to:
  /// **'Local rules here'**
  String get spontaneousLocalTips;

  /// No description provided for @nowAndNext.
  ///
  /// In en, this message translates to:
  /// **'Now & Up Next'**
  String get nowAndNext;

  /// No description provided for @noItineraryYet.
  ///
  /// In en, this message translates to:
  /// **'No itinerary stops yet'**
  String get noItineraryYet;

  /// No description provided for @addStop.
  ///
  /// In en, this message translates to:
  /// **'Add Stop'**
  String get addStop;

  /// No description provided for @tripReadiness.
  ///
  /// In en, this message translates to:
  /// **'Trip Readiness'**
  String get tripReadiness;

  /// No description provided for @readyExploreCity.
  ///
  /// In en, this message translates to:
  /// **'Ready to explore {city}, {name}?'**
  String readyExploreCity(String city, String name);

  /// No description provided for @whereNext.
  ///
  /// In en, this message translates to:
  /// **'Where to next?'**
  String get whereNext;

  /// No description provided for @searchStayOrArea.
  ///
  /// In en, this message translates to:
  /// **'Search stays, neighborhoods, or cities'**
  String get searchStayOrArea;

  /// No description provided for @currentLocation.
  ///
  /// In en, this message translates to:
  /// **'Current location'**
  String get currentLocation;

  /// No description provided for @useMyGps.
  ///
  /// In en, this message translates to:
  /// **'Use My Current GPS Location'**
  String get useMyGps;

  /// No description provided for @gpsUpdated.
  ///
  /// In en, this message translates to:
  /// **'Location synced to your live device GPS.'**
  String get gpsUpdated;

  /// No description provided for @gpsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'GPS permission is not enabled or location signal is unavailable.'**
  String get gpsUnavailable;

  /// No description provided for @quickToolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Travel tools'**
  String get quickToolsTitle;

  /// No description provided for @bestStaysTitle.
  ///
  /// In en, this message translates to:
  /// **'Featured stays'**
  String get bestStaysTitle;

  /// No description provided for @staysNearAnchor.
  ///
  /// In en, this message translates to:
  /// **'Stays near your anchor'**
  String get staysNearAnchor;

  /// No description provided for @attractionsTitle.
  ///
  /// In en, this message translates to:
  /// **'Attractions & Activities'**
  String get attractionsTitle;

  /// No description provided for @flightsTitle.
  ///
  /// In en, this message translates to:
  /// **'Flights'**
  String get flightsTitle;

  /// No description provided for @itineraryTitle.
  ///
  /// In en, this message translates to:
  /// **'Itinerary & Tickets'**
  String get itineraryTitle;

  /// No description provided for @toolPass.
  ///
  /// In en, this message translates to:
  /// **'Pass & Tickets'**
  String get toolPass;

  /// No description provided for @toolStays.
  ///
  /// In en, this message translates to:
  /// **'Budget Stays'**
  String get toolStays;

  /// No description provided for @toolRules.
  ///
  /// In en, this message translates to:
  /// **'Local Rules'**
  String get toolRules;

  /// No description provided for @toolRail.
  ///
  /// In en, this message translates to:
  /// **'Rail & Transit'**
  String get toolRail;

  /// No description provided for @unwrittenRulesTitle.
  ///
  /// In en, this message translates to:
  /// **'Unwritten Local Rules'**
  String get unwrittenRulesTitle;

  /// No description provided for @viewRules.
  ///
  /// In en, this message translates to:
  /// **'View Rules'**
  String get viewRules;

  /// No description provided for @rulesActiveSummary.
  ///
  /// In en, this message translates to:
  /// **'{count} local rules in {city}'**
  String rulesActiveSummary(int count, String city);

  /// No description provided for @safeHomeZone.
  ///
  /// In en, this message translates to:
  /// **'You are in your home region ({city}) · Local rules stay ready to browse.'**
  String safeHomeZone(String city);

  /// No description provided for @mapView.
  ///
  /// In en, this message translates to:
  /// **'Map'**
  String get mapView;

  /// No description provided for @listView.
  ///
  /// In en, this message translates to:
  /// **'List'**
  String get listView;

  /// No description provided for @priceRange.
  ///
  /// In en, this message translates to:
  /// **'Price Range'**
  String get priceRange;

  /// No description provided for @priceActive.
  ///
  /// In en, this message translates to:
  /// **'Price Active'**
  String get priceActive;

  /// No description provided for @resetFilter.
  ///
  /// In en, this message translates to:
  /// **'Reset filters'**
  String get resetFilter;

  /// No description provided for @optionsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} options'**
  String optionsCount(int count);

  /// No description provided for @checkHotelRates.
  ///
  /// In en, this message translates to:
  /// **'Check live hotel rates'**
  String get checkHotelRates;

  /// No description provided for @setAsStayAnchor.
  ///
  /// In en, this message translates to:
  /// **'Set as Stay Anchor'**
  String get setAsStayAnchor;

  /// No description provided for @activeAnchor.
  ///
  /// In en, this message translates to:
  /// **'Active Anchor'**
  String get activeAnchor;

  /// No description provided for @confirmChangeAnchorTitle.
  ///
  /// In en, this message translates to:
  /// **'Switch Stay Anchor?'**
  String get confirmChangeAnchorTitle;

  /// No description provided for @confirmChangeAnchorBody.
  ///
  /// In en, this message translates to:
  /// **'Set {name} as your primary home base for transit, nearby spots, and AI recommendations?'**
  String confirmChangeAnchorBody(String name);

  /// No description provided for @anchorUpdated.
  ///
  /// In en, this message translates to:
  /// **'{name} is now your active Stay Anchor.'**
  String anchorUpdated(String name);

  /// No description provided for @priceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Rate unavailable'**
  String get priceUnavailable;

  /// No description provided for @perNight.
  ///
  /// In en, this message translates to:
  /// **'/ night'**
  String get perNight;

  /// No description provided for @noStaysFound.
  ///
  /// In en, this message translates to:
  /// **'No matching stays found'**
  String get noStaysFound;

  /// No description provided for @noStaysHint.
  ///
  /// In en, this message translates to:
  /// **'Try adjusting the price range, stay type, or searching another destination.'**
  String get noStaysHint;

  /// No description provided for @showAllStays.
  ///
  /// In en, this message translates to:
  /// **'Show all stays'**
  String get showAllStays;

  /// No description provided for @noAttractionsFound.
  ///
  /// In en, this message translates to:
  /// **'No attractions found nearby yet.'**
  String get noAttractionsFound;

  /// No description provided for @openGoogleMaps.
  ///
  /// In en, this message translates to:
  /// **'Open route in Google Maps'**
  String get openGoogleMaps;

  /// No description provided for @tabOverview.
  ///
  /// In en, this message translates to:
  /// **'Overview'**
  String get tabOverview;

  /// No description provided for @tabRules.
  ///
  /// In en, this message translates to:
  /// **'Local Rules'**
  String get tabRules;

  /// No description provided for @tabTransit.
  ///
  /// In en, this message translates to:
  /// **'Transit'**
  String get tabTransit;

  /// No description provided for @tabCosts.
  ///
  /// In en, this message translates to:
  /// **'Costs'**
  String get tabCosts;

  /// No description provided for @flightsSearchTab.
  ///
  /// In en, this message translates to:
  /// **'Search Flights'**
  String get flightsSearchTab;

  /// No description provided for @myTicketsTab.
  ///
  /// In en, this message translates to:
  /// **'My Tickets & Hotels'**
  String get myTicketsTab;

  /// No description provided for @fromLabel.
  ///
  /// In en, this message translates to:
  /// **'From'**
  String get fromLabel;

  /// No description provided for @toLabel.
  ///
  /// In en, this message translates to:
  /// **'To'**
  String get toLabel;

  /// No description provided for @selectOriginAirport.
  ///
  /// In en, this message translates to:
  /// **'Select departure airport'**
  String get selectOriginAirport;

  /// No description provided for @selectDestAirport.
  ///
  /// In en, this message translates to:
  /// **'Select arrival airport'**
  String get selectDestAirport;

  /// No description provided for @oneWay.
  ///
  /// In en, this message translates to:
  /// **'One Way'**
  String get oneWay;

  /// No description provided for @roundTrip.
  ///
  /// In en, this message translates to:
  /// **'Round Trip'**
  String get roundTrip;

  /// No description provided for @passengersLabel.
  ///
  /// In en, this message translates to:
  /// **'Passengers'**
  String get passengersLabel;

  /// No description provided for @adultsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Adult(s)'**
  String adultsCount(int count);

  /// No description provided for @cabinEconomy.
  ///
  /// In en, this message translates to:
  /// **'Economy'**
  String get cabinEconomy;

  /// No description provided for @cabinBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get cabinBusiness;

  /// No description provided for @departureDate.
  ///
  /// In en, this message translates to:
  /// **'Departure Date'**
  String get departureDate;

  /// No description provided for @searchFlightsAction.
  ///
  /// In en, this message translates to:
  /// **'Search Flights'**
  String get searchFlightsAction;

  /// No description provided for @searchingFlights.
  ///
  /// In en, this message translates to:
  /// **'Searching flight schedules and live fares...'**
  String get searchingFlights;

  /// No description provided for @availableFlights.
  ///
  /// In en, this message translates to:
  /// **'Available Flights'**
  String get availableFlights;

  /// No description provided for @filterBest.
  ///
  /// In en, this message translates to:
  /// **'Best'**
  String get filterBest;

  /// No description provided for @filterCheapest.
  ///
  /// In en, this message translates to:
  /// **'Cheapest'**
  String get filterCheapest;

  /// No description provided for @filterFastest.
  ///
  /// In en, this message translates to:
  /// **'Fastest'**
  String get filterFastest;

  /// No description provided for @filterNonStop.
  ///
  /// In en, this message translates to:
  /// **'Non-stop'**
  String get filterNonStop;

  /// No description provided for @nonStop.
  ///
  /// In en, this message translates to:
  /// **'Non-stop'**
  String get nonStop;

  /// No description provided for @stopsCount.
  ///
  /// In en, this message translates to:
  /// **'{count} stop(s)'**
  String stopsCount(int count);

  /// No description provided for @noFlightsFound.
  ///
  /// In en, this message translates to:
  /// **'No flights found for this route and date.'**
  String get noFlightsFound;

  /// No description provided for @saveToMyTickets.
  ///
  /// In en, this message translates to:
  /// **'Save to My Tickets'**
  String get saveToMyTickets;

  /// No description provided for @uploadTicketOrHotel.
  ///
  /// In en, this message translates to:
  /// **'Upload / Add Ticket or Hotel'**
  String get uploadTicketOrHotel;

  /// No description provided for @pasteTicketHint.
  ///
  /// In en, this message translates to:
  /// **'Paste your e-ticket or hotel confirmation text, or pick a file for smart extraction.'**
  String get pasteTicketHint;

  /// No description provided for @parseWithAi.
  ///
  /// In en, this message translates to:
  /// **'Auto Extract'**
  String get parseWithAi;

  /// No description provided for @noTicketsYet.
  ///
  /// In en, this message translates to:
  /// **'No saved flight tickets or hotel bookings yet'**
  String get noTicketsYet;

  /// No description provided for @noTicketsHint.
  ///
  /// In en, this message translates to:
  /// **'Upload booked flights and hotels so Nitikara displays your boarding passes and sets your Stay Anchor.'**
  String get noTicketsHint;

  /// No description provided for @confirmDeleteBookingTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Booking?'**
  String get confirmDeleteBookingTitle;

  /// No description provided for @confirmDeleteBookingBody.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{title}\" from your trip bookings?'**
  String confirmDeleteBookingBody(String title);

  /// No description provided for @transitTitle.
  ///
  /// In en, this message translates to:
  /// **'Interactive Transit Guide'**
  String get transitTitle;

  /// No description provided for @searchStationHint.
  ///
  /// In en, this message translates to:
  /// **'Search station, attraction, or destination'**
  String get searchStationHint;

  /// No description provided for @routeAction.
  ///
  /// In en, this message translates to:
  /// **'Guide'**
  String get routeAction;

  /// No description provided for @calculatingRoute.
  ///
  /// In en, this message translates to:
  /// **'Calculating route and interactive map...'**
  String get calculatingRoute;

  /// No description provided for @fromOrigin.
  ///
  /// In en, this message translates to:
  /// **'From: {origin}'**
  String fromOrigin(String origin);

  /// No description provided for @nearbyTargets.
  ///
  /// In en, this message translates to:
  /// **'Nearby Stations & Stops'**
  String get nearbyTargets;

  /// No description provided for @fewestTransfers.
  ///
  /// In en, this message translates to:
  /// **'Fewest Transfers'**
  String get fewestTransfers;

  /// No description provided for @cheapest.
  ///
  /// In en, this message translates to:
  /// **'Cheapest'**
  String get cheapest;

  /// No description provided for @fastest.
  ///
  /// In en, this message translates to:
  /// **'Fastest'**
  String get fastest;

  /// No description provided for @startGuidedMode.
  ///
  /// In en, this message translates to:
  /// **'Start Step-by-Step Guide'**
  String get startGuidedMode;

  /// No description provided for @guidedModeActive.
  ///
  /// In en, this message translates to:
  /// **'Guided Mode ({done}/{total} done)'**
  String guidedModeActive(int done, int total);

  /// No description provided for @stepByStepGuide.
  ///
  /// In en, this message translates to:
  /// **'Step-by-Step Directions'**
  String get stepByStepGuide;

  /// No description provided for @icCardLabel.
  ///
  /// In en, this message translates to:
  /// **'IC / Tap Card'**
  String get icCardLabel;

  /// No description provided for @passTipLabel.
  ///
  /// In en, this message translates to:
  /// **'Pass Tip'**
  String get passTipLabel;

  /// No description provided for @platformLabel.
  ///
  /// In en, this message translates to:
  /// **'Platform: {platform}'**
  String platformLabel(String platform);

  /// No description provided for @exitGateLabel.
  ///
  /// In en, this message translates to:
  /// **'Exit Gate: {gate}'**
  String exitGateLabel(String gate);

  /// No description provided for @transitReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Interactive Route Map Ready'**
  String get transitReadyTitle;

  /// No description provided for @transitReadyBody.
  ///
  /// In en, this message translates to:
  /// **'Pick a nearby station, itinerary stop, or search a destination above to view live mapped directions.'**
  String get transitReadyBody;

  /// No description provided for @calculateRouteTo.
  ///
  /// In en, this message translates to:
  /// **'Guide Me to {name}'**
  String calculateRouteTo(String name);

  /// No description provided for @companionTitle.
  ///
  /// In en, this message translates to:
  /// **'Nitikara AI Buddy'**
  String get companionTitle;

  /// No description provided for @askCompanionAi.
  ///
  /// In en, this message translates to:
  /// **'Ask Nitikara AI'**
  String get askCompanionAi;

  /// No description provided for @aiInputHint.
  ///
  /// In en, this message translates to:
  /// **'Ask anything about your trip, food, transit, or budget...'**
  String get aiInputHint;

  /// No description provided for @aiThinking.
  ///
  /// In en, this message translates to:
  /// **'Nitikara is thinking for you...'**
  String get aiThinking;

  /// No description provided for @aiVoiceAutoSpeak.
  ///
  /// In en, this message translates to:
  /// **'Auto Voice'**
  String get aiVoiceAutoSpeak;

  /// No description provided for @aiListening.
  ///
  /// In en, this message translates to:
  /// **'Listening ({lang})...'**
  String aiListening(String lang);

  /// No description provided for @aiSpeaking.
  ///
  /// In en, this message translates to:
  /// **'Speaking...'**
  String get aiSpeaking;

  /// No description provided for @aiVoiceUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Voice recognition is unavailable on this device.'**
  String get aiVoiceUnavailable;

  /// No description provided for @clearChat.
  ///
  /// In en, this message translates to:
  /// **'Clear Chat'**
  String get clearChat;

  /// No description provided for @confirmClearChatTitle.
  ///
  /// In en, this message translates to:
  /// **'Clear Chat History?'**
  String get confirmClearChatTitle;

  /// No description provided for @confirmClearChatBody.
  ///
  /// In en, this message translates to:
  /// **'All Nitikara AI messages for this trip will be cleared.'**
  String get confirmClearChatBody;

  /// No description provided for @applyPlanAction.
  ///
  /// In en, this message translates to:
  /// **'Apply Plan to My Trip'**
  String get applyPlanAction;

  /// No description provided for @confirmApplyPlanTitle.
  ///
  /// In en, this message translates to:
  /// **'Apply AI Plan?'**
  String get confirmApplyPlanTitle;

  /// No description provided for @confirmApplyPlanBody.
  ///
  /// In en, this message translates to:
  /// **'Add {count} stops from Nitikara AI to your active trip itinerary?'**
  String confirmApplyPlanBody(int count);

  /// No description provided for @planAppliedSuccess.
  ///
  /// In en, this message translates to:
  /// **'AI plan added to your itinerary!'**
  String get planAppliedSuccess;

  /// No description provided for @walletTitle.
  ///
  /// In en, this message translates to:
  /// **'Live Rates & Budget'**
  String get walletTitle;

  /// No description provided for @liveCurrencyConverter.
  ///
  /// In en, this message translates to:
  /// **'Live Currency Converter'**
  String get liveCurrencyConverter;

  /// No description provided for @liveRateBadge.
  ///
  /// In en, this message translates to:
  /// **'Live Rate'**
  String get liveRateBadge;

  /// No description provided for @offlineCacheBadge.
  ///
  /// In en, this message translates to:
  /// **'Offline Cache'**
  String get offlineCacheBadge;

  /// No description provided for @swapCurrencies.
  ///
  /// In en, this message translates to:
  /// **'Swap Currencies'**
  String get swapCurrencies;

  /// No description provided for @selectCurrency.
  ///
  /// In en, this message translates to:
  /// **'Select Currency'**
  String get selectCurrency;

  /// No description provided for @popularRates.
  ///
  /// In en, this message translates to:
  /// **'Today\'s Live Rates'**
  String get popularRates;

  /// No description provided for @refreshingRates.
  ///
  /// In en, this message translates to:
  /// **'Refreshing live exchange rates...'**
  String get refreshingRates;

  /// No description provided for @tripBudgetTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip Budget ({days} days left)'**
  String tripBudgetTitle(int days);

  /// No description provided for @editBudget.
  ///
  /// In en, this message translates to:
  /// **'Edit Budget'**
  String get editBudget;

  /// No description provided for @remainingLabel.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get remainingLabel;

  /// No description provided for @safeDailyLabel.
  ///
  /// In en, this message translates to:
  /// **'Safe daily spend'**
  String get safeDailyLabel;

  /// No description provided for @smartSuggestions.
  ///
  /// In en, this message translates to:
  /// **'Smart Financial Tips'**
  String get smartSuggestions;

  /// No description provided for @expenseHistory.
  ///
  /// In en, this message translates to:
  /// **'Expense History'**
  String get expenseHistory;

  /// No description provided for @logExpense.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get logExpense;

  /// No description provided for @addExpenseTitle.
  ///
  /// In en, this message translates to:
  /// **'Log Expense'**
  String get addExpenseTitle;

  /// No description provided for @expenseNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Expense Name (e.g. Street Lunch)'**
  String get expenseNameLabel;

  /// No description provided for @expenseAmountLabel.
  ///
  /// In en, this message translates to:
  /// **'Amount ({currency})'**
  String expenseAmountLabel(String currency);

  /// No description provided for @saveExpense.
  ///
  /// In en, this message translates to:
  /// **'Save Expense'**
  String get saveExpense;

  /// No description provided for @confirmDeleteExpenseTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Expense?'**
  String get confirmDeleteExpenseTitle;

  /// No description provided for @confirmDeleteExpenseBody.
  ///
  /// In en, this message translates to:
  /// **'Remove \"{title}\" from your trip budget?'**
  String confirmDeleteExpenseBody(String title);

  /// No description provided for @noExpensesYet.
  ///
  /// In en, this message translates to:
  /// **'No expenses logged yet. Tap \"Add\" to track spending with automatic live rate conversion.'**
  String get noExpensesYet;

  /// No description provided for @koinuTitle.
  ///
  /// In en, this message translates to:
  /// **'Koinu Budget Sync'**
  String get koinuTitle;

  /// No description provided for @koinuSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Direct budget and wallet sync with Koinu is planned next. You can preview the Koinu-ready export payload now.'**
  String get koinuSubtitle;

  /// No description provided for @koinuStatusPending.
  ///
  /// In en, this message translates to:
  /// **'Koinu API Setup Pending'**
  String get koinuStatusPending;

  /// No description provided for @koinuPreviewAction.
  ///
  /// In en, this message translates to:
  /// **'Preview Koinu Export Payload'**
  String get koinuPreviewAction;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Profile & Settings'**
  String get profileTitle;

  /// No description provided for @editProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit Profile'**
  String get editProfile;

  /// No description provided for @sectionTravelSetup.
  ///
  /// In en, this message translates to:
  /// **'Travel Setup'**
  String get sectionTravelSetup;

  /// No description provided for @sectionPreferences.
  ///
  /// In en, this message translates to:
  /// **'Preferences'**
  String get sectionPreferences;

  /// No description provided for @sectionOfflineTools.
  ///
  /// In en, this message translates to:
  /// **'Offline & Location Tools'**
  String get sectionOfflineTools;

  /// No description provided for @sectionAccount.
  ///
  /// In en, this message translates to:
  /// **'Account & About'**
  String get sectionAccount;

  /// No description provided for @homeRegionLabel.
  ///
  /// In en, this message translates to:
  /// **'Home Region & Currency'**
  String get homeRegionLabel;

  /// No description provided for @darkModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Dark Mode'**
  String get darkModeLabel;

  /// No description provided for @voiceSettingsLabel.
  ///
  /// In en, this message translates to:
  /// **'AI Voice Buddy (ID & EN)'**
  String get voiceSettingsLabel;

  /// No description provided for @offlinePacksLabel.
  ///
  /// In en, this message translates to:
  /// **'Offline Rule Packs'**
  String get offlinePacksLabel;

  /// No description provided for @gpsToolsLabel.
  ///
  /// In en, this message translates to:
  /// **'GPS & Active Location'**
  String get gpsToolsLabel;

  /// No description provided for @savedStaysLabel.
  ///
  /// In en, this message translates to:
  /// **'Saved Stays'**
  String get savedStaysLabel;

  /// No description provided for @aboutNitikara.
  ///
  /// In en, this message translates to:
  /// **'About Nitikara'**
  String get aboutNitikara;

  /// No description provided for @signOut.
  ///
  /// In en, this message translates to:
  /// **'Sign Out'**
  String get signOut;

  /// No description provided for @confirmSignOutTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign Out of Nitikara?'**
  String get confirmSignOutTitle;

  /// No description provided for @confirmSignOutBody.
  ///
  /// In en, this message translates to:
  /// **'Your offline cache stays safe, and you can sign back in anytime to sync your trips.'**
  String get confirmSignOutBody;

  /// No description provided for @confirmDownloadPackTitle.
  ///
  /// In en, this message translates to:
  /// **'Download {code} Offline Pack?'**
  String confirmDownloadPackTitle(String code);

  /// No description provided for @confirmDownloadPackBody.
  ///
  /// In en, this message translates to:
  /// **'Save verified unwritten local rules for {code} to SQLite so they work offline.'**
  String confirmDownloadPackBody(String code);

  /// No description provided for @packSavedSuccess.
  ///
  /// In en, this message translates to:
  /// **'{code} rules pack saved to offline SQLite cache.'**
  String packSavedSuccess(String code);

  /// No description provided for @packDownloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Failed to download rules pack. Please check your connection.'**
  String get packDownloadFailed;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'id'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'id':
      return AppLocalizationsId();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
