import 'dart:math';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/app_state.dart';

class PriceRangeSheet extends StatefulWidget {
  const PriceRangeSheet({super.key, required this.appState});

  final NitikaraAppState appState;

  static Future<void> show(BuildContext context, NitikaraAppState appState) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => PriceRangeSheet(appState: appState),
    );
  }

  @override
  State<PriceRangeSheet> createState() => _PriceRangeSheetState();
}

class _PriceRangeSheetState extends State<PriceRangeSheet> {
  late double _boundsMin;
  late double _boundsMax;
  late RangeValues _values;
  late List<double> _bins;

  @override
  void initState() {
    super.initState();
    final prices = widget.appState.stays
        .map((s) => s.nightlyPriceLocal)
        .whereType<double>()
        .toList();

    if (prices.isEmpty) {
      _boundsMin = 20;
      _boundsMax = 300;
    } else {
      final rawMin = prices.reduce(min);
      final rawMax = prices.reduce(max);
      _boundsMin = max(0, (rawMin * 0.8).floorToDouble());
      _boundsMax = max(_boundsMin + 100, (rawMax * 1.2).ceilToDouble());
    }

    final currentMin = (widget.appState.minPriceLocal ?? _boundsMin)
        .clamp(_boundsMin, _boundsMax);
    final currentMax = (widget.appState.maxPriceLocal ?? _boundsMax)
        .clamp(currentMin, _boundsMax);
    _values = RangeValues(currentMin, currentMax);

    const bucketCount = 14;
    final counts = List<int>.filled(bucketCount, 1);
    final span = max(1.0, _boundsMax - _boundsMin);
    for (final price in prices) {
      final idx = (((price - _boundsMin) / span) * (bucketCount - 1))
          .round()
          .clamp(0, bucketCount - 1);
      counts[idx] += 2;
    }
    final maxCount = counts.reduce(max).toDouble();
    _bins = counts.map((c) => c / maxCount).toList();
  }

  String _format(double value) =>
      NumberFormat('#,##0', 'en_US').format(value.round());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final currency = widget.appState.stays.isNotEmpty
        ? widget.appState.stays.first.currencyLocal
        : widget.appState.liveRate.base;
    final homeCurrency = widget.appState.profile.homeCurrency;
    final rate = currency == homeCurrency
        ? 1.0
        : (widget.appState.liveRate.rate > 0
            ? widget.appState.liveRate.rate
            : 1.0);
    final span = max(1.0, _boundsMax - _boundsMin);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: p.strongBorder,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    isEn ? 'Nightly Price Range' : 'Rentang Harga per Malam',
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                ),
                SizedBox(
                  width: 44,
                  height: 44,
                  child: IconButton(
                    tooltip: l10n.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              isEn
                  ? 'Nightly rate in $currency, converted live to $homeCurrency.'
                  : 'Harga malam dalam $currency, otomatis dikonversi ke $homeCurrency.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 68,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(_bins.length, (idx) {
                  final barCenter =
                      _boundsMin + (span * (idx / (_bins.length - 1)));
                  final active = barCenter >= _values.start &&
                      barCenter <= _values.end;
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 140),
                        height: max(10, 66 * _bins[idx]),
                        decoration: BoxDecoration(
                          color: active ? p.ink : p.hairline,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: p.ink,
                inactiveTrackColor: p.hairline,
                thumbColor: p.ink,
                overlayColor: p.ink.withValues(alpha: 0.12),
                trackHeight: 3,
              ),
              child: RangeSlider(
                min: _boundsMin,
                max: _boundsMax,
                divisions: 20,
                values: _values,
                onChanged: (next) => setState(() => _values = next),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _BoundBox(
                    label: 'Minimum',
                    value: '${_format(_values.start)} $currency',
                    homeHint:
                        '~${_format(_values.start * rate)} $homeCurrency',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _BoundBox(
                    label: isEn ? 'Maximum' : 'Maksimum',
                    value: '${_format(_values.end)} $currency',
                    homeHint: '~${_format(_values.end * rate)} $homeCurrency',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Divider(),
            const SizedBox(height: 12),
            Row(
              children: [
                SizedBox(
                  height: 48,
                  child: TextButton(
                    onPressed: () {
                      widget.appState.setStaySearchFilters(resetPrices: true);
                      Navigator.of(context).pop();
                    },
                    child: Text(
                      l10n.reset,
                      style: TextStyle(
                        decoration: TextDecoration.underline,
                        color: p.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      widget.appState.setStaySearchFilters(
                        minPrice: _values.start,
                        maxPrice: _values.end,
                      );
                      Navigator.of(context).pop();
                    },
                    child: Text(isEn ? 'Apply price' : 'Terapkan harga'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BoundBox extends StatelessWidget {
  const _BoundBox({
    required this.label,
    required this.value,
    required this.homeHint,
  });

  final String label;
  final String value;
  final String homeHint;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: p.subtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
          Text(
            homeHint,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 11,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
        ],
      ),
    );
  }
}
