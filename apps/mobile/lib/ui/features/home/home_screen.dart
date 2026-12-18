import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:maplibre/maplibre.dart';

import '../../../app/theme/app_colors.dart';
import '../../../domain/models/trip_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/geo_rule_alert_banner.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../core/widgets/stay_grid_card.dart';
import '../../core/widgets/travel_map.dart';
import 'widgets/discovery_section.dart';
import 'widgets/price_range_sheet.dart';
import 'widgets/where_to_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.appState,
    this.renderMapTiles = true,
  });

  final NitikaraAppState appState;
  final bool renderMapTiles;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final PageController _mapCarouselCtrl = PageController(
    viewportFraction: 0.88,
  );
  final ScrollController _feedScrollCtrl = ScrollController();
  String? _selectedMapStayId;
  int _activeCategory = 0; // 0 = Stays, 1 = Attractions, 2 = Flights, 3 = Itinerary

  @override
  void initState() {
    super.initState();
    _feedScrollCtrl.addListener(_onFeedScroll);
  }

  void _onFeedScroll() {
    if (!_feedScrollCtrl.hasClients) return;
    final pos = _feedScrollCtrl.position;
    if (pos.pixels >= pos.maxScrollExtent - 240) {
      if (_activeCategory == 0 && widget.appState.hasMoreStays) {
        widget.appState.loadMoreStays();
      } else if (_activeCategory == 1 && widget.appState.hasMoreActivities) {
        widget.appState.loadMoreActivities();
      }
    }
  }

  @override
  void dispose() {
    _feedScrollCtrl.removeListener(_onFeedScroll);
    _feedScrollCtrl.dispose();
    _mapCarouselCtrl.dispose();
    super.dispose();
  }

  String _firstName(String fullName) {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'Traveler';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  void _selectCategory(int index) {
    setState(() => _activeCategory = index);
    if (index == 1) {
      // Lazy-load attractions ONLY when user visits Attractions tab & not yet loaded
      widget.appState.ensureActivitiesLoaded();
    }
  }

  Future<void> _toggleTravelMode() async {
    final l10n = AppLocalizations.of(context);
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final nextMode = widget.appState.isTravelMode ? 'planning' : 'travel';
    final confirmed = await AppDialogs.confirm(
      context,
      title: nextMode == 'travel'
          ? l10n.switchToTravelMode
          : l10n.switchToPlanningMode,
      body: nextMode == 'travel'
          ? (isEn
              ? 'Switch Explore into active Travel Mode with live itinerary cues, quick AI meal/spontaneous tips, and boarding pass shortcuts?'
              : 'Aktifkan Mode Travel untuk melihat panduan langsung jadwal hari ini, ide makan/hiburan spontan AI, dan akses cepat tiket?')
          : (isEn
              ? 'Return to Planning Mode to browse hotels, estimate budget, and edit your itinerary?'
              : 'Kembali ke Mode Rencana untuk membandingkan hotel, perkiraan budget, dan menyusun itinerary?'),
      assetPath: nextMode == 'travel'
          ? NitikaraAssets.companion3d
          : NitikaraAssets.itinerary3d,
    );
    if (confirmed) {
      await widget.appState.setTravelMode(nextMode);
    }
  }

  void _askSpontaneousAi(String prompt) {
    context.go('/companion');
    widget.appState.askCompanion(prompt);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final state = widget.appState;
        final filtered = state.filteredStays;

        return Scaffold(
          backgroundColor: p.canvas,
          body: Stack(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOutCubic,
                switchOutCurve: Curves.easeIn,
                child: state.showExploreMap
                    ? _ExploreMapView(
                        key: const ValueKey('explore-map'),
                        appState: state,
                        stays: filtered,
                        renderMapTiles: widget.renderMapTiles,
                        selectedStayId: _selectedMapStayId,
                        carouselController: _mapCarouselCtrl,
                        onSelectStay: (stay, index) {
                          setState(() => _selectedMapStayId = stay.id);
                          if (_mapCarouselCtrl.hasClients) {
                            _mapCarouselCtrl.animateToPage(
                              index,
                              duration: const Duration(milliseconds: 260),
                              curve: Curves.easeOutCubic,
                            );
                          }
                        },
                        onOpenWhereTo: () => WhereToSheet.show(context, state),
                        onOpenPriceRange: () =>
                            PriceRangeSheet.show(context, state),
                      )
                    : _ExploreEditorialFeed(
                        key: const ValueKey('explore-feed'),
                        scrollController: _feedScrollCtrl,
                        appState: state,
                        activeCategory: _activeCategory,
                        onSelectCategory: _selectCategory,
                        onToggleTravelMode: _toggleTravelMode,
                        onAskSpontaneousAi: _askSpontaneousAi,
                        firstName: _firstName(state.profile.fullName),
                        onOpenWhereTo: () => WhereToSheet.show(context, state),
                        onOpenPriceRange: () =>
                            PriceRangeSheet.show(context, state),
                      ),
              ),

              // Floating Airbnb-style centered Map / List Toggle Pill
              if (_activeCategory == 0 || state.showExploreMap)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 14,
                  child: Center(
                    child: Material(
                      color: AppColors.inkPrimary,
                      borderRadius: BorderRadius.circular(999),
                      elevation: 6,
                      shadowColor: Colors.black.withValues(alpha: 0.25),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: () => state.toggleExploreMap(),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                state.showExploreMap
                                    ? l10n.listView
                                    : l10n.mapView,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Icon(
                                state.showExploreMap
                                    ? Icons.format_list_bulleted_rounded
                                    : Icons.map_outlined,
                                size: 18,
                                color: Colors.white,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ExploreEditorialFeed extends StatelessWidget {
  const _ExploreEditorialFeed({
    super.key,
    required this.scrollController,
    required this.appState,
    required this.activeCategory,
    required this.onSelectCategory,
    required this.onToggleTravelMode,
    required this.onAskSpontaneousAi,
    required this.firstName,
    required this.onOpenWhereTo,
    required this.onOpenPriceRange,
  });

  final ScrollController scrollController;
  final NitikaraAppState appState;
  final int activeCategory;
  final ValueChanged<int> onSelectCategory;
  final VoidCallback onToggleTravelMode;
  final ValueChanged<String> onAskSpontaneousAi;
  final String firstName;
  final VoidCallback onOpenWhereTo;
  final VoidCallback onOpenPriceRange;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final rules = appState.rulesCheck;
    final rate = appState.liveRate;
    final anchor = appState.primaryStay;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: RefreshIndicator(
      color: p.coral,
      onRefresh: () async {
        await appState.refreshDestinationContext(forceRefresh: true);
        if (activeCategory == 1) {
          await appState.ensureActivitiesLoaded(forceRefresh: true);
        }
      },
      child: ListView(
        controller: scrollController,
        padding: EdgeInsets.zero,
        children: [
          // Editorial Hero Header
          SizedBox(
            height: 238,
            child: Stack(
              fit: StackFit.expand,
              children: [
                EditorialPhoto(
                  imageUrl: EditorialDestinations.photoForCity(
                    rules.detectedCity,
                  ),
                  fallbackLabel: rules.detectedCity,
                ),
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.48),
                        Colors.black.withValues(alpha: 0.25),
                        Colors.black.withValues(alpha: 0.85),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(999),
                                  onTap: onOpenWhereTo,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 8,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.48),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          appState.isUsingDeviceGps
                                              ? Icons.gps_fixed_rounded
                                              : Icons.location_on_outlined,
                                          size: 14,
                                          color: AppColors.coralAccent,
                                        ),
                                        const SizedBox(width: 5),
                                        Flexible(
                                          child: Text(
                                            '${rules.detectedCity}, ${rules.detectedCountryCode}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 2),
                                        const Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            // Travel Mode / Planning Mode Quick Toggle Pill
                            InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: onToggleTravelMode,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: appState.isTravelMode
                                      ? AppColors.coralAccent
                                      : Colors.black.withValues(alpha: 0.48),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      appState.isTravelMode
                                          ? Icons.explore_rounded
                                          : Icons.edit_calendar_outlined,
                                      size: 13,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      appState.isTravelMode
                                          ? l10n.modeTravel
                                          : l10n.modePlanning,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => context.go('/wallet'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.48),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  rate.rate <= 0
                                      ? rate.base
                                      : '${rate.base} ${rate.rate >= 100 ? rate.rate.toStringAsFixed(0) : rate.rate.toStringAsFixed(1)}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    fontFeatures: [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          l10n.readyExploreCity(rules.detectedCity, firstName),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context)
                              .textTheme
                              .displaySmall
                              ?.copyWith(color: Colors.white, fontSize: 24),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                anchor != null
                                    ? 'Stay Anchor: ${anchor.name}'
                                    : appState.isUsingDeviceGps
                                        ? 'GPS · ${rules.detectedCity}'
                                        : '${rules.detectedCity} · ${appState.activeTrip.title}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.88),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (appState.isLoadingContext) ...[
                  LiveLoadingPill(
                    label: isEn
                        ? 'Updating destination context & live stays...'
                        : 'Memperbarui destinasi, aturan lokal, dan penginapan...',
                  ),
                  const SizedBox(height: 12),
                ],

                // Airbnb-style Search Pill
                Material(
                  color: p.subtle,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: onOpenWhereTo,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                      decoration: BoxDecoration(
                        color: p.subtle,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.hairline),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: p.textPrimary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  appState.stayQuery.trim().isNotEmpty
                                      ? appState.stayQuery
                                      : l10n.whereNext,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleSmall
                                      ?.copyWith(fontSize: 14),
                                ),
                                Text(
                                  '${rules.detectedCity} · ${l10n.searchStayOrArea}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Tooltip(
                            message: l10n.priceRange,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: onOpenPriceRange,
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: p.ink,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.tune_rounded,
                                  size: 17,
                                  color: p.onInk,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Travel Mode Live Companion Hub OR Planning Mode Trip Starter Card
                if (appState.isTravelMode)
                  _TravelModeCompanionHub(
                    appState: appState,
                    onAskSpontaneousAi: onAskSpontaneousAi,
                    onSwitchMode: onToggleTravelMode,
                  )
                else
                  _PlanningStarterBanner(
                    appState: appState,
                    onOpenTripSetup: () => context.push('/trip-setup'),
                    onActivateTravelMode: onToggleTravelMode,
                  ),
                const SizedBox(height: 14),

                // Geo-triggered Local Rules Banner
                if (rules.isOutsideHome && rules.rules.isNotEmpty) ...[
                  GeoRuleAlertBanner(
                    rulesCheck: rules,
                    onTap: () => context.push('/rules'),
                  ),
                  const SizedBox(height: 16),
                ] else ...[
                  _QuietSafeZoneBanner(
                    label: l10n.safeHomeZone(rules.detectedCity),
                    onOpenRules: () => context.push('/rules'),
                  ),
                  const SizedBox(height: 16),
                ],

                // 4 Airbnb-style Category Tabs with Cute 3D Miniature Icons
                _Category3dStrip(
                  activeIndex: activeCategory,
                  onSelect: onSelectCategory,
                ),
                const SizedBox(height: 16),

                // Tab Content
                if (activeCategory == 0)
                  _StaysFeedSection(
                    appState: appState,
                    onOpenPriceRange: onOpenPriceRange,
                  )
                else if (activeCategory == 1)
                  _AttractionsFeedSection(appState: appState)
                else if (activeCategory == 2)
                  _FlightsQuickSection(appState: appState)
                else
                  _ItineraryQuickSection(appState: appState),

                const SizedBox(height: 92),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _TravelModeCompanionHub extends StatelessWidget {
  const _TravelModeCompanionHub({
    required this.appState,
    required this.onAskSpontaneousAi,
    required this.onSwitchMode,
  });

  final NitikaraAppState appState;
  final ValueChanged<String> onAskSpontaneousAi;
  final VoidCallback onSwitchMode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final nextStop = appState.itinerary.where((i) => !i.isCompleted).firstOrNull;
    final city = appState.rulesCheck.detectedCity;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.subtle,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.coral.withValues(alpha: 0.45), width: 1.4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Cute3dAsset(
                assetPath: NitikaraAssets.companion3d,
                size: 48,
                borderRadius: 14,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.travelModeActiveBanner,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: p.coral,
                          ),
                    ),
                    Text(
                      l10n.travelModeHint,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: l10n.myTicketsTab,
                onPressed: () => context.push('/flights?tab=tickets'),
                icon: const Icon(Icons.confirmation_number_outlined),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (nextStop != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.elevated,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.hairline),
              ),
              child: Row(
                children: [
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    onPressed: () => appState.toggleItineraryDone(nextStop.id),
                    icon: const Icon(Icons.radio_button_unchecked_rounded),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${l10n.nowAndNext} · Day ${nextStop.dayNumber} ${nextStop.startTime}',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: p.coral,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        Text(
                          nextStop.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/transit'),
                    child: Text(l10n.routeAction),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 10),
          // Spontaneous AI Buddy Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _SpontaneousChip(
                  icon: Icons.ramen_dining_outlined,
                  label: l10n.spontaneousHungry,
                  onTap: () => onAskSpontaneousAi(
                    isEn
                        ? 'I am hungry right now in $city. Give me 3 great local food picks near my location that fit my daily budget!'
                        : 'Aku lagi lapar banget nih di $city. Kasih 3 rekomendasi makan enak dekat posisiku yang ramah sama budget harianku!',
                  ),
                ),
                const SizedBox(width: 8),
                _SpontaneousChip(
                  icon: Icons.celebration_outlined,
                  label: l10n.spontaneousFun,
                  onTap: () => onAskSpontaneousAi(
                    isEn
                        ? 'I have free time right now in $city and want spontaneous fun or a cozy hangout nearby. What should I do?'
                        : 'Lagi santai nih di $city, pengen hiburan spontan atau tempat nongkrong seru dekat sini. Ada ide?',
                  ),
                ),
                const SizedBox(width: 8),
                _SpontaneousChip(
                  icon: Icons.home_outlined,
                  label: l10n.spontaneousBackToStay,
                  onTap: () => context.go('/transit'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SpontaneousChip extends StatelessWidget {
  const _SpontaneousChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.elevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(color: p.hairline),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 15, color: p.coral),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: p.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlanningStarterBanner extends StatelessWidget {
  const _PlanningStarterBanner({
    required this.appState,
    required this.onOpenTripSetup,
    required this.onActivateTravelMode,
  });

  final NitikaraAppState appState;
  final VoidCallback onOpenTripSetup;
  final VoidCallback onActivateTravelMode;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final hasAnyPlan = appState.itinerary.isNotEmpty ||
        appState.bookings.isNotEmpty ||
        appState.primaryStay != null;

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: p.subtle,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: p.hairline),
      ),
      child: Row(
        children: [
          const Cute3dAsset(
            assetPath: NitikaraAssets.itinerary3d,
            size: 54,
            borderRadius: 15,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasAnyPlan ? appState.activeTrip.title : l10n.tripSetupTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 3),
                Text(
                  hasAnyPlan
                      ? '${appState.itinerary.length} ${isEn ? 'stops' : 'agenda'} · ${appState.bookings.length} ${isEn ? 'tickets/hotels' : 'tiket/hotel'}'
                      : (isEn
                          ? 'Upload itinerary & tickets, or build with AI.'
                          : 'Upload itinerary & tiket, atau susun lewat AI.'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
            ),
            onPressed: onOpenTripSetup,
            child: Text(isEn ? 'Plan' : 'Atur'),
          ),
        ],
      ),
    );
  }
}

class _Category3dStrip extends StatelessWidget {
  const _Category3dStrip({
    required this.activeIndex,
    required this.onSelect,
  });

  final int activeIndex;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final tabs = [
      (asset: NitikaraAssets.stay3d, label: isEn ? 'Stays' : 'Hotel'),
      (asset: NitikaraAssets.explore3d, label: isEn ? 'Attractions' : 'Atraksi'),
      (asset: NitikaraAssets.flight3d, label: l10n.flightsTitle),
      (asset: NitikaraAssets.itinerary3d, label: isEn ? 'Itinerary' : 'Jadwal'),
    ];

    return Row(
      children: List.generate(tabs.length, (i) {
        final tab = tabs[i];
        final active = i == activeIndex;
        return Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: i < tabs.length - 1 ? 8 : 0),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => onSelect(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                decoration: BoxDecoration(
                  color: active ? p.coralSoft : p.subtle,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: active ? p.coral : p.hairline,
                    width: active ? 1.5 : 1,
                  ),
                ),
                child: Column(
                  children: [
                    Cute3dAsset(
                      assetPath: tab.asset,
                      size: 38,
                      borderRadius: 11,
                      padding: 2,
                      showBorder: false,
                    ),
                    const SizedBox(height: 6),
                    Text(
                      tab.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontSize: 11,
                            color: active ? p.coral : p.textPrimary,
                            fontWeight:
                                active ? FontWeight.w700 : FontWeight.w600,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _StaysFeedSection extends StatelessWidget {
  const _StaysFeedSection({
    required this.appState,
    required this.onOpenPriceRange,
  });

  final NitikaraAppState appState;
  final VoidCallback onOpenPriceRange;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final anchor = appState.primaryStay;
    final visible = appState.visibleStays;
    final totalFiltered = appState.filteredStays.length;
    final hasActiveFilter = appState.stayQuery.trim().isNotEmpty ||
        appState.stayTypeFilter != 'all' ||
        appState.minPriceLocal != null ||
        appState.maxPriceLocal != null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _FilterStrip(
          appState: appState,
          onOpenPriceRange: onOpenPriceRange,
          onOpenRules: () => context.push('/rules'),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text(
                anchor == null ? l10n.bestStaysTitle : l10n.staysNearAnchor,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            if (hasActiveFilter)
              SizedBox(
                height: 44,
                child: TextButton(
                  onPressed: () => appState.setStaySearchFilters(
                    query: '',
                    stayType: 'all',
                    resetPrices: true,
                  ),
                  child: Text(l10n.resetFilter),
                ),
              )
            else
              Text(
                l10n.optionsCount(totalFiltered),
                style: Theme.of(context).textTheme.labelMedium,
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (appState.isAuthenticated) ...[
          HotelRateButton(appState: appState),
          const SizedBox(height: 12),
        ],
        if (appState.isLoadingContext && appState.stays.isEmpty) ...[
          const ShimmerBox(height: 220, borderRadius: 20),
          const SizedBox(height: 14),
          const ShimmerBox(height: 220, borderRadius: 20),
        ] else if (visible.isEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: p.subtle,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.hairline),
            ),
            child: Column(
              children: [
                const Cute3dAsset(
                  assetPath: NitikaraAssets.stay3d,
                  size: 62,
                  borderRadius: 16,
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.noStaysFound,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.noStaysHint,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                OutlinedButton(
                  onPressed: () => appState.setStaySearchFilters(
                    query: '',
                    stayType: 'all',
                    resetPrices: true,
                  ),
                  child: Text(l10n.showAllStays),
                ),
              ],
            ),
          ),
        ] else ...[
          ...List.generate(visible.length, (idx) {
            final stay = visible[idx];
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: StayGridCard(
                stay: stay,
                isSaved: appState.savedStayIds.contains(stay.id),
                isAnchor: appState.isStayAnchor(stay),
                onTap: () => context.push('/stay/${stay.id}', extra: stay),
                onToggleSave: () => appState.toggleFavoriteStay(stay.id),
              ),
            );
          }),
          if (appState.isLoadingMoreStays) ...[
            const ShimmerBox(height: 140, borderRadius: 20),
            const SizedBox(height: 12),
          ] else if (appState.hasMoreStays) ...[
            Center(
              child: OutlinedButton.icon(
                onPressed: appState.loadMoreStays,
                icon: const Icon(Icons.expand_more_rounded),
                label: Text(l10n.loadMore),
              ),
            ),
          ] else if (visible.length > 3) ...[
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  l10n.noMoreItems,
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
            ),
          ],
        ],
      ],
    );
  }
}

class _AttractionsFeedSection extends StatelessWidget {
  const _AttractionsFeedSection({required this.appState});

  final NitikaraAppState appState;

  String _dist(int? m) {
    if (m == null) return '';
    return m < 1000 ? '$m m' : '${(m / 1000).toStringAsFixed(1)} km';
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final items = appState.activities;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '${l10n.attractionsTitle} · ${appState.discoveryCity}',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: l10n.refresh,
              onPressed: () =>
                  appState.ensureActivitiesLoaded(forceRefresh: true),
              icon: const Icon(Icons.refresh_rounded, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (appState.isLoadingActivities) ...[
          LiveLoadingPill(label: l10n.loading),
          const SizedBox(height: 12),
          const ShimmerBox(height: 92, borderRadius: 18),
          const SizedBox(height: 10),
          const ShimmerBox(height: 92, borderRadius: 18),
        ] else if (appState.activitiesError != null) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: p.dangerBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  appState.activitiesError!,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: p.dangerFg),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () =>
                      appState.ensureActivitiesLoaded(forceRefresh: true),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          ),
        ] else if (items.isEmpty) ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: p.subtle,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.hairline),
            ),
            child: Column(
              children: [
                const Cute3dAsset(
                  assetPath: NitikaraAssets.explore3d,
                  size: 62,
                  borderRadius: 16,
                ),
                const SizedBox(height: 10),
                Text(
                  l10n.noAttractionsFound,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ] else ...[
          ...items.map(
            (act) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Material(
                color: p.elevated,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: p.hairline),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: () => showNearbyActivity(context, appState, act),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: p.coralSoft,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.local_activity_outlined,
                            color: p.coral,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                act.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 3),
                              Text(
                                [
                                  act.category.toUpperCase(),
                                  if (act.distanceMeters != null)
                                    _dist(act.distanceMeters),
                                  if (act.price != null)
                                    act.price == 0
                                        ? 'Free'
                                        : '${NumberFormat('#,##0').format(act.price!.round())} ${act.currency}',
                                ].join(' · '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        if (act.lat != null && act.lng != null)
                          IconButton(
                            tooltip: l10n.routeAction,
                            onPressed: () {
                              appState.queueTransitDestination(
                                name: act.title,
                                lat: act.lat!,
                                lng: act.lng!,
                              );
                              context.go('/transit');
                            },
                            icon: Icon(Icons.directions_outlined, color: p.coral),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (appState.isLoadingMoreActivities)
            const ShimmerBox(height: 82, borderRadius: 18)
          else if (appState.hasMoreActivities)
            Center(
              child: OutlinedButton.icon(
                onPressed: appState.loadMoreActivities,
                icon: const Icon(Icons.expand_more_rounded),
                label: Text(l10n.loadMore),
              ),
            ),
        ],
      ],
    );
  }
}

class _FlightsQuickSection extends StatelessWidget {
  const _FlightsQuickSection({required this.appState});

  final NitikaraAppState appState;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final flightTickets = appState.flightBookings;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppColors.inkPrimary,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Cute3dAsset(
                    assetPath: NitikaraAssets.flight3d,
                    size: 56,
                    borderRadius: 16,
                    showBorder: false,
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isEn
                              ? 'Flights to ${appState.discoveryCity}'
                              : 'Penerbangan ke ${appState.discoveryCity}',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(color: Colors.white),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          isEn
                              ? 'Compare schedules, swap airports, or store your boarding passes.'
                              : 'Cari jadwal penerbangan, tukar bandara, atau simpan boarding pass kamu.',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.78),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton.icon(
                    onPressed: () => context.push('/flights'),
                    icon: const Icon(Icons.search_rounded, size: 18),
                    label: Text(l10n.flightsSearchTab),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: BorderSide(
                        color: Colors.white.withValues(alpha: 0.35),
                      ),
                    ),
                    onPressed: () => context.push('/flights?tab=tickets'),
                    icon: const Icon(
                      Icons.confirmation_number_outlined,
                      size: 18,
                    ),
                    label: Text(
                      '${l10n.myTicketsTab} (${flightTickets.length})',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (flightTickets.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            l10n.myTicketsTab,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          ...flightTickets.take(2).map(
                (t) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.elevated,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.hairline),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.confirmation_number_outlined, color: p.coral),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t.title,
                                style: Theme.of(context).textTheme.titleSmall),
                            if (t.confirmationCode != null ||
                                t.departureTime != null)
                              Text(
                                [
                                  if (t.confirmationCode != null)
                                    'PNR ${t.confirmationCode}',
                                  if (t.departureTime != null) t.departureTime!,
                                ].join(' · '),
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ],
    );
  }
}

class _ItineraryQuickSection extends StatelessWidget {
  const _ItineraryQuickSection({required this.appState});

  final NitikaraAppState appState;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final items = appState.itinerary;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                l10n.itineraryTitle,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            TextButton.icon(
              onPressed: () => context.push('/trip-setup'),
              icon: const Icon(Icons.upload_file_rounded, size: 17),
              label: Text(isEn ? 'Import / AI' : 'Import / AI'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (items.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: p.subtle,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.hairline),
            ),
            child: Column(
              children: [
                const Cute3dAsset(
                  assetPath: NitikaraAssets.itinerary3d,
                  size: 64,
                  borderRadius: 18,
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.noItineraryYet,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.tripSetupSubtitle,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: () => context.push('/trip-setup'),
                  child: Text(l10n.tripSetupTitle),
                ),
              ],
            ),
          )
        else
          ...items.map((item) => Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: p.elevated,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.hairline),
                ),
                child: Row(
                  children: [
                    Checkbox(
                      value: item.isCompleted,
                      activeColor: p.coral,
                      onChanged: (_) => appState.toggleItineraryDone(item.id),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Day ${item.dayNumber} · ${item.startTime} · ${item.category.toUpperCase()}',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: p.coral,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                          Text(
                            item.title,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  decoration: item.isCompleted
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                          ),
                          if (item.locationName != null)
                            Text(
                              item.locationName!,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: l10n.delete,
                      onPressed: () async {
                        final ok = await AppDialogs.confirm(
                          context,
                          title: l10n.delete,
                          body: isEn
                              ? 'Remove "${item.title}" from your itinerary?'
                              : 'Hapus "${item.title}" dari jadwal itinerary?',
                          confirmLabel: l10n.delete,
                          destructive: true,
                        );
                        if (ok) await appState.deleteItineraryItem(item.id);
                      },
                      icon: Icon(
                        Icons.delete_outline_rounded,
                        size: 19,
                        color: p.textMuted,
                      ),
                    ),
                  ],
                ),
              )),
      ],
    );
  }
}

class _FilterStrip extends StatelessWidget {
  const _FilterStrip({
    required this.appState,
    required this.onOpenPriceRange,
    required this.onOpenRules,
  });

  final NitikaraAppState appState;
  final VoidCallback onOpenPriceRange;
  final VoidCallback onOpenRules;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final priceActive =
        appState.minPriceLocal != null || appState.maxPriceLocal != null;
    final types = [
      (id: 'all', label: l10n.all),
      (id: 'homestay', label: 'Homestay'),
      (id: 'hostel', label: 'Hostel'),
      (id: 'hotel', label: 'Hotel'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ...types.map((t) {
            final selected = appState.stayTypeFilter == t.id;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: _PillFilter(
                label: t.label,
                selected: selected,
                onTap: () => appState.setStaySearchFilters(stayType: t.id),
              ),
            );
          }),
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _PillFilter(
              label: priceActive ? l10n.priceActive : l10n.priceRange,
              icon: Icons.tune_rounded,
              selected: priceActive,
              onTap: onOpenPriceRange,
            ),
          ),
          _PillFilter(
            label: l10n.toolRules,
            icon: Icons.gpp_maybe_outlined,
            selected: false,
            onTap: onOpenRules,
          ),
        ],
      ),
    );
  }
}

class _PillFilter extends StatelessWidget {
  const _PillFilter({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Material(
        color: selected ? p.ink : p.subtle,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: selected ? p.ink : p.hairline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 15,
                    color: selected ? p.onInk : p.textPrimary,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? p.onInk : p.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuietSafeZoneBanner extends StatelessWidget {
  const _QuietSafeZoneBanner({
    required this.label,
    required this.onOpenRules,
  });

  final String label;
  final VoidCallback onOpenRules;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.mintBg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onOpenRules,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: p.isDark
                  ? p.mintFg.withValues(alpha: 0.3)
                  : const Color(0xFFCDE9DD),
            ),
          ),
          child: Row(
            children: [
              Icon(Icons.verified_user_outlined, color: p.mintFg, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: p.mintFg,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: p.mintFg),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExploreMapView extends StatelessWidget {
  const _ExploreMapView({
    super.key,
    required this.appState,
    required this.stays,
    required this.renderMapTiles,
    required this.selectedStayId,
    required this.carouselController,
    required this.onSelectStay,
    required this.onOpenWhereTo,
    required this.onOpenPriceRange,
  });

  final NitikaraAppState appState;
  final List<BudgetStay> stays;
  final bool renderMapTiles;
  final String? selectedStayId;
  final PageController carouselController;
  final void Function(BudgetStay stay, int index) onSelectStay;
  final VoidCallback onOpenWhereTo;
  final VoidCallback onOpenPriceRange;

  static const _previewHeight = 208.0;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final anchor = appState.primaryStay;
    final center = Geographic(
      lat: anchor?.lat ?? appState.currentLat,
      lon: anchor?.lng ?? appState.currentLng,
    );
    final stayById = {for (var i = 0; i < stays.length; i++) stays[i].id: (stays[i], i)};
    final pins = stays
        .map<HotelMapPin>(
          (s) => (
            id: s.id,
            location: Geographic(lat: s.lat, lon: s.lng),
            label: s.nightlyPriceLocal != null
                ? '${NumberFormat('#,##0').format(s.nightlyPriceLocal!.round())} ${s.currencyLocal}'
                : s.name,
          ),
        )
        .toList();

    return Stack(
      children: [
        Positioned.fill(
          child: TravelMap(
            enabled: renderMapTiles,
            exploreControls: true,
            camera: CameraUpdate.position(center: center, zoom: 13.5),
            recenterCamera: CameraUpdate.position(center: center, zoom: 13.5),
            hotelPins: pins,
            attributionBottom: stays.isEmpty ? 72 : _previewHeight + 80,
            onHotelTap: (id) {
              if (stayById[id] case (final stay, final index)) {
                onSelectStay(stay, index);
              }
            },
            layers: [
              MarkerLayer(
                id: 'explore-anchor',
                points: [Feature(geometry: Point(center))],
                icon: MarkerIcon.iconData(
                  Icons.push_pin_rounded,
                  color: p.coral,
                  size: 34,
                ),
                textFont: const .literal(['Noto Sans Regular']),
                textField:
                    .literal(anchor?.name ?? appState.rulesCheck.detectedCity),
                textOffset: const .literal(Offset(0, 1.8)),
              ),
            ],
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Material(
                color: p.elevated,
                borderRadius: BorderRadius.circular(999),
                elevation: 3,
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: onOpenWhereTo,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.search_rounded,
                          size: 19,
                          color: p.textPrimary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            '${appState.rulesCheck.detectedCity} · ${l10n.optionsCount(stays.length)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          tooltip: l10n.priceRange,
                          onPressed: onOpenPriceRange,
                          icon: const Icon(Icons.tune_rounded, size: 18),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (stays.isNotEmpty)
          Positioned(
            left: 0,
            right: 0,
            bottom: 72,
            height: _previewHeight,
            child: PageView.builder(
              controller: carouselController,
              itemCount: stays.length,
              itemBuilder: (context, idx) {
                final stay = stays[idx];
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: StayGridCard(
                    stay: stay,
                    compact: true,
                    isSaved: appState.savedStayIds.contains(stay.id),
                    isAnchor: appState.isStayAnchor(stay),
                    onTap: () => context.push('/stay/${stay.id}', extra: stay),
                    onToggleSave: () => appState.toggleFavoriteStay(stay.id),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
