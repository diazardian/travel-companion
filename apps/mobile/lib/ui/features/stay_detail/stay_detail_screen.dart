import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../domain/models/trip_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/google_maps_route.dart';
import '../../core/widgets/motion_widgets.dart';

class StayDetailScreen extends StatefulWidget {
  const StayDetailScreen({
    super.key,
    required this.appState,
    required this.stay,
  });

  final NitikaraAppState appState;
  final BudgetStay stay;

  @override
  State<StayDetailScreen> createState() => _StayDetailScreenState();
}

class _StayDetailScreenState extends State<StayDetailScreen> {
  int _selectedTab = 0;
  bool _settingAnchor = false;

  String _formatNumber(double value) =>
      NumberFormat('#,##0', 'en_US').format(value.round());

  Future<void> _confirmAndSetAnchor() async {
    final l10n = AppLocalizations.of(context);
    final stay = widget.stay;
    final hasExistingAnchor = widget.appState.primaryStay != null &&
        !widget.appState.isStayAnchor(stay);

    if (hasExistingAnchor) {
      final ok = await AppDialogs.confirm(
        context,
        title: l10n.confirmChangeAnchorTitle,
        body: l10n.confirmChangeAnchorBody(stay.name),
        assetPath: NitikaraAssets.stay3d,
      );
      if (!ok || !mounted) return;
    }

    setState(() => _settingAnchor = true);
    try {
      await widget.appState.setStayAnchor(stay);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.anchorUpdated(stay.name))),
        );
      }
    } finally {
      if (mounted) setState(() => _settingAnchor = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final stay = widget.stay;
    final tabs = [
      l10n.tabOverview,
      l10n.tabRules,
      l10n.tabTransit,
      l10n.tabCosts,
    ];

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final isSaved = widget.appState.savedStayIds.contains(stay.id);
        final isAnchor = widget.appState.isStayAnchor(stay);
        final sourceLabel = switch (stay.source) {
          'nuitee' => 'Nuitée',
          'curated' => isEn ? 'Nitikara Curated' : 'Kurasi Nitikara',
          'osm_overpass' || 'osm_nominatim' => 'OpenStreetMap',
          _ => '',
        };
        final distanceLabel = stay.distanceFromAnchorMeters != null
            ? stay.distanceFromAnchorMeters! < 1000
                ? '${stay.distanceFromAnchorMeters} m'
                : '${(stay.distanceFromAnchorMeters! / 1000).toStringAsFixed(1)} km'
            : '0.4 km';

        return Scaffold(
          backgroundColor: p.canvas,
          body: Column(
            children: [
              Stack(
                children: [
                  SizedBox(
                    height: 276,
                    width: double.infinity,
                    child: Hero(
                      tag: 'stay-photo-${stay.id}',
                      child: EditorialPhoto(
                        imageUrl: stay.imageUrl.trim().isNotEmpty
                            ? stay.imageUrl
                            : EditorialDestinations.photoForCity(stay.city),
                        fallbackLabel: stay.city,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.35),
                            Colors.transparent,
                            Colors.black.withValues(alpha: 0.30),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _CircleAction(
                            icon: Icons.arrow_back_rounded,
                            tooltip: l10n.back,
                            onTap: () => context.pop(),
                          ),
                          BouncyFavoriteButton(
                            isSaved: isSaved,
                            onTap: () =>
                                widget.appState.toggleFavoriteStay(stay.id),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.star_rounded,
                                    size: 16,
                                    color: p.textPrimary,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      [
                                        if (stay.rating case final rating?)
                                          rating.toStringAsFixed(1),
                                        '${stay.neighborhood}, ${stay.city}',
                                        if (sourceLabel.isNotEmpty) sourceLabel,
                                      ].join(' · '),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: p.textPrimary,
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                stay.name,
                                style:
                                    Theme.of(context).textTheme.headlineMedium,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              stay.nightlyPriceLocal != null
                                  ? '${_formatNumber(stay.nightlyPriceLocal!)} ${stay.currencyLocal}'
                                  : l10n.priceUnavailable,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                            if (stay.nightlyPriceHome != null)
                              Text(
                                '~${_formatNumber(stay.nightlyPriceHome!)} ${stay.homeCurrency} ${l10n.perNight}',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: p.subtle,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.hairline),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _MetricColumn(
                              icon: Icons.home_work_outlined,
                              value: stay.stayType.toUpperCase(),
                              label: isEn ? 'Type' : 'Tipe',
                            ),
                          ),
                          Expanded(
                            child: _MetricColumn(
                              icon: Icons.near_me_outlined,
                              value: distanceLabel,
                              label: isEn ? 'From Anchor' : 'Dari Anchor',
                            ),
                          ),
                          Expanded(
                            child: _MetricColumn(
                              icon: Icons.currency_exchange_rounded,
                              value: stay.currencyLocal,
                              label: isEn ? 'Currency' : 'Mata Uang',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(tabs.length, (idx) {
                        final active = _selectedTab == idx;
                        return Flexible(
                          child: InkWell(
                            onTap: () => setState(() => _selectedTab = idx),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.only(
                                bottom: 10,
                                left: 4,
                                right: 4,
                                top: 6,
                              ),
                              decoration: BoxDecoration(
                                border: Border(
                                  bottom: BorderSide(
                                    color: active ? p.ink : Colors.transparent,
                                    width: 2.5,
                                  ),
                                ),
                              ),
                              child: Text(
                                tabs[idx],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(
                                      fontSize: 13,
                                      color: active
                                          ? p.textPrimary
                                          : p.textMuted,
                                      fontWeight: active
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                    ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                    const Divider(),
                    const SizedBox(height: 16),
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: KeyedSubtree(
                        key: ValueKey(_selectedTab),
                        child: _buildTabContent(context, isEn),
                      ),
                    ),
                  ],
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: p.canvas,
                  border: Border(top: BorderSide(color: p.hairline)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                    child: Row(
                      children: [
                        Expanded(
                          child: LoadingElevatedButton(
                            isLoading: _settingAnchor,
                            label: isAnchor
                                ? l10n.activeAnchor
                                : l10n.setAsStayAnchor,
                            loadingLabel: l10n.saving,
                            onPressed: _confirmAndSetAnchor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          height: 52,
                          child: OutlinedButton(
                            onPressed: () {
                              final anchor = widget.appState.primaryStay;
                              openGoogleMapsRoute(
                                context,
                                destinationLat: stay.lat,
                                destinationLng: stay.lng,
                                originLat: isAnchor ? null : anchor?.lat,
                                originLng: isAnchor ? null : anchor?.lng,
                              );
                            },
                            child: Tooltip(
                              message: l10n.openGoogleMaps,
                              child: const Icon(Icons.directions_outlined),
                            ),
                          ),
                        ),
                      ],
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

  Widget _buildTabContent(BuildContext context, bool isEn) {
    final p = context.palette;
    final stay = widget.stay;
    switch (_selectedTab) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(stay.summary, style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: stay.amenities
                  .map(
                    (a) => Chip(
                      label: Text(
                        a,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        );
      case 1:
        final rules = widget.appState.rulesCheck.rules;
        if (rules.isEmpty) {
          return Text(
            isEn
                ? 'No special local etiquette warnings active in this area.'
                : 'Tidak ada pantangan khusus aktif di area ini.',
            style: Theme.of(context).textTheme.bodyMedium,
          );
        }
        return Column(
          children: rules
              .take(3)
              .map(
                (r) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.peachBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: p.peachFg.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.title,
                            style: Theme.of(context).textTheme.titleSmall),
                        const SizedBox(height: 4),
                        Text(r.doInstead,
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                ),
              )
              .toList(),
        );
      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${isEn ? 'Transit Area' : 'Area Transit'}: ${stay.neighborhood}',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            Text(
              isEn
                  ? 'Open Interactive Transit Guide to view live polyline directions and station platforms from your Stay Anchor.'
                  : 'Buka Peta & Panduan Transit untuk melihat jalur rute interaktif dan panduan peron menuju penginapan ini.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () {
                widget.appState.queueTransitDestination(
                  name: stay.name,
                  lat: stay.lat,
                  lng: stay.lng,
                );
                context.go('/transit');
              },
              icon: const Icon(Icons.directions_subway_outlined),
              label: Text(AppLocalizations.of(context).transitTitle),
            ),
          ],
        );
      default:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isEn ? 'Estimated Stay Cost' : 'Estimasi Biaya Menginap',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 6),
            Text(
              stay.nightlyPriceLocal != null
                  ? '${_formatNumber(stay.nightlyPriceLocal!)} ${stay.currencyLocal}${AppLocalizations.of(context).perNight} (~${stay.nightlyPriceHome != null ? _formatNumber(stay.nightlyPriceHome!) : '-'} ${stay.homeCurrency})'
                  : (isEn
                      ? 'Check live nightly rates using the rate checker on Explore.'
                      : 'Cek tarif terbaru melalui tombol cek harga hotel di Jelajah.'),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
            ),
          ],
        );
    }
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 44,
      child: Tooltip(
        message: tooltip,
        child: Material(
          color: Colors.white.withValues(alpha: 0.94),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Icon(icon, size: 20, color: AppColors.inkPrimary),
          ),
        ),
      ),
    );
  }
}

class _MetricColumn extends StatelessWidget {
  const _MetricColumn({
    required this.icon,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: p.canvas,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: p.hairline),
          ),
          child: Icon(icon, size: 17, color: p.coral),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(fontSize: 13),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
