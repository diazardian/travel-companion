import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../data/services/api_client.dart';
import '../../../domain/models/discovery_models.dart';
import '../../../domain/models/trip_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/google_maps_route.dart';
import '../../core/widgets/motion_widgets.dart';
import '../trip_setup/trip_setup_screen.dart';

/// Sleek SkyLane + Airbnb-inspired Flights Hub with two interactive tabs:
/// 1. Search Flights (dark editorial route swap card, 7-day strip, ticket cards, filters)
/// 2. My Tickets & Booked Hotels (crisp boarding pass & hotel voucher wallet + upload)
class FlightsScreen extends StatefulWidget {
  const FlightsScreen({
    super.key,
    required this.appState,
    this.initialTab = 0,
  });

  final NitikaraAppState appState;
  final int initialTab;

  @override
  State<FlightsScreen> createState() => _FlightsScreenState();
}

class _FlightsScreenState extends State<FlightsScreen> {
  late int _tabIndex;
  DiscoveryAirport _origin = DiscoveryAirport.popularCatalog.first; // CGK
  DiscoveryAirport _destination = DiscoveryAirport.popularCatalog[8]; // KIX
  bool _roundTrip = false;
  String _cabin = 'economy';
  int _adults = 1;
  late DateTime _date;
  String _sortFilter = 'best'; // best | cheapest | fastest | nonstop
  bool _searching = false;
  String? _searchError;
  List<FlightOption>? _results;

  @override
  void initState() {
    super.initState();
    _tabIndex = widget.initialTab;
    final today = DateUtils.dateOnly(DateTime.now());
    final start = DateUtils.dateOnly(widget.appState.activeTrip.startDate);
    _date = !start.isBefore(today) ? start : today.add(const Duration(days: 7));
    _syncDefaultAirports();
  }

  void _syncDefaultAirports() {
    final homeCity = widget.appState.profile.homeCity.toLowerCase();
    final destCity = widget.appState.discoveryCity.toLowerCase();
    for (final a in DiscoveryAirport.popularCatalog) {
      if (a.city.toLowerCase().contains(homeCity)) {
        _origin = a;
        break;
      }
    }
    for (final a in DiscoveryAirport.popularCatalog) {
      if (a.city.toLowerCase().contains(destCity) && a.code != _origin.code) {
        _destination = a;
        break;
      }
    }
  }

  void _swapAirports() {
    setState(() {
      final tmp = _origin;
      _origin = _destination;
      _destination = tmp;
      _results = null;
      _searchError = null;
    });
  }

  Future<void> _pickAirport({required bool isDestination}) async {
    final picked = await showModalBottomSheet<DiscoveryAirport>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AirportSearchSheet(
        appState: widget.appState,
        isDestination: isDestination,
      ),
    );
    if (!mounted || picked == null) return;
    setState(() {
      if (isDestination) {
        _destination = picked;
      } else {
        _origin = picked;
      }
      _results = null;
      _searchError = null;
    });
  }

  Future<void> _pickDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final picked = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: DateTime(today.year + 1, today.month, today.day),
      initialDate: _date.isBefore(today) ? today : _date,
    );
    if (!mounted || picked == null) return;
    setState(() {
      _date = picked;
      _results = null;
    });
  }

  Future<void> _searchFlights() async {
    if (_searching) return;
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    if (_origin.code == _destination.code) {
      setState(() {
        _searchError = isEn
            ? 'Please choose different departure and arrival airports.'
            : 'Pilih bandara asal dan tujuan yang berbeda.';
      });
      return;
    }
    setState(() {
      _searching = true;
      _searchError = null;
    });
    try {
      final flights = await widget.appState.searchFlights(
        _origin,
        _destination,
        _date,
        _adults,
      );
      if (!mounted) return;
      setState(() {
        _results = flights;
        _searching = false;
      });
    } catch (err) {
      if (!mounted) return;
      final msg = err is ApiException
          ? err.message
          : (isEn
              ? 'Live flight rates are currently unavailable. You can still upload your booked ticket in My Tickets.'
              : 'Tarif penerbangan live belum tersedia saat ini. Kamu tetap bisa upload tiket yang sudah dipesan di Tiket Saya.');
      setState(() {
        _searchError = msg;
        _results = null;
        _searching = false;
      });
    }
  }

  List<FlightOption> _filteredFlights() {
    final list = List<FlightOption>.from(_results ?? const []);
    if (_sortFilter == 'nonstop') {
      list.removeWhere((f) => f.stops > 0);
    }
    if (_sortFilter == 'cheapest') {
      list.sort((a, b) => a.price.compareTo(b.price));
    } else if (_sortFilter == 'fastest') {
      list.sort((a, b) =>
          (a.durationMinutes ?? 9999).compareTo(b.durationMinutes ?? 9999));
    }
    return list;
  }

  String _formatPrice(double price, String currency) =>
      NumberFormat.simpleCurrency(name: currency, decimalDigits: 0)
          .format(price);

  String _formatDuration(int? mins, bool isEn) {
    if (mins == null) return '-';
    final h = mins ~/ 60;
    final m = mins % 60;
    return isEn ? '${h}h ${m}m' : '${h}j ${m}m';
  }

  String _timeOnly(String raw) {
    final parts = raw.split('T');
    if (parts.length > 1 && parts[1].length >= 5) {
      return parts[1].substring(0, 5);
    }
    return raw.length >= 5 ? raw.substring(0, 5) : raw;
  }

  Future<void> _openFlightDetail(FlightOption flight) async {
    final l10n = AppLocalizations.of(context);
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final p = context.palette;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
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
              const SizedBox(height: 14),
              Row(
                children: [
                  const Cute3dAsset(
                    assetPath: NitikaraAssets.flight3d,
                    size: 46,
                    borderRadius: 12,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          flight.airline,
                          style: Theme.of(ctx).textTheme.titleMedium,
                        ),
                        Text(
                          '${flight.origin} -> ${flight.destination} · ${travelDate(_date)}',
                          style: Theme.of(ctx).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                  Text(
                    _formatPrice(flight.price, flight.currency),
                    style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                          color: p.coral,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: p.subtle,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.hairline),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _timeOnly(flight.departure),
                              style: Theme.of(ctx)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                            Text(flight.origin,
                                style: Theme.of(ctx).textTheme.bodySmall),
                          ],
                        ),
                        Column(
                          children: [
                            Text(
                              _formatDuration(flight.durationMinutes, isEn),
                              style: Theme.of(ctx).textTheme.labelMedium,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Container(width: 28, height: 1.5, color: p.strongBorder),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 6),
                                  child: Icon(Icons.flight_rounded,
                                      size: 16, color: p.coral),
                                ),
                                Container(width: 28, height: 1.5, color: p.strongBorder),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              flight.stops == 0
                                  ? l10n.nonStop
                                  : l10n.stopsCount(flight.stops),
                              style: Theme.of(ctx).textTheme.labelSmall,
                            ),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              _timeOnly(flight.arrival),
                              style: Theme.of(ctx)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                            Text(flight.destination,
                                style: Theme.of(ctx).textTheme.bodySmall),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Divider(),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(Icons.luggage_outlined, size: 17, color: p.mintFg),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isEn
                                ? 'Cabin: ${_cabin.toUpperCase()} · $_adults adult(s)'
                                : 'Kabin: ${_cabin.toUpperCase()} · $_adults dewasa',
                            style: Theme.of(ctx).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () async {
                  final ok = await AppDialogs.confirm(
                    ctx,
                    title: l10n.saveToMyTickets,
                    body: isEn
                        ? 'Save ${flight.airline} (${flight.origin} -> ${flight.destination}) to your trip boarding passes?'
                        : 'Simpan ${flight.airline} (${flight.origin} -> ${flight.destination}) ke daftar tiket perjalananmu?',
                    assetPath: NitikaraAssets.flight3d,
                  );
                  if (!ok || !ctx.mounted) return;
                  await widget.appState.addTripBooking(
                    TripBooking(
                      id: 'fl-${DateTime.now().microsecondsSinceEpoch}',
                      bookingType: 'flight',
                      title:
                          '${flight.airline} · ${flight.origin} -> ${flight.destination}',
                      provider: flight.airline,
                      originCode: flight.origin,
                      destinationCode: flight.destination,
                      departureTime: flight.departure.replaceFirst('T', ' '),
                      arrivalTime: flight.arrival.replaceFirst('T', ' '),
                      priceLocal: flight.price,
                      currencyLocal: flight.currency,
                    ),
                  );
                  if (!ctx.mounted) return;
                  Navigator.of(ctx).pop();
                  setState(() => _tabIndex = 1);
                },
                icon: const Icon(Icons.bookmark_add_outlined),
                label: Text(l10n.saveToMyTickets),
              ),
            ],
          ),
        ),
      ),
    );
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
        final flights = _filteredFlights();
        final today = DateUtils.dateOnly(DateTime.now());
        final dateStrip = List.generate(
          7,
          (i) => _date.subtract(const Duration(days: 2)).add(Duration(days: i)),
        ).where((d) => !d.isBefore(today)).toList();

        return Scaffold(
          backgroundColor: p.canvas,
          appBar: AppBar(
            title: Text(l10n.flightsTitle),
            actions: [
              IconButton(
                tooltip: l10n.uploadTicketOrHotel,
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => BookingUploadSheet(
                    appState: state,
                    initialType: 'flight',
                  ),
                ),
                icon: const Icon(Icons.add_circle_outline_rounded),
              ),
            ],
          ),
          body: Column(
            children: [
              // Clean Segmented Switcher (Search Flights | My Tickets & Hotels)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: p.subtle,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.hairline),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _FlightSegTab(
                          label: l10n.flightsSearchTab,
                          selected: _tabIndex == 0,
                          onTap: () => setState(() => _tabIndex = 0),
                        ),
                      ),
                      Expanded(
                        child: _FlightSegTab(
                          label:
                              '${l10n.myTicketsTab} (${state.bookings.length})',
                          selected: _tabIndex == 1,
                          onTap: () => setState(() => _tabIndex = 1),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: _tabIndex == 0
                    ? ListView(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                        children: [
                          // SkyLane-inspired Dark Editorial Route Swap Card
                          Container(
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              color: AppColors.inkPrimary,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(14),
                                        onTap: () =>
                                            _pickAirport(isDestination: false),
                                        child: Padding(
                                          padding: const EdgeInsets.all(4),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                l10n.fromLabel,
                                                style: TextStyle(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.65),
                                                  fontSize: 12,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                _origin.code,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 28,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: -0.5,
                                                ),
                                              ),
                                              Text(
                                                _origin.city,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.8),
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    Tooltip(
                                      message: isEn
                                          ? 'Swap airports'
                                          : 'Tukar bandara',
                                      child: InkWell(
                                        borderRadius:
                                            BorderRadius.circular(999),
                                        onTap: _swapAirports,
                                        child: Container(
                                          width: 44,
                                          height: 44,
                                          decoration: const BoxDecoration(
                                            color: AppColors.coralAccent,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.swap_horiz_rounded,
                                            color: Colors.white,
                                            size: 22,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(14),
                                        onTap: () =>
                                            _pickAirport(isDestination: true),
                                        child: Padding(
                                          padding: const EdgeInsets.all(4),
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.end,
                                            children: [
                                              Text(
                                                l10n.toLabel,
                                                style: TextStyle(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.65),
                                                  fontSize: 12,
                                                ),
                                              ),
                                              const SizedBox(height: 2),
                                              Text(
                                                _destination.code,
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 28,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: -0.5,
                                                ),
                                              ),
                                              Text(
                                                _destination.city,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                textAlign: TextAlign.end,
                                                style: TextStyle(
                                                  color: Colors.white
                                                      .withValues(alpha: 0.8),
                                                  fontSize: 12,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),

                          // 3-Column Interactive Flight Controls (Trip Type, Passengers, Date)
                          Row(
                            children: [
                              Expanded(
                                child: _ControlTile(
                                  icon: Icons.sync_alt_rounded,
                                  label:
                                      _roundTrip ? l10n.roundTrip : l10n.oneWay,
                                  onTap: () => setState(
                                      () => _roundTrip = !_roundTrip),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _ControlTile(
                                  icon: Icons.person_outline_rounded,
                                  label: l10n.adultsCount(_adults),
                                  onTap: () async {
                                    final picked = await showDialog<int>(
                                      context: context,
                                      builder: (ctx) => SimpleDialog(
                                        title: Text(l10n.passengersLabel),
                                        children: List.generate(
                                          9,
                                          (i) => SimpleDialogOption(
                                            onPressed: () =>
                                                Navigator.pop(ctx, i + 1),
                                            child: Text(l10n.adultsCount(i + 1)),
                                          ),
                                        ),
                                      ),
                                    );
                                    if (picked != null) {
                                      setState(() {
                                        _adults = picked;
                                        _results = null;
                                      });
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _ControlTile(
                                  icon: Icons.calendar_today_outlined,
                                  label: DateFormat('dd MMM').format(_date),
                                  onTap: _pickDate,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Horizontal 7-Day Date Strip (SkyLane Ref Image #3)
                          SizedBox(
                            height: 62,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: dateStrip.length,
                              separatorBuilder: (_, _) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (context, idx) {
                                final d = dateStrip[idx];
                                final selected = DateUtils.isSameDay(d, _date);
                                return InkWell(
                                  borderRadius: BorderRadius.circular(14),
                                  onTap: () => setState(() {
                                    _date = d;
                                    _results = null;
                                  }),
                                  child: AnimatedContainer(
                                    duration:
                                        const Duration(milliseconds: 160),
                                    width: 58,
                                    decoration: BoxDecoration(
                                      color: selected ? p.ink : p.subtle,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: selected ? p.ink : p.hairline,
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          DateFormat('EEE').format(d),
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: selected
                                                ? p.onInk.withValues(alpha: 0.78)
                                                : p.textSecondary,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          '${d.day}',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: selected
                                                ? p.onInk
                                                : p.textPrimary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Cabin Class & Search CTA
                          Row(
                            children: [
                              ChoiceChip(
                                label: Text(l10n.cabinEconomy),
                                selected: _cabin == 'economy',
                                onSelected: (_) =>
                                    setState(() => _cabin = 'economy'),
                              ),
                              const SizedBox(width: 8),
                              ChoiceChip(
                                label: Text(l10n.cabinBusiness),
                                selected: _cabin == 'business',
                                onSelected: (_) =>
                                    setState(() => _cabin = 'business'),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          LoadingElevatedButton(
                            isLoading: _searching,
                            label: l10n.searchFlightsAction,
                            loadingLabel: l10n.searchingFlights,
                            icon: Icons.flight_takeoff_rounded,
                            backgroundColor: p.coral,
                            foregroundColor: Colors.white,
                            onPressed: _searchFlights,
                          ),
                          const SizedBox(height: 18),

                          if (_searching) ...[
                            LiveLoadingPill(label: l10n.searchingFlights),
                            const SizedBox(height: 12),
                            const ShimmerBox(height: 112, borderRadius: 20),
                            const SizedBox(height: 12),
                            const ShimmerBox(height: 112, borderRadius: 20),
                          ] else if (_searchError != null) ...[
                            Container(
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: p.dangerBg,
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _searchError!,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: p.dangerFg),
                                  ),
                                  const SizedBox(height: 10),
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        setState(() => _tabIndex = 1),
                                    icon: const Icon(Icons.upload_file_rounded,
                                        size: 17),
                                    label: Text(l10n.uploadTicketOrHotel),
                                  ),
                                ],
                              ),
                            ),
                          ] else if (_results != null) ...[
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '${l10n.availableFlights} (${flights.length})',
                                    style:
                                        Theme.of(context).textTheme.titleMedium,
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: () => openGoogleMapsRoute(
                                    context,
                                    originLat: _destination.lat,
                                    originLng: _destination.lng,
                                    destinationLat: state.discoveryLat,
                                    destinationLng: state.discoveryLng,
                                  ),
                                  icon: const Icon(
                                    Icons.directions_outlined,
                                    size: 16,
                                  ),
                                  label: Text(
                                    isEn ? 'Airport -> Stay' : 'Bandara -> Hotel',
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                ('best', l10n.filterBest),
                                ('cheapest', l10n.filterCheapest),
                                ('fastest', l10n.filterFastest),
                                ('nonstop', l10n.filterNonStop),
                              ].map((pair) {
                                return ChoiceChip(
                                  label: Text(pair.$2),
                                  selected: _sortFilter == pair.$1,
                                  onSelected: (_) =>
                                      setState(() => _sortFilter = pair.$1),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 12),
                            if (flights.isEmpty)
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: p.subtle,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: p.hairline),
                                ),
                                child: Text(l10n.noFlightsFound),
                              )
                            else
                              ...List.generate(flights.length, (i) {
                                final f = flights[i];
                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: _FlightTicketCard(
                                    flight: f,
                                    isBest: i == 0,
                                    priceText:
                                        _formatPrice(f.price, f.currency),
                                    depTime: _timeOnly(f.departure),
                                    arrTime: _timeOnly(f.arrival),
                                    durationText:
                                        _formatDuration(f.durationMinutes, isEn),
                                    stopsText: f.stops == 0
                                        ? l10n.nonStop
                                        : l10n.stopsCount(f.stops),
                                    onTap: () => _openFlightDetail(f),
                                  ),
                                );
                              }),
                          ] else ...[
                            // Helpful empty discovery state with cute 3D plane
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: p.subtle,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: p.hairline),
                              ),
                              child: Row(
                                children: [
                                  const Cute3dAsset(
                                    assetPath: NitikaraAssets.flight3d,
                                    size: 62,
                                    borderRadius: 16,
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          '${_origin.code} -> ${_destination.code}',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleMedium,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          isEn
                                              ? 'Tap any airport code above to change your route, pick your date, then search live flights.'
                                              : 'Ketuk kode bandara di atas untuk ubah rute, pilih tanggal, lalu cari jadwal penerbangan live.',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      )
                    : _MyTicketsAndHotelsView(appState: state),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FlightSegTab extends StatelessWidget {
  const _FlightSegTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? p.elevated : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: selected ? Border.all(color: p.hairline) : null,
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontSize: 13,
                color: selected ? p.textPrimary : p.textSecondary,
              ),
        ),
      ),
    );
  }
}

class _ControlTile extends StatelessWidget {
  const _ControlTile({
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
      color: p.subtle,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: p.hairline),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
          child: Column(
            children: [
              Icon(icon, size: 18, color: p.textPrimary),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: p.textPrimary,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FlightTicketCard extends StatelessWidget {
  const _FlightTicketCard({
    required this.flight,
    required this.isBest,
    required this.priceText,
    required this.depTime,
    required this.arrTime,
    required this.durationText,
    required this.stopsText,
    required this.onTap,
  });

  final FlightOption flight;
  final bool isBest;
  final String priceText;
  final String depTime;
  final String arrTime;
  final String durationText;
  final String stopsText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return PressScaleCard(
      onTap: onTap,
      borderRadius: 20,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: p.elevated,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isBest ? p.coral : p.hairline,
            width: isBest ? 1.5 : 1,
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: p.subtle,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.flight_rounded, size: 18, color: p.coral),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    children: [
                      Flexible(
                        child: Text(
                          flight.airline,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                      ),
                      if (isBest) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: p.coralSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            'Best',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: p.coral,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Text(
                  priceText,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Divider(color: p.hairline),
            const SizedBox(height: 12),
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      depTime,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    Text(
                      flight.origin,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
                Expanded(
                  child: Column(
                    children: [
                      Icon(Icons.flight_takeoff_rounded,
                          size: 16, color: p.coral),
                      const SizedBox(height: 2),
                      Text(
                        '$durationText · $stopsText',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      arrTime,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    Text(
                      flight.destination,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _MyTicketsAndHotelsView extends StatelessWidget {
  const _MyTicketsAndHotelsView({required this.appState});

  final NitikaraAppState appState;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final bookings = appState.bookings;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      children: [
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => BookingUploadSheet(
                    appState: appState,
                    initialType: 'flight',
                  ),
                ),
                icon: const Icon(Icons.flight_takeoff_rounded, size: 18),
                label: Text(l10n.attachFlight),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  builder: (_) => BookingUploadSheet(
                    appState: appState,
                    initialType: 'hotel',
                  ),
                ),
                icon: const Icon(Icons.hotel_outlined, size: 18),
                label: Text(l10n.attachHotel),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (bookings.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: p.subtle,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: p.hairline),
            ),
            child: Column(
              children: [
                const Cute3dAsset(
                  assetPath: NitikaraAssets.itinerary3d,
                  size: 72,
                  borderRadius: 20,
                ),
                const SizedBox(height: 14),
                Text(
                  l10n.noTicketsYet,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.noTicketsHint,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          )
        else
          ...bookings.map((b) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _BoardingPassOrHotelCard(
                  booking: b,
                  onDelete: () async {
                    final ok = await AppDialogs.confirm(
                      context,
                      title: l10n.confirmDeleteBookingTitle,
                      body: l10n.confirmDeleteBookingBody(b.title),
                      confirmLabel: l10n.delete,
                      destructive: true,
                    );
                    if (ok) {
                      await appState.deleteTripBooking(b.id);
                    }
                  },
                ),
              )),
      ],
    );
  }
}

class _BoardingPassOrHotelCard extends StatelessWidget {
  const _BoardingPassOrHotelCard({
    required this.booking,
    required this.onDelete,
  });

  final TripBooking booking;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isFlight = booking.isFlight;
    return Container(
      decoration: BoxDecoration(
        color: p.elevated,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: booking.isAnchor ? p.coral : p.hairline,
          width: booking.isAnchor ? 1.5 : 1,
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 10, 14),
            decoration: BoxDecoration(
              color: isFlight ? AppColors.inkPrimary : p.subtle,
              borderRadius:
                  const BorderRadius.vertical(top: Radius.circular(21)),
            ),
            child: Row(
              children: [
                Cute3dAsset(
                  assetPath: isFlight
                      ? NitikaraAssets.flight3d
                      : NitikaraAssets.stay3d,
                  size: 40,
                  borderRadius: 11,
                  showBorder: false,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        booking.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: isFlight ? Colors.white : p.textPrimary,
                            ),
                      ),
                      if (booking.provider != null)
                        Text(
                          booking.provider!,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: isFlight
                                    ? Colors.white.withValues(alpha: 0.75)
                                    : p.textSecondary,
                              ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: AppLocalizations.of(context).delete,
                  onPressed: onDelete,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: isFlight
                        ? Colors.white.withValues(alpha: 0.8)
                        : p.dangerFg,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isFlight &&
                    booking.originCode != null &&
                    booking.destinationCode != null) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        booking.originCode!,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      Icon(Icons.flight_rounded, color: p.coral, size: 20),
                      Text(
                        booking.destinationCode!,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  children: [
                    if (booking.confirmationCode != null)
                      _MetaPill(
                        label: 'PNR ${booking.confirmationCode}',
                        highlight: true,
                      ),
                    if (booking.departureTime != null)
                      _MetaPill(label: booking.departureTime!),
                    if (booking.address != null && !isFlight)
                      _MetaPill(label: booking.address!),
                    if (booking.isAnchor)
                      const _MetaPill(label: 'Stay Anchor', highlight: true),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.label, this.highlight = false});

  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: highlight ? p.coralSoft : p.subtle,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: highlight ? p.coral : p.textPrimary,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _AirportSearchSheet extends StatefulWidget {
  const _AirportSearchSheet({
    required this.appState,
    required this.isDestination,
  });

  final NitikaraAppState appState;
  final bool isDestination;

  @override
  State<_AirportSearchSheet> createState() => _AirportSearchSheetState();
}

class _AirportSearchSheetState extends State<_AirportSearchSheet> {
  final _ctrl = TextEditingController();
  List<DiscoveryAirport> _items = DiscoveryAirport.popularCatalog;
  bool _loading = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    setState(() => _loading = true);
    try {
      final res = await widget.appState.searchAirports(
        query,
        nearAnchor: widget.isDestination,
      );
      if (mounted) {
        setState(() {
          _items = res;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isEn = Localizations.localeOf(context).languageCode == 'en';

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 16,
        ),
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * 0.72,
          child: Column(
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
              Text(
                widget.isDestination
                    ? l10n.selectDestAirport
                    : l10n.selectOriginAirport,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _ctrl,
                onChanged: _search,
                decoration: InputDecoration(
                  hintText: isEn
                      ? 'City, airport name, or IATA (e.g. CGK, KIX, SIN)'
                      : 'Kota, nama bandara, atau kode IATA (mis. CGK, KIX, SIN)',
                  prefixIcon: const Icon(Icons.search_rounded),
                ),
              ),
              const SizedBox(height: 12),
              if (_loading)
                LiveLoadingPill(label: l10n.loading)
              else
                Expanded(
                  child: ListView.separated(
                    itemCount: _items.length,
                    separatorBuilder: (_, _) => Divider(color: p.hairline),
                    itemBuilder: (context, idx) {
                      final a = _items[idx];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Container(
                          width: 48,
                          height: 42,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.subtle,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: p.hairline),
                          ),
                          child: Text(
                            a.code,
                            style: Theme.of(context)
                                .textTheme
                                .titleSmall
                                ?.copyWith(
                                  color: p.coral,
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                        ),
                        title: Text(a.name,
                            maxLines: 1, overflow: TextOverflow.ellipsis),
                        subtitle: Text(
                          a.distanceMeters != null
                              ? '${a.city} · ${(a.distanceMeters! / 1000).toStringAsFixed(1)} km'
                              : a.city,
                        ),
                        onTap: () => Navigator.of(context).pop(a),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
