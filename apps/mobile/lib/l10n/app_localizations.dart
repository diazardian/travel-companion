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

  /// No description provided for @onboardingTitlePrefix.
  ///
  /// In en, this message translates to:
  /// **'Enjoy your trip with '**
  String get onboardingTitlePrefix;

  /// No description provided for @onboardingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Navigate unfamiliar trains, unlock curated local rules, and protect your travel budget from your homestay.'**
  String get onboardingSubtitle;

  /// No description provided for @getStarted.
  ///
  /// In en, this message translates to:
  /// **'Plan My Trip'**
  String get getStarted;

  /// No description provided for @currentLocation.
  ///
  /// In en, this message translates to:
  /// **'Current location'**
  String get currentLocation;

  /// No description provided for @quickToolsTitle.
  ///
  /// In en, this message translates to:
  /// **'Travel essentials'**
  String get quickToolsTitle;

  /// No description provided for @bestStaysTitle.
  ///
  /// In en, this message translates to:
  /// **'Best stays & nearby'**
  String get bestStaysTitle;

  /// No description provided for @toolPass.
  ///
  /// In en, this message translates to:
  /// **'Transit Pass'**
  String get toolPass;

  /// No description provided for @toolStays.
  ///
  /// In en, this message translates to:
  /// **'Budget Stay'**
  String get toolStays;

  /// No description provided for @toolRules.
  ///
  /// In en, this message translates to:
  /// **'Local Rules'**
  String get toolRules;

  /// No description provided for @toolRail.
  ///
  /// In en, this message translates to:
  /// **'JR & Rail'**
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

  /// No description provided for @setAsStayAnchor.
  ///
  /// In en, this message translates to:
  /// **'Set as Stay Anchor'**
  String get setAsStayAnchor;

  /// No description provided for @askCompanionAi.
  ///
  /// In en, this message translates to:
  /// **'Ask Nitikara AI'**
  String get askCompanionAi;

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

  /// No description provided for @walletTitle.
  ///
  /// In en, this message translates to:
  /// **'Live Kurs & Budget'**
  String get walletTitle;

  /// No description provided for @companionTitle.
  ///
  /// In en, this message translates to:
  /// **'Nitikara Companion'**
  String get companionTitle;

  /// No description provided for @transitTitle.
  ///
  /// In en, this message translates to:
  /// **'Transit Decoder'**
  String get transitTitle;

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Traveler Profile'**
  String get profileTitle;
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
