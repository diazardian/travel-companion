import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:maplibre/maplibre.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_colors.dart';
import '../../../domain/models/trip_models.dart';
import '../../../domain/models/discovery_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';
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
  String? _selectedMapStayId;

  @override
  void dispose() {
    _mapCarouselCtrl.dispose();
    super.dispose();
  }

  String _firstName(String fullName) {
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) return 'Traveler';
    return trimmed.split(RegExp(r'\s+')).first;
  }

  String _formatNumber(double value) =>
      NumberFormat('#,##0', 'en_US').format(value.round());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final state = widget.appState;
        final filtered = state.filteredStays;
        final hasActiveFilter =
            state.stayQuery.trim().isNotEmpty ||
            state.stayTypeFilter != 'all' ||
            state.minPriceLocal != null ||
            state.maxPriceLocal != null;

        return Scaffold(
          backgroundColor: AppColors.canvas,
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
                        appState: state,
                        filteredStays: filtered,
                        hasActiveFilter: hasActiveFilter,
                        firstName: _firstName(state.profile.fullName),
                        rulesTitle: l10n.unwrittenRulesTitle,
                        bestStaysTitle: l10n.bestStaysTitle,
                        formatNumber: _formatNumber,
                        onOpenWhereTo: () => WhereToSheet.show(context, state),
                        onOpenPriceRange: () =>
                            PriceRangeSheet.show(context, state),
                      ),
              ),

              // Floating Airbnb-style centered Map / List Toggle Pill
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
                              state.showExploreMap ? 'Daftar' : 'Peta',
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
    required this.appState,
    required this.filteredStays,
    required this.hasActiveFilter,
    required this.firstName,
    required this.rulesTitle,
    required this.bestStaysTitle,
    required this.formatNumber,
    required this.onOpenWhereTo,
    required this.onOpenPriceRange,
  });

  final NitikaraAppState appState;
  final List<BudgetStay> filteredStays;
  final bool hasActiveFilter;
  final String firstName;
  final String rulesTitle;
  final String bestStaysTitle;
  final String Function(double) formatNumber;
  final VoidCallback onOpenWhereTo;
  final VoidCallback onOpenPriceRange;

  @override
  Widget build(BuildContext context) {
    final rules = appState.rulesCheck;
    final rate = appState.liveRate;
    final anchor = appState.primaryStay;

    return RefreshIndicator(
      color: AppColors.inkPrimary,
      onRefresh: appState.refreshDestinationContext,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          // Editorial Hero Header
          SizedBox(
            height: 236,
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
                        Colors.black.withValues(alpha: 0.42),
                        Colors.black.withValues(alpha: 0.25),
                        Colors.black.withValues(alpha: 0.82),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: onOpenWhereTo,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        appState.isUsingDeviceGps
                                            ? Icons.gps_fixed_rounded
                                            : Icons.location_on_outlined,
                                        size: 15,
                                        color: AppColors.coralAccent,
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          '${rules.detectedCity}, ${rules.detectedCountryCode}',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 18,
                                        color: Colors.white,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Tooltip(
                              message: 'Perbarui GPS Real-Time',
                              child: InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: () async {
                                  final messenger = ScaffoldMessenger.of(
                                    context,
                                  );
                                  final ok = await appState.syncDeviceGps();
                                  if (!ok && context.mounted) {
                                    messenger.showSnackBar(
                                      const SnackBar(
                                        content: Text(
                                          'Izin GPS belum aktif atau sinyal lokasi tidak tersedia.',
                                        ),
                                      ),
                                    );
                                  }
                                },
                                child: Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.my_location_rounded,
                                    size: 17,
                                    color: appState.isUsingDeviceGps
                                        ? AppColors.mintBg
                                        : Colors.white,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => context.go('/wallet'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.45),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  rate.base == appState.profile.homeCurrency
                                      ? '${appState.profile.homeCurrency} · Asal'
                                      : rate.rate <= 0
                                      ? 'Kurs Offline'
                                      : '1 ${rate.base} = ${rate.rate.toStringAsFixed(0)} ${appState.profile.homeCurrency}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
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
                          'Siap jelajah ${rules.detectedCity}, $firstName?',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.displaySmall
                              ?.copyWith(color: Colors.white, fontSize: 25),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          anchor != null
                              ? 'Stay Anchor: ${anchor.name}'
                              : appState.isUsingDeviceGps
                              ? 'GPS Aktif · ${appState.currentLat.toStringAsFixed(4)}, ${appState.currentLng.toStringAsFixed(4)}'
                              : 'Pencarian area · ${rules.detectedCity} (${appState.currentLat.toStringAsFixed(4)}, ${appState.currentLng.toStringAsFixed(4)})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.88),
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Search Pill & Filter Strip
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Material(
                  color: AppColors.canvas,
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
                        color: AppColors.subtleSurface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: AppColors.hairline),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.search_rounded,
                            size: 20,
                            color: AppColors.inkPrimary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  appState.stayQuery.trim().isNotEmpty
                                      ? appState.stayQuery
                                      : 'Ke mana berikutnya?',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall
                                      ?.copyWith(fontSize: 14),
                                ),
                                Text(
                                  '${rules.detectedCity} · Cari homestay atau area',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Tooltip(
                            message: 'Filter Harga',
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: onOpenPriceRange,
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: const BoxDecoration(
                                  color: AppColors.inkPrimary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.tune_rounded,
                                  size: 17,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),

                // Filter Pills Row
                _FilterStrip(
                  appState: appState,
                  onOpenPriceRange: onOpenPriceRange,
                  onOpenRules: () => context.push('/rules'),
                ),
                const SizedBox(height: 14),

                // Unwritten Rules Geo-Detection Banner
                if (rules.isOutsideHome && rules.rules.isNotEmpty) ...[
                  GeoRuleAlertBanner(
                    rulesCheck: rules,
                    onTap: () => context.push('/rules'),
                  ),
                  const SizedBox(height: 16),
                ] else ...[
                  _QuietSafeZoneBanner(
                    city: rules.detectedCity,
                    onOpenRules: () => context.push('/rules'),
                  ),
                  const SizedBox(height: 16),
                ],

                if (appState.isAuthenticated)
                  DiscoverySection(appState: appState),

                // Stays Header
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        anchor == null
                            ? bestStaysTitle
                            : 'Penginapan sekitar anchor',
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
                          child: const Text('Reset filter'),
                        ),
                      )
                    else
                      Text(
                        '${filteredStays.length} opsi',
                        style: Theme.of(context).textTheme.labelMedium,
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                if (appState.isAuthenticated)
                  HotelRateButton(appState: appState),
                if (appState.hotelRateSearch != null &&
                    !appState.isBusy &&
                    appState.stays.every(
                      (stay) =>
                          stay.source != 'nuitee' ||
                          stay.nightlyPriceLocal == null,
                    ))
                  const Text('Tarif live belum tersedia untuk tanggal ini.'),
                if (appState.isBusy && appState.stays.isEmpty) ...[
                  const ShimmerBox(height: 220, borderRadius: 20),
                  const SizedBox(height: 14),
                  const ShimmerBox(height: 220, borderRadius: 20),
                ] else if (filteredStays.isEmpty) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.subtleSurface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.hairline),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.search_off_rounded,
                          size: 36,
                          color: AppColors.textMuted,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Belum ada penginapan yang cocok',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Coba ubah rentang harga, kategori, atau pilih destinasi kota lain.',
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
                          child: const Text('Tampilkan semua penginapan'),
                        ),
                      ],
                    ),
                  ),
                ] else
                  ...List.generate(filteredStays.length, (idx) {
                    final stay = filteredStays[idx];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: StaggeredEntrance(
                        index: idx,
                        child: StayGridCard(
                          stay: stay,
                          isSaved: appState.savedStayIds.contains(stay.id),
                          isAnchor: appState.isStayAnchor(stay),
                          onTap: () =>
                              context.push('/stay/${stay.id}', extra: stay),
                          onToggleSave: () =>
                              appState.toggleFavoriteStay(stay.id),
                        ),
                      ),
                    );
                  }),

                const SizedBox(height: 82),
              ],
            ),
          ),
        ],
      ),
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
    final priceActive =
        appState.minPriceLocal != null || appState.maxPriceLocal != null;
    final types = [
      (id: 'all', label: 'Semua'),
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
              label: priceActive ? 'Harga Aktif' : 'Rentang Harga',
              icon: Icons.tune_rounded,
              selected: priceActive,
              onTap: onOpenPriceRange,
            ),
          ),
          _PillFilter(
            label: 'Aturan Lokal',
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
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 44),
      child: Material(
        color: selected ? AppColors.inkPrimary : AppColors.subtleSurface,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? AppColors.inkPrimary : AppColors.hairline,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 15,
                    color: selected ? Colors.white : AppColors.inkPrimary,
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : AppColors.textPrimary,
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
  const _QuietSafeZoneBanner({required this.city, required this.onOpenRules});

  final String city;
  final VoidCallback onOpenRules;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.mintBg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onOpenRules,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFCDE9DD)),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.verified_user_outlined,
                color: AppColors.mintIcon,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Berada di wilayah asal ($city) · Aturan darurat tetap siap dibuka.',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.mintIcon,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.mintIcon,
              ),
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
    final centerLat = appState.discoveryLat;
    final centerLng = appState.discoveryLng;
    final anchor = appState.primaryStay;

    return Stack(
      children: [
        const SizedBox.expand(child: ColoredBox(color: AppColors.skyBg)),
        Positioned.fill(
          bottom: stays.isEmpty ? 0 : _previewHeight + 74,
          child: FutureBuilder<List<NearbyActivity>>(
            future:
                nuiteeExperiencesEnabled &&
                    renderMapTiles &&
                    appState.isAuthenticated
                ? appState.loadNearbyActivities()
                : null,
            builder: (context, snapshot) => _map(
              context,
              snapshot.connectionState == ConnectionState.done
                  ? snapshot.data ?? const []
                  : const [],
              centerLat,
              centerLng,
              anchor,
            ),
          ),
        ),

        // Floating top search/filter bar
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.canvas,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.hairline),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: onOpenWhereTo,
                      child: Row(
                        children: [
                          const Icon(
                            Icons.search_rounded,
                            size: 18,
                            color: AppColors.inkPrimary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${appState.discoveryCity} · ${stays.length} penginapan',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: onOpenPriceRange,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.subtleSurface,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Icon(
                        Icons.tune_rounded,
                        size: 16,
                        color: AppColors.inkPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        // Floating preview carousel above centered List button
        if (stays.isNotEmpty)
          Positioned(
            left: 0,
            right: 0,
            bottom: 74,
            child: SizedBox(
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
                      onTap: () =>
                          context.push('/stay/${stay.id}', extra: stay),
                      onToggleSave: () => appState.toggleFavoriteStay(stay.id),
                    ),
                  );
                },
              ),
            ),
          ),
      ],
    );
  }

  Widget _map(
    BuildContext context,
    List<NearbyActivity> activities,
    double centerLat,
    double centerLng,
    StayAnchor? anchor,
  ) {
    final mapStays = stays
        .where((stay) => !appState.isStayAnchor(stay))
        .toList();
    final mapActivities = activities
        .where((activity) => activity.lat != null && activity.lng != null)
        .toList();
    final selected = mapStays
        .where((stay) => stay.id == selectedStayId)
        .firstOrNull;
    final center = Geographic(lon: centerLng, lat: centerLat);
    final bottomInset = stays.isEmpty ? 66.0 : 18.0;
    final points = {
      center,
      for (final stay in mapStays) Geographic(lon: stay.lng, lat: stay.lat),
    };
    final focus = CameraUpdate.position(
      center: center,
      zoom: 13,
      pitch: 0,
      bearing: 0,
      padding: EdgeInsets.only(top: 106, bottom: bottomInset),
    );
    return TravelMap(
      enabled: renderMapTiles,
      exploreControls: true,
      attributionBottom: bottomInset,
      recenterCamera: focus,
      camera: points.length == 1
          ? focus
          : CameraUpdate.points(
              points.toList(),
              padding: EdgeInsets.fromLTRB(40, 130, 46, bottomInset + 22),
              bearing: 0,
              pitch: 0,
              maxZoom: 15,
            ),
      hotelPins: [
        for (final stay in mapStays)
          (
            id: stay.id,
            location: Geographic(lon: stay.lng, lat: stay.lat),
            label: stay.nightlyPriceLocal == null
                ? stay.name
                : '${stay.nightlyPriceLocal!.round()} ${stay.currencyLocal}',
          ),
      ],
      onHotelTap: (id) {
        final index = stays.indexWhere((stay) => stay.id == id);
        if (index >= 0) onSelectStay(stays[index], index);
      },
      layers: [
        if (mapActivities.isNotEmpty)
          MarkerLayer(
            id: 'activity-pins',
            points: [
              for (final activity in mapActivities)
                Feature(
                  geometry: Point(
                    Geographic(lon: activity.lng!, lat: activity.lat!),
                  ),
                ),
            ],
            icon: const MarkerIcon.iconData(
              Icons.local_activity_rounded,
              color: AppColors.coralAccent,
              size: 27,
            ),
            onClick: (event) => showNearbyActivity(
              context,
              appState,
              mapActivities[event.index],
            ),
          ),
        if (selected != null)
          MarkerLayer(
            id: 'selected-hotel',
            points: [
              Feature(
                geometry: Point(
                  Geographic(lon: selected.lng, lat: selected.lat),
                ),
              ),
            ],
            minZoom: 16,
            icon: const MarkerIcon.iconData(
              Icons.location_on,
              color: AppColors.coralAccent,
              size: 34,
            ),
            iconAnchor: const .literal(IconAnchor.bottom),
            iconAllowOverlap: const .literal(true),
            onClick: (_) => onSelectStay(selected, stays.indexOf(selected)),
          ),
        if (anchor != null)
          MarkerLayer(
            id: 'stay-anchor',
            points: [
              Feature(
                geometry: Point(Geographic(lon: anchor.lng, lat: anchor.lat)),
              ),
            ],
            icon: const MarkerIcon.iconData(
              Icons.push_pin_rounded,
              color: AppColors.coralAccent,
              size: 36,
            ),
            iconAllowOverlap: const .literal(true),
            textFont: const .literal(['Noto Sans Regular']),
            textField: .literal(anchor.name),
            textOffset: const .literal(Offset(0, 1.8)),
            textSize: const .literal(12),
            textHaloWidth: const .literal(1.5),
            textHaloColor: const .literal(Colors.white),
          ),
      ],
    );
  }
}
