import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:maplibre/maplibre.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme/app_colors.dart';
import '../../../data/repositories/travel_repository.dart';
import '../../../domain/models/transit_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/google_maps_route.dart';
import '../../core/widgets/motion_widgets.dart';
import '../../core/widgets/travel_map.dart';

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
  bool _useGpsOrigin = false;
  bool _expandMap = false;
  bool _guidedMode = false;
  int? _focusedStepIndex;
  final Set<int> _completedSteps = {};
  String? _searchDestError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _consumePendingTarget());
  }

  void _consumePendingTarget() {
    final pending = widget.appState.pendingTransitTarget;
    if (pending == null || !mounted) return;
    widget.appState.pendingTransitTarget = null;
    setState(() {
      _selectedDest = pending;
      _destCtrl.text = pending.name;
      _focusedStepIndex = null;
      _completedSteps.clear();
    });
    widget.appState.decodeTransit(
      destLat: pending.lat,
      destLng: pending.lng,
      destName: pending.name,
      preference: _preference,
      useLiveGpsOrigin: _useGpsOrigin,
    );
  }

  @override
  void dispose() {
    _destCtrl.dispose();
    super.dispose();
  }

  List<({String name, double lat, double lng, String kind})> _buildLiveTargets(
    NitikaraAppState state,
  ) {
    final targets = <({String name, double lat, double lng, String kind})>[];
    final seen = <String>{};

    // 1. Itinerary stops with coordinates
    for (final stop in state.itinerary) {
      if (stop.lat != null &&
          stop.lng != null &&
          seen.add(stop.title.toLowerCase())) {
        targets.add((
          name: stop.title,
          lat: stop.lat!,
          lng: stop.lng!,
          kind: 'itinerary',
        ));
      }
    }
    // 2. Nearby real stations
    for (final st in state.nearbyStations) {
      if (seen.add(st.name.toLowerCase())) {
        targets.add((
          name: st.name,
          lat: st.lat,
          lng: st.lng,
          kind: 'station',
        ));
      }
    }
    // 3. Nearby stays
    for (final stay in state.stays) {
      if (seen.add(stay.name.toLowerCase())) {
        targets.add((
          name: stay.name,
          lat: stay.lat,
          lng: stay.lng,
          kind: 'stay',
        ));
      }
      if (targets.length >= 10) break;
    }
    return targets;
  }

  Future<void> _searchAndDecode(String rawQuery) async {
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final query = rawQuery.trim();
    if (query.length < 2) return;
    setState(() {
      _searchingDest = true;
      _searchDestError = null;
      _focusedStepIndex = null;
      _completedSteps.clear();
    });
    try {
      final places = await widget.appState.searchPlaces(query);
      if (!mounted) return;
      if (places.isEmpty) {
        setState(() {
          _searchingDest = false;
          _searchDestError = isEn
              ? 'Destination "$query" not found on OpenStreetMap.'
              : 'Tujuan "$query" tidak ditemukan di OpenStreetMap.';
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
        useLiveGpsOrigin: _useGpsOrigin,
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _searchingDest = false;
        _searchDestError = isEn
            ? 'Failed to search destination via OpenStreetMap.'
            : 'Gagal mencari tujuan via OpenStreetMap.';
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

  IconData _modeIcon(String mode) {
    return switch (mode) {
      'walk' => Icons.directions_walk_rounded,
      'bus' => Icons.directions_bus_rounded,
      'ferry' => Icons.directions_boat_rounded,
      'metro' => Icons.subway_rounded,
      _ => Icons.train_rounded,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isEn = Localizations.localeOf(context).languageCode == 'en';

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final state = widget.appState;
        if (state.pendingTransitTarget != null) {
          WidgetsBinding.instance
              .addPostFrameCallback((_) => _consumePendingTarget());
        }

        final anchor = state.primaryStay;
        final guide = state.transitGuide;
        final liveTargets = _buildLiveTargets(state);
        final activeDest = _selectedDest ??
            (liveTargets.isNotEmpty
                ? (
                    name: liveTargets.first.name,
                    lat: liveTargets.first.lat,
                    lng: liveTargets.first.lng,
                  )
                : null);

        final originLat =
            _useGpsOrigin ? state.currentLat : (anchor?.lat ?? state.currentLat);
        final originLng =
            _useGpsOrigin ? state.currentLng : (anchor?.lng ?? state.currentLng);
        final originLabel = _useGpsOrigin
            ? (isEn ? 'My Live GPS' : 'GPS Saya')
            : (anchor?.name ?? state.rulesCheck.detectedCity);

        final originPoint = Geographic(lat: originLat, lon: originLng);
        final destPoint = activeDest == null
            ? originPoint
            : Geographic(lat: activeDest.lat, lon: activeDest.lng);

        // Build polyline points from backend OSRM geometry or waypoints
        final routeGeoPoints = <Geographic>[
          if (guide != null && guide.routePoints.length >= 2)
            ...guide.routePoints
                .map((pt) => Geographic(lat: pt.lat, lon: pt.lng))
          else if (activeDest != null) ...[originPoint, destPoint],
        ];

        final routeColor = guide != null
            ? _parseHexColor(guide.lineColorHex, p.coral)
            : p.coral;

        // Focused camera if user tapped a specific step with coordinates
        CameraUpdate camera;
        if (guide != null &&
            _focusedStepIndex != null &&
            _focusedStepIndex! < guide.steps.length &&
            guide.steps[_focusedStepIndex!].lat != null &&
            guide.steps[_focusedStepIndex!].lng != null) {
          final st = guide.steps[_focusedStepIndex!];
          camera = CameraUpdate.position(
            center: Geographic(lat: st.lat!, lon: st.lng!),
            zoom: 15.2,
          );
        } else if (routeGeoPoints.length >= 2) {
          camera = CameraUpdate.points(
            routeGeoPoints,
            padding: const EdgeInsets.all(42),
            maxZoom: 15,
          );
        } else {
          camera = CameraUpdate.position(center: originPoint, zoom: 13.5);
        }

        // Intermediate station waypoints
        final stationWaypoints = guide?.waypoints
                .where((w) => w.kind == 'station')
                .toList() ??
            const <RouteWaypoint>[];

        return Scaffold(
          backgroundColor: p.canvas,
          appBar: AppBar(
            title: Text(l10n.transitTitle),
            actions: [
              if (guide != null)
                TextButton.icon(
                  onPressed: () => setState(() => _guidedMode = !_guidedMode),
                  icon: Icon(
                    _guidedMode
                        ? Icons.check_circle_rounded
                        : Icons.navigation_outlined,
                    size: 18,
                    color: _guidedMode ? p.mintFg : p.coral,
                  ),
                  label: Text(
                    _guidedMode
                        ? '${_completedSteps.length}/${guide.steps.length} ${isEn ? 'done' : 'selesai'}'
                        : (isEn ? 'Guide' : 'Panduan'),
                    style: TextStyle(
                      color: _guidedMode ? p.mintFg : p.coral,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
            children: [
              // Origin Switcher + Destination Search Card
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.subtle,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.hairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.my_location_rounded,
                            size: 16, color: p.mintFg),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            l10n.fromOrigin(originLabel),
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
                        if (anchor != null)
                          TextButton(
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            onPressed: () {
                              setState(() => _useGpsOrigin = !_useGpsOrigin);
                              if (activeDest != null) {
                                state.decodeTransit(
                                  destLat: activeDest.lat,
                                  destLng: activeDest.lng,
                                  destName: activeDest.name,
                                  preference: _preference,
                                  useLiveGpsOrigin: _useGpsOrigin,
                                );
                              }
                            },
                            child: Text(
                              _useGpsOrigin ? 'Stay Anchor' : 'GPS',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: p.coral,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _destCtrl,
                            textInputAction: TextInputAction.search,
                            onSubmitted: _searchAndDecode,
                            decoration: InputDecoration(
                              fillColor: p.canvas,
                              hintText: l10n.searchStationHint,
                              prefixIcon: const Icon(Icons.search_rounded),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              minimumSize: const Size(74, 48),
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 14),
                            ),
                            onPressed: _searchingDest || state.isLoadingTransit
                                ? null
                                : () => _searchAndDecode(_destCtrl.text),
                            child: Text(l10n.routeAction),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (_searchDestError != null) ...[
                const SizedBox(height: 8),
                Text(
                  _searchDestError!,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: p.dangerFg),
                ),
              ],
              const SizedBox(height: 14),

              // Interactive Directional Map with OSRM Route Polyline + Station Waypoints
              Stack(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    height: _expandMap ? 370 : 245,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: p.hairline),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: TravelMap(
                      enabled: widget.renderMapTiles,
                      camera: camera,
                      recenterCamera: routeGeoPoints.length >= 2
                          ? CameraUpdate.points(
                              routeGeoPoints,
                              padding: const EdgeInsets.all(42),
                              maxZoom: 15,
                            )
                          : camera,
                      layers: [
                        if (routeGeoPoints.length >= 2) ...[
                          PolylineLayer(
                            id: 'transit-route-casing',
                            polylines: [
                              Feature(geometry: LineString.from(routeGeoPoints)),
                            ],
                            color: const .literal(Colors.white),
                            width: const .literal(9),
                            opacity: const .literal(0.9),
                          ),
                          PolylineLayer(
                            id: 'transit-route-line',
                            polylines: [
                              Feature(geometry: LineString.from(routeGeoPoints)),
                            ],
                            color: .literal(routeColor),
                            width: const .literal(5),
                          ),
                        ],
                        if (stationWaypoints.isNotEmpty)
                          MarkerLayer(
                            id: 'transit-stations',
                            points: [
                              for (final wp in stationWaypoints)
                                Feature(
                                  geometry: Point(
                                    Geographic(lat: wp.lat, lon: wp.lng),
                                  ),
                                ),
                            ],
                            icon: MarkerIcon.iconData(
                              Icons.directions_subway_rounded,
                              color: routeColor,
                              size: 26,
                            ),
                          ),
                        MarkerLayer(
                          id: 'transit-origin',
                          points: [Feature(geometry: Point(originPoint))],
                          icon: const MarkerIcon.iconData(
                            Icons.my_location_rounded,
                            color: AppColors.inkPrimary,
                            size: 27,
                          ),
                          textFont: const .literal(['Noto Sans Regular']),
                          textField: .literal(originLabel),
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
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Material(
                      color: p.elevated.withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(14),
                      elevation: 2,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_focusedStepIndex != null)
                            IconButton(
                              tooltip: isEn ? 'Fit full route' : 'Lihat rute penuh',
                              visualDensity: VisualDensity.compact,
                              onPressed: () =>
                                  setState(() => _focusedStepIndex = null),
                              icon: const Icon(Icons.fit_screen_rounded,
                                  size: 19),
                            ),
                          IconButton(
                            tooltip: _expandMap
                                ? (isEn ? 'Collapse map' : 'Perkecil peta')
                                : (isEn ? 'Expand map' : 'Perbesar peta'),
                            visualDensity: VisualDensity.compact,
                            onPressed: () =>
                                setState(() => _expandMap = !_expandMap),
                            icon: Icon(
                              _expandMap
                                  ? Icons.close_fullscreen_rounded
                                  : Icons.open_in_full_rounded,
                              size: 18,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (activeDest != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 2,
                    children: [
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: const Size(0, 40),
                        ),
                        onPressed: () => openGoogleMapsRoute(
                          context,
                          originLat: originPoint.lat,
                          originLng: originPoint.lon,
                          destinationLat: destPoint.lat,
                          destinationLng: destPoint.lon,
                        ),
                        icon: const Icon(Icons.directions_outlined, size: 18),
                        label: Text(l10n.openGoogleMaps),
                      ),
                      if (guide != null)
                        Text(
                          isEn
                              ? 'Tap any step to focus map'
                              : 'Ketuk langkah untuk fokus peta',
                          style: Theme.of(context).textTheme.labelSmall,
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 10),

              // Nearby Stations & Itinerary Targets
              Text(
                l10n.nearbyTargets,
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              if (liveTargets.isEmpty)
                Text(
                  isEn
                      ? 'No nearby stations found yet. Search any destination above.'
                      : 'Belum ada stasiun terdekat di sekitar koordinat ini. Gunakan kotak pencarian di atas.',
                  style: Theme.of(context).textTheme.bodySmall,
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: liveTargets.map((target) {
                    final selected = activeDest?.name == target.name &&
                        activeDest?.lat == target.lat;
                    return ChoiceChip(
                      avatar: Icon(
                        target.kind == 'itinerary'
                            ? Icons.event_note_outlined
                            : target.kind == 'station'
                                ? Icons.directions_subway_outlined
                                : Icons.hotel_outlined,
                        size: 15,
                        color: selected ? p.onInk : p.coral,
                      ),
                      label: Text(target.name),
                      selected: selected,
                      onSelected: (_) async {
                        setState(() {
                          _selectedDest = (
                            name: target.name,
                            lat: target.lat,
                            lng: target.lng,
                          );
                          _focusedStepIndex = null;
                          _completedSteps.clear();
                        });
                        await state.decodeTransit(
                          destLat: target.lat,
                          destLng: target.lng,
                          destName: target.name,
                          preference: _preference,
                          useLiveGpsOrigin: _useGpsOrigin,
                        );
                      },
                    );
                  }).toList(),
                ),
              const SizedBox(height: 12),

              // Route Preference Pills
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ('fewest_transfers', l10n.fewestTransfers),
                  ('cheapest', l10n.cheapest),
                  ('fastest', l10n.fastest),
                ].map((pair) {
                  return ChoiceChip(
                    label: Text(pair.$2),
                    selected: _preference == pair.$1,
                    onSelected: (_) async {
                      setState(() => _preference = pair.$1);
                      if (activeDest != null) {
                        await state.decodeTransit(
                          destLat: activeDest.lat,
                          destLng: activeDest.lng,
                          destName: activeDest.name,
                          preference: pair.$1,
                          useLiveGpsOrigin: _useGpsOrigin,
                        );
                      }
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),

              if (state.isLoadingTransit || _searchingDest) ...[
                LiveLoadingPill(label: l10n.calculatingRoute),
                const SizedBox(height: 12),
                const ShimmerBox(height: 126, borderRadius: 20),
              ] else if (state.transitError != null) ...[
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
                        isEn ? 'Route Load Failed' : 'Gagal Memuat Rute Live',
                        style: Theme.of(context)
                            .textTheme
                            .titleSmall
                            ?.copyWith(color: p.dangerFg),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        state.transitError!,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: p.dangerFg),
                      ),
                    ],
                  ),
                ),
              ] else if (guide == null) ...[
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: p.subtle,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: p.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Cute3dAsset(
                            assetPath: NitikaraAssets.transit3d,
                            size: 54,
                            borderRadius: 15,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.transitReadyTitle,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  l10n.transitReadyBody,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (activeDest != null) ...[
                        const SizedBox(height: 14),
                        ElevatedButton.icon(
                          onPressed: () => state.decodeTransit(
                            destLat: activeDest.lat,
                            destLng: activeDest.lng,
                            destName: activeDest.name,
                            preference: _preference,
                            useLiveGpsOrigin: _useGpsOrigin,
                          ),
                          icon: const Icon(Icons.navigation_rounded, size: 18),
                          label: Text(l10n.calculateRouteTo(activeDest.name)),
                        ),
                      ],
                    ],
                  ),
                ),
              ] else ...[
                // Decoded Route Summary Ticket Card
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: p.subtle,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: p.hairline),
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
                              color: routeColor,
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
                              '${guide.totalDurationMin} ${isEn ? 'min' : 'mnt'} · ${_formatNumber(guide.totalFareLocal)} ${guide.currencyLocal}',
                              textAlign: TextAlign.end,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        guide.title,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (guide.totalFareHome != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          '~${_formatNumber(guide.totalFareHome!)} ${guide.homeCurrency}',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      const Divider(),
                      const SizedBox(height: 10),
                      _TicketMetaRow(
                        label: l10n.icCardLabel,
                        value: guide.icCardTip,
                      ),
                      const SizedBox(height: 6),
                      _TicketMetaRow(
                        label: l10n.passTipLabel,
                        value: guide.passSuggestion,
                      ),
                      const SizedBox(height: 12),
                      if (_guidedMode) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: guide.steps.isEmpty
                                ? 0
                                : _completedSteps.length / guide.steps.length,
                            minHeight: 7,
                            backgroundColor: p.hairline,
                            color: p.mintFg,
                          ),
                        ),
                      ] else
                        OutlinedButton.icon(
                          onPressed: () => setState(() => _guidedMode = true),
                          icon: const Icon(Icons.play_arrow_rounded, size: 19),
                          label: Text(l10n.startGuidedMode),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                Text(
                  l10n.stepByStepGuide,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                ...List.generate(guide.steps.length, (idx) {
                  final step = guide.steps[idx];
                  final focused = _focusedStepIndex == idx;
                  final done = _completedSteps.contains(idx);
                  return StaggeredEntrance(
                    index: idx,
                    child: _TransitStepCard(
                      step: step,
                      modeIcon: _modeIcon(step.mode),
                      lineColor: _parseHexColor(step.lineColorHex, p.ink),
                      focused: focused,
                      guidedMode: _guidedMode,
                      completed: done,
                      onTap: () => setState(() => _focusedStepIndex = idx),
                      onToggleDone: () => setState(() {
                        if (done) {
                          _completedSteps.remove(idx);
                        } else {
                          _completedSteps.add(idx);
                        }
                      }),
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
                        label: Text(
                          isEn
                              ? 'Open Official Route Reference'
                              : 'Buka Referensi Rute Resmi',
                        ),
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
          width: 92,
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
  const _TransitStepCard({
    required this.step,
    required this.modeIcon,
    required this.lineColor,
    required this.focused,
    required this.guidedMode,
    required this.completed,
    required this.onTap,
    required this.onToggleDone,
  });

  final TransitStep step;
  final IconData modeIcon;
  final Color lineColor;
  final bool focused;
  final bool guidedMode;
  final bool completed;
  final VoidCallback onTap;
  final VoidCallback onToggleDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: completed
            ? p.mintBg.withValues(alpha: 0.45)
            : focused
                ? p.coralSoft
                : p.elevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: focused ? p.coral : p.hairline,
            width: focused ? 1.6 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 14,
                      backgroundColor: completed ? p.mintFg : lineColor,
                      child: completed
                          ? const Icon(Icons.check_rounded,
                              size: 16, color: Colors.white)
                          : Icon(modeIcon, size: 15, color: Colors.white),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        '${step.order}. ${step.lineName}',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              decoration: completed
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                      ),
                    ),
                    Text(
                      '${step.durationMin} min',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    if (guidedMode)
                      Checkbox(
                        value: completed,
                        activeColor: p.mintFg,
                        onChanged: (_) => onToggleDone(),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  step.instruction,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                if (step.platformHint != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    l10n.platformLabel(step.platformHint!),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: p.skyFg,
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
                      color: p.dangerBg,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      step.trainTypeWarning!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: p.dangerFg,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                  ),
                ],
                if (step.exitGate != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    l10n.exitGateLabel(step.exitGate!),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: p.mintFg,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
