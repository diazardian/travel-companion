import 'package:flutter/material.dart';
import 'package:maplibre/maplibre.dart';

import '../../core/widgets/travel_map.dart';
import '../../core/widgets/google_maps_route.dart';

import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme/app_colors.dart';
import '../../../data/repositories/travel_repository.dart';
import '../../../domain/models/transit_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';
import '../../core/widgets/motion_widgets.dart';

class TransitScreen extends StatefulWidget {
  const TransitScreen({
    super.key,
    required this.appState,
    this.renderMapTiles = true,
  });

  final NitikaraAppState appState;
  final bool renderMapTiles;

  @override
  State<TransitScreen> createState() => _TransitScreenState();
}

class _TransitScreenState extends State<TransitScreen> {
  final TextEditingController _destCtrl = TextEditingController();
  String _preference = 'fewest_transfers';
  ({String name, double lat, double lng})? _selectedDest;
  bool _searchingDest = false;
  String? _searchDestError;

  @override
  void dispose() {
    _destCtrl.dispose();
    super.dispose();
  }

  List<({String name, double lat, double lng})> _buildLiveTargets(
    NitikaraAppState state,
  ) {
    final targets = <({String name, double lat, double lng})>[];
    final seen = <String>{};
    for (final st in state.nearbyStations) {
      if (seen.add(st.name.toLowerCase())) {
        targets.add((name: st.name, lat: st.lat, lng: st.lng));
      }
    }
    for (final stay in state.stays) {
      if (seen.add(stay.name.toLowerCase())) {
        targets.add((name: stay.name, lat: stay.lat, lng: stay.lng));
      }
      if (targets.length >= 8) break;
    }
    return targets;
  }

  Future<void> _searchAndDecode(String rawQuery) async {
    final query = rawQuery.trim();
    if (query.length < 2) return;
    setState(() {
      _searchingDest = true;
      _searchDestError = null;
    });
    try {
      final places = await widget.appState.searchPlaces(query);
      if (!mounted) return;
      if (places.isEmpty) {
        setState(() {
          _searchingDest = false;
          _searchDestError =
              'Tujuan "$query" tidak ditemukan di OpenStreetMap.';
        });
        return;
      }
      final LivePlaceSuggestion target = places.first;
      setState(() {
        _searchingDest = false;
        _selectedDest = (name: target.name, lat: target.lat, lng: target.lng);
      });
      await widget.appState.decodeTransit(
        destLat: target.lat,
        destLng: target.lng,
        destName: target.name,
        preference: _preference,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _searchingDest = false;
        _searchDestError = 'Gagal mencari tujuan via OpenStreetMap.';
      });
    }
  }

  Color _parseHexColor(String hex, Color fallback) {
    final cleaned = hex.replaceAll('#', '');
    if (cleaned.length != 6) return fallback;
    final val = int.tryParse('FF$cleaned', radix: 16);
    return val != null ? Color(val) : fallback;
  }

  String _formatNumber(double val) =>
      NumberFormat('#,##0', 'en_US').format(val.round());

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final state = widget.appState;
        final anchor = state.primaryStay;
        final guide = state.transitGuide;
        final liveTargets = _buildLiveTargets(state);
        final activeDest =
            _selectedDest ??
            (liveTargets.isNotEmpty ? liveTargets.first : null);

        final originPoint = Geographic(
          lat: anchor?.lat ?? state.currentLat,
          lon: anchor?.lng ?? state.currentLng,
        );
        final destPoint = activeDest == null
            ? originPoint
            : Geographic(lat: activeDest.lat, lon: activeDest.lng);

        return Scaffold(
          backgroundColor: AppColors.canvas,
          appBar: AppBar(title: Text(l10n.transitTitle)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              // Live Destination Search
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _destCtrl,
                      textInputAction: TextInputAction.search,
                      onSubmitted: _searchAndDecode,
                      decoration: const InputDecoration(
                        hintText: 'Cari stasiun atau tujuan nyata (OSM)',
                        prefixIcon: Icon(Icons.search_rounded),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(68, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      onPressed: _searchingDest
                          ? null
                          : () => _searchAndDecode(_destCtrl.text),
                      child: const Text('Rute'),
                    ),
                  ),
                ],
              ),
              if (_searchDestError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _searchDestError!,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppColors.dangerFg),
                ),
              ],
              const SizedBox(height: 14),

              // Route endpoints
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(19),
                  child: SizedBox(
                    height: 210,
                    child: TravelMap(
                      enabled: widget.renderMapTiles,
                      camera: destPoint == originPoint
                          ? CameraUpdate.position(center: originPoint, zoom: 13)
                          : CameraUpdate.points(
                              [originPoint, destPoint],
                              padding: const EdgeInsets.all(42),
                              maxZoom: 15,
                            ),
                      layers: [
                        MarkerLayer(
                          id: 'transit-origin',
                          points: [Feature(geometry: Point(originPoint))],
                          icon: const MarkerIcon.iconData(
                            Icons.my_location_rounded,
                            color: AppColors.inkPrimary,
                            size: 27,
                          ),
                          textFont: const .literal(['Noto Sans Regular']),
                          textField: .literal(anchor?.name ?? 'Posisi saya'),
                          textOffset: const .literal(Offset(0, 1.8)),
                        ),
                        if (activeDest != null)
                          MarkerLayer(
                            id: 'transit-destination',
                            points: [Feature(geometry: Point(destPoint))],
                            icon: const MarkerIcon.iconData(
                              Icons.location_on,
                              color: AppColors.coralAccent,
                              size: 34,
                            ),
                            textFont: const .literal(['Noto Sans Regular']),
                            textField: .literal(activeDest.name),
                            textOffset: const .literal(Offset(0, 1.8)),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              if (activeDest != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: () => openGoogleMapsRoute(
                      context,
                      originLat: originPoint.lat,
                      originLng: originPoint.lon,
                      destinationLat: destPoint.lat,
                      destinationLng: destPoint.lon,
                    ),
                    icon: const Icon(Icons.directions_outlined),
                    label: const Text('Buka rute di Google Maps'),
                  ),
                ),
              const SizedBox(height: 8),
              Text(
                'Dari ${anchor?.name ?? '${state.rulesCheck.detectedCity} (${state.currentLat.toStringAsFixed(3)}, ${state.currentLng.toStringAsFixed(3)})'}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),

              Text(
                'Stasiun & Penginapan Nyata Terdekat',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              if (liveTargets.isEmpty)
                Text(
                  'Belum ada stasiun terdekat di sekitar koordinat ini. Gunakan kotak pencarian tujuan di atas.',
                  style: Theme.of(context).textTheme.bodySmall,
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: liveTargets.map((target) {
                    final selected =
                        activeDest?.name == target.name &&
                        activeDest?.lat == target.lat;
                    return ChoiceChip(
                      label: Text(target.name),
                      selected: selected,
                      onSelected: (_) async {
                        setState(() => _selectedDest = target);
                        await state.decodeTransit(
                          destLat: target.lat,
                          destLng: target.lng,
                          destName: target.name,
                          preference: _preference,
                        );
                      },
                    );
                  }).toList(),
                ),
              const SizedBox(height: 12),

              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Minim Transit'),
                    selected: _preference == 'fewest_transfers',
                    onSelected: (_) async {
                      setState(() => _preference = 'fewest_transfers');
                      if (activeDest != null) {
                        await state.decodeTransit(
                          destLat: activeDest.lat,
                          destLng: activeDest.lng,
                          destName: activeDest.name,
                          preference: 'fewest_transfers',
                        );
                      }
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Termurah'),
                    selected: _preference == 'cheapest',
                    onSelected: (_) async {
                      setState(() => _preference = 'cheapest');
                      if (activeDest != null) {
                        await state.decodeTransit(
                          destLat: activeDest.lat,
                          destLng: activeDest.lng,
                          destName: activeDest.name,
                          preference: 'cheapest',
                        );
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 18),

              if (state.isBusy || _searchingDest)
                const Padding(
                  padding: EdgeInsets.only(bottom: 14),
                  child: ShimmerBox(height: 120, borderRadius: 20),
                )
              else if (state.transitError != null) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.dangerBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Gagal Memuat Rute Live',
                        style: Theme.of(context).textTheme.titleSmall
                            ?.copyWith(color: AppColors.dangerFg),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        state.transitError!,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: AppColors.dangerFg),
                      ),
                    ],
                  ),
                ),
              ] else if (guide == null) ...[
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.subtleSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Rute Transit Live Siap Dihitung',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Pilih salah satu stasiun/lokasi sekitar atau cari tujuan di kolom atas untuk memecah panduan peron & estimasi tarif dari server.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      if (activeDest != null) ...[
                        const SizedBox(height: 14),
                        ElevatedButton(
                          onPressed: () => state.decodeTransit(
                            destLat: activeDest.lat,
                            destLng: activeDest.lng,
                            destName: activeDest.name,
                            preference: _preference,
                          ),
                          child: Text('Hitung Rute ke ${activeDest.name}'),
                        ),
                      ],
                    ],
                  ),
                ),
              ] else ...[
                // Live Decoded Ticket Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppColors.subtleSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: _parseHexColor(
                                guide.lineColorHex,
                                AppColors.coralAccent,
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              guide.operatorName,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${guide.totalDurationMin} mnt · ${_formatNumber(guide.totalFareLocal)} ${guide.currencyLocal}',
                              textAlign: TextAlign.end,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        guide.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 10),
                      _TicketMetaRow(label: 'Kartu IC', value: guide.icCardTip),
                      const SizedBox(height: 6),
                      _TicketMetaRow(
                        label: 'Saran Pass',
                        value: guide.passSuggestion,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                Text(
                  'Panduan Langkah demi Langkah',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                ...List.generate(guide.steps.length, (idx) {
                  final step = guide.steps[idx];
                  return StaggeredEntrance(
                    index: idx,
                    child: _TransitStepCard(
                      step: step,
                      lineColor: _parseHexColor(
                        step.lineColorHex,
                        AppColors.inkPrimary,
                      ),
                    ),
                  );
                }),

                if (guide.sourceUrl.isNotEmpty)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SizedBox(
                      height: 44,
                      child: TextButton.icon(
                        onPressed: () async {
                          final uri = Uri.tryParse(guide.sourceUrl);
                          if (uri != null) {
                            await launchUrl(
                              uri,
                              mode: LaunchMode.externalApplication,
                            );
                          }
                        },
                        icon: const Icon(Icons.open_in_new_rounded, size: 16),
                        label: const Text('Buka Referensi Rute Resmi'),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _TicketMetaRow extends StatelessWidget {
  const _TicketMetaRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodySmall;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 84,
          child: Text(
            label,
            style: style?.copyWith(fontWeight: FontWeight.w700),
          ),
        ),
        Expanded(child: Text(value, style: style)),
      ],
    );
  }
}

class _TransitStepCard extends StatelessWidget {
  const _TransitStepCard({required this.step, required this.lineColor});

  final TransitStep step;
  final Color lineColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 13,
                backgroundColor: lineColor,
                child: Text(
                  '${step.order}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  step.lineName,
                  style: Theme.of(context).textTheme.titleSmall,
                ),
              ),
              Text(
                '${step.durationMin} min',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(step.instruction, style: Theme.of(context).textTheme.bodyMedium),
          if (step.platformHint != null) ...[
            const SizedBox(height: 6),
            Text(
              'Peron: ${step.platformHint}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.skyIcon,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          if (step.trainTypeWarning != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.dangerBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                step.trainTypeWarning!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.dangerFg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          if (step.exitGate != null) ...[
            const SizedBox(height: 6),
            Text(
              'Pintu Keluar: ${step.exitGate}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.mintIcon,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
