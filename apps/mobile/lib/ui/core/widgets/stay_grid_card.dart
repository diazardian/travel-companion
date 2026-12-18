import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../domain/models/trip_models.dart';
import '../../../l10n/app_localizations.dart';
import 'motion_widgets.dart';

class StayGridCard extends StatelessWidget {
  const StayGridCard({
    super.key,
    required this.stay,
    required this.isSaved,
    required this.isAnchor,
    required this.onTap,
    required this.onToggleSave,
    this.compact = false,
  });

  final BudgetStay stay;
  final bool isSaved;
  final bool isAnchor;
  final VoidCallback onTap;
  final VoidCallback onToggleSave;
  final bool compact;

  String _formatNumber(double value) =>
      NumberFormat('#,##0', 'en_US').format(value.round());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final distanceLabel = stay.distanceFromAnchorMeters != null
        ? stay.distanceFromAnchorMeters! < 1000
            ? '${stay.distanceFromAnchorMeters} m ${isEn ? 'from anchor' : 'dari anchor'}'
            : '${(stay.distanceFromAnchorMeters! / 1000).toStringAsFixed(1)} km ${isEn ? 'from anchor' : 'dari anchor'}'
        : stay.neighborhood;

    final typeLabel = stay.stayType.isEmpty
        ? 'Stay'
        : '${stay.stayType[0].toUpperCase()}${stay.stayType.substring(1)}';

    return PressScaleCard(
      onTap: onTap,
      borderRadius: 20,
      child: Container(
        decoration: BoxDecoration(
          color: p.elevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isAnchor ? p.coral : p.hairline,
            width: isAnchor ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (compact)
              Expanded(
                child: _StayCardPhoto(
                  stay: stay,
                  isAnchor: isAnchor,
                  isSaved: isSaved,
                  typeLabel: typeLabel,
                  distanceLabel: distanceLabel,
                  onToggleSave: onToggleSave,
                ),
              )
            else
              AspectRatio(
                aspectRatio: 16 / 10,
                child: _StayCardPhoto(
                  stay: stay,
                  isAnchor: isAnchor,
                  isSaved: isSaved,
                  typeLabel: typeLabel,
                  distanceLabel: distanceLabel,
                  onToggleSave: onToggleSave,
                ),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                14,
                compact ? 10 : 14,
                14,
                compact ? 12 : 14,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          stay.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      if (stay.rating != null) ...[
                        const SizedBox(width: 8),
                        Icon(
                          Icons.star_rounded,
                          size: 16,
                          color: p.textPrimary,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          stay.rating!.toStringAsFixed(1),
                          style: Theme.of(context)
                              .textTheme
                              .titleSmall
                              ?.copyWith(
                                fontSize: 13,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${stay.neighborhood}, ${stay.city}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: RichText(
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          text: TextSpan(
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                            children: [
                              TextSpan(
                                text: stay.nightlyPriceLocal != null
                                    ? '${_formatNumber(stay.nightlyPriceLocal!)} ${stay.currencyLocal}'
                                    : l10n.priceUnavailable,
                              ),
                              if (stay.nightlyPriceLocal != null)
                                TextSpan(
                                  text: ' ${l10n.perNight}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (stay.nightlyPriceHome != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          '~${_formatNumber(stay.nightlyPriceHome!)} ${stay.homeCurrency}',
                          style: Theme.of(context)
                              .textTheme
                              .labelSmall
                              ?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StayCardPhoto extends StatelessWidget {
  const _StayCardPhoto({
    required this.stay,
    required this.isAnchor,
    required this.isSaved,
    required this.typeLabel,
    required this.distanceLabel,
    required this.onToggleSave,
  });

  final BudgetStay stay;
  final bool isAnchor;
  final bool isSaved;
  final String typeLabel;
  final String distanceLabel;
  final VoidCallback onToggleSave;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Hero(
          tag: 'stay-photo-${stay.id}',
          child: EditorialPhoto(
            imageUrl: stay.imageUrl.trim().isNotEmpty
                ? stay.imageUrl
                : EditorialDestinations.photoForCity(stay.city),
            fallbackLabel: stay.city,
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.black.withValues(alpha: 0.16),
                Colors.transparent,
                Colors.black.withValues(alpha: 0.55),
              ],
            ),
          ),
        ),
        Positioned(
          left: 12,
          top: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10,
              vertical: 5,
            ),
            decoration: BoxDecoration(
              color: isAnchor
                  ? AppColors.inkPrimary
                  : Colors.white.withValues(alpha: 0.94),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isAnchor
                      ? Icons.push_pin_rounded
                      : Icons.home_work_outlined,
                  size: 13,
                  color: isAnchor ? AppColors.coralAccent : AppColors.inkPrimary,
                ),
                const SizedBox(width: 4),
                Text(
                  isAnchor ? 'Stay Anchor' : typeLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: isAnchor ? Colors.white : AppColors.inkPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned(
          right: 8,
          top: 8,
          child: BouncyFavoriteButton(
            isSaved: isSaved,
            onTap: onToggleSave,
          ),
        ),
        Positioned(
          left: 12,
          bottom: 10,
          right: 12,
          child: Row(
            children: [
              const Icon(
                Icons.near_me_outlined,
                size: 13,
                color: Colors.white,
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  distanceLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
