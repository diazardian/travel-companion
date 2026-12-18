import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../data/services/api_client.dart';
import '../../../../domain/models/discovery_models.dart';
import '../../../core/app_state.dart';
import '../../../core/widgets/google_maps_route.dart';

String _money(double price, String currency) =>
    NumberFormat.simpleCurrency(name: currency).format(price);

String _distance(int meters) =>
    meters < 1000 ? '$meters m' : '${(meters / 1000).toStringAsFixed(1)} km';

String _error(Object error) =>
    error is ApiException ? error.message : 'Gagal mengambil data. Coba lagi.';

class DiscoverySection extends StatefulWidget {
  const DiscoverySection({super.key, required this.appState});
  final NitikaraAppState appState;

  @override
  State<DiscoverySection> createState() => _DiscoverySectionState();
}

class _DiscoverySectionState extends State<DiscoverySection> {
  Future<List<NearbyActivity>>? _activities;
  bool _expanded = false;
  Object? _location;

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;
    final location = (
      state.discoveryLat,
      state.discoveryLng,
      state.profile.homeCurrency,
      state.profile.preferredLang,
      state.activeTrip.id,
      state.activeTrip.startDate,
      state.activeTrip.endDate,
    );
    if (_location != location) {
      _location = location;
      if (_expanded) _activities = state.loadNearbyActivities();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          state.primaryStay == null
              ? 'Jelajahi ${state.discoveryCity}'
              : 'Sekitar anchor',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        if (state.primaryStay case final anchor?)
          Text(anchor.name, style: Theme.of(context).textTheme.bodyMedium),
        if (nuiteeExperiencesEnabled)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            leading: const Icon(Icons.local_activity_outlined),
            title: const Text('Atraksi dan aktivitas'),
            onExpansionChanged: (expanded) => setState(() {
              _expanded = expanded;
              if (expanded) _activities ??= state.loadNearbyActivities();
            }),
            children: [
              if (_activities != null)
                FutureBuilder<List<NearbyActivity>>(
                  future: _activities,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const LinearProgressIndicator();
                    }
                    if (snapshot.hasError) {
                      return ListTile(
                        title: Text(_error(snapshot.error!)),
                        trailing: TextButton(
                          onPressed: () => setState(
                            () => _activities = state.loadNearbyActivities(
                              retry: true,
                            ),
                          ),
                          child: const Text('Coba lagi'),
                        ),
                      );
                    }
                    final items = snapshot.data ?? [];
                    if (items.isEmpty) {
                      return const ListTile(
                        title: Text('Belum ada aktivitas dalam radius 5 km.'),
                      );
                    }
                    return Column(
                      children: items
                          .map(
                            (activity) => ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(activity.title),
                              subtitle: Text(
                                [
                                  if (activity.distanceMeters
                                      case final distance?)
                                    _distance(distance),
                                  if (activity.price case final price?)
                                    'Mulai ${_money(price, activity.currency)}',
                                ].join(' · '),
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () =>
                                  showNearbyActivity(context, state, activity),
                            ),
                          )
                          .toList(),
                    );
                  },
                ),
            ],
          ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.flight_outlined),
          title: Text(
            state.primaryStay == null
                ? 'Penerbangan ke tujuan'
                : 'Penerbangan ke sekitar anchor',
          ),
          subtitle: Text(state.discoveryCity),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (_) => _FlightSearchSheet(appState: state),
          ),
        ),
        const SizedBox(height: 16),
      ],
    );
  }
}

Future<void> showNearbyActivity(
  BuildContext context,
  NitikaraAppState appState,
  NearbyActivity activity,
) => showDialog<void>(
  context: context,
  builder: (context) => AlertDialog(
    title: Text(activity.title),
    content: SingleChildScrollView(
      child: Text(
        [
          if (activity.price case final price?)
            'Mulai ${_money(price, activity.currency)} ${activity.priceDescription}'
                .trim(),
          if (activity.rating case final rating?)
            'Rating ${rating.toStringAsFixed(1)}/5',
          if (activity.description.isNotEmpty) activity.description,
          if (activity.placeDetails.isNotEmpty) activity.placeDetails,
        ].join('\n\n'),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Tutup'),
      ),
      if (activity.lat != null && activity.lng != null)
        TextButton(
          onPressed: () => openGoogleMapsRoute(
            context,
            originLat: appState.discoveryLat,
            originLng: appState.discoveryLng,
            destinationLat: activity.lat!,
            destinationLng: activity.lng!,
            transit: false,
          ),
          child: const Text('Buka rute di Google Maps'),
        ),
    ],
  ),
);

class HotelRateButton extends StatelessWidget {
  const HotelRateButton({super.key, required this.appState});
  final NitikaraAppState appState;

  @override
  Widget build(BuildContext context) {
    final search = appState.hotelRateSearch;
    return Align(
      alignment: Alignment.centerLeft,
      child: OutlinedButton.icon(
        onPressed: appState.isBusy ? null : () => _selectDates(context),
        icon: const Icon(Icons.calendar_month_outlined),
        label: Text(
          search == null
              ? 'Cek harga hotel'
              : '${search.checkin} – ${search.checkout} · ${search.adults} dewasa',
        ),
      ),
    );
  }

  Future<void> _selectDates(BuildContext context) async {
    final today = DateUtils.dateOnly(DateTime.now());
    final end = DateTime(today.year + 1, today.month, today.day);
    final previous = appState.hotelRateSearch;
    final startDate = previous == null
        ? DateUtils.dateOnly(appState.activeTrip.startDate)
        : DateTime.parse(previous.checkin);
    final endDate = previous == null
        ? DateUtils.dateOnly(appState.activeTrip.endDate)
        : DateTime.parse(previous.checkout);
    final selection = await showDateRangePicker(
      context: context,
      firstDate: today,
      lastDate: end,
      initialDateRange:
          !startDate.isBefore(today) &&
              !endDate.isAfter(end) &&
              endDate.isAfter(startDate)
          ? DateTimeRange(start: startDate, end: endDate)
          : null,
      helpText: 'Tanggal menginap',
    );
    if (!context.mounted || selection == null) return;
    if (!selection.end.isAfter(selection.start)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pilih tanggal check-out setelah check-in.'),
        ),
      );
      return;
    }
    final adults = await showDialog<int>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Jumlah tamu dewasa'),
        children: List.generate(
          9,
          (index) => SimpleDialogOption(
            onPressed: () => Navigator.pop(context, index + 1),
            child: Text('${index + 1} dewasa'),
          ),
        ),
      ),
    );
    if (!context.mounted || adults == null) return;
    try {
      await appState.searchHotelRates((
        checkin: travelDate(selection.start),
        checkout: travelDate(selection.end),
        adults: adults,
      ));
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(_error(error))));
      }
    }
  }
}

class _FlightSearchSheet extends StatefulWidget {
  const _FlightSearchSheet({required this.appState});
  final NitikaraAppState appState;

  @override
  State<_FlightSearchSheet> createState() => _FlightSearchSheetState();
}

class _FlightSearchSheetState extends State<_FlightSearchSheet> {
  DiscoveryAirport? _origin;
  DiscoveryAirport? _destination;
  late DateTime _date;
  int _adults = 1;
  Future<List<FlightOption>>? _results;

  @override
  void initState() {
    super.initState();
    final today = DateUtils.dateOnly(DateTime.now());
    final start = DateUtils.dateOnly(widget.appState.activeTrip.startDate);
    _date = !start.isBefore(today) && !start.isAfter(_lastDate(today))
        ? start
        : today;
  }

  DateTime _lastDate(DateTime today) =>
      DateTime(today.year, today.month + 11, today.day);

  Future<void> _chooseAirport({required bool destination}) async {
    final airport = await showDialog<DiscoveryAirport>(
      context: context,
      builder: (_) =>
          _AirportPicker(appState: widget.appState, destination: destination),
    );
    if (!mounted || airport == null) return;
    setState(() {
      if (destination) {
        _destination = airport;
      } else {
        _origin = airport;
      }
      _results = null;
    });
  }

  Future<void> _chooseDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      firstDate: today,
      lastDate: _lastDate(today),
      initialDate: _date,
    );
    if (!mounted || date == null) return;
    setState(() {
      _date = date;
      _results = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final destination = _destination;
    final origin = _origin;
    final ready =
        origin != null &&
        destination != null &&
        origin.code != destination.code;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: FractionallySizedBox(
        heightFactor: 0.9,
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Text(
                'Penerbangan sekali jalan',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              ListTile(
                title: const Text('Bandara asal'),
                subtitle: Text(origin?.label ?? 'Pilih bandara asal'),
                trailing: const Icon(Icons.search),
                onTap: () => _chooseAirport(destination: false),
              ),
              ListTile(
                title: const Text('Bandara kedatangan'),
                subtitle: Text(
                  destination?.label ??
                      'Cari di sekitar ${widget.appState.discoveryCity}',
                ),
                trailing: const Icon(Icons.search),
                onTap: () => _chooseAirport(destination: true),
              ),
              ListTile(
                title: const Text('Tanggal berangkat'),
                subtitle: Text(travelDate(_date)),
                trailing: const Icon(Icons.date_range),
                onTap: _chooseDate,
              ),
              ListTile(
                title: const Text('Penumpang dewasa'),
                trailing: DropdownButton<int>(
                  value: _adults,
                  items: List.generate(
                    9,
                    (i) =>
                        DropdownMenuItem(value: i + 1, child: Text('${i + 1}')),
                  ),
                  onChanged: (adults) => setState(() {
                    _adults = adults!;
                    _results = null;
                  }),
                ),
              ),
              if (origin != null && destination != null && !ready)
                const Text('Pilih bandara asal dan kedatangan yang berbeda.'),
              FilledButton(
                onPressed: ready
                    ? () => setState(() {
                        _results = widget.appState.searchFlights(
                          origin,
                          destination,
                          _date,
                          _adults,
                        );
                      })
                    : null,
                child: const Text('Cari penerbangan'),
              ),
              if (_results != null)
                FutureBuilder<List<FlightOption>>(
                  future: _results,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState != ConnectionState.done) {
                      return const LinearProgressIndicator();
                    }
                    if (snapshot.hasError) {
                      return ListTile(title: Text(_error(snapshot.error!)));
                    }
                    final items = snapshot.data ?? [];
                    if (items.isEmpty) {
                      return const ListTile(
                        title: Text('Penerbangan belum ditemukan.'),
                      );
                    }
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (destination?.distanceMeters case final distance?)
                          ListTile(
                            title: Text(
                              '${destination!.code} · ${_distance(distance)} ke lokasi tujuan',
                            ),
                            trailing: IconButton(
                              tooltip: 'Buka rute di Google Maps',
                              icon: const Icon(Icons.directions_outlined),
                              onPressed: () => openGoogleMapsRoute(
                                context,
                                originLat: destination.lat,
                                originLng: destination.lng,
                                destinationLat: widget.appState.discoveryLat,
                                destinationLng: widget.appState.discoveryLng,
                              ),
                            ),
                          ),
                        ...items.map(
                          (flight) => ListTile(
                            title: Text(
                              '${flight.origin} → ${flight.destination}${flight.airline.isEmpty ? '' : ' · ${flight.airline}'}',
                            ),
                            subtitle: Text(
                              [
                                '${flight.departure.replaceFirst('T', ' ')} → ${flight.arrival.replaceFirst('T', ' ')}',
                                if (flight.durationMinutes case final minutes?)
                                  '${minutes ~/ 60} j ${minutes % 60} m',
                                flight.stops == 0
                                    ? 'Langsung'
                                    : '${flight.stops} transit',
                              ].join('\n'),
                            ),
                            trailing: Text(
                              _money(flight.price, flight.currency),
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AirportPicker extends StatefulWidget {
  const _AirportPicker({required this.appState, required this.destination});
  final NitikaraAppState appState;
  final bool destination;

  @override
  State<_AirportPicker> createState() => _AirportPickerState();
}

class _AirportPickerState extends State<_AirportPicker> {
  late final TextEditingController _query;
  Future<List<DiscoveryAirport>>? _results;

  @override
  void initState() {
    super.initState();
    _query = TextEditingController(
      text: widget.destination ? widget.appState.discoveryCity : '',
    );
    if (_query.text.trim().length >= 2) _results = _search();
  }

  Future<List<DiscoveryAirport>> _search() => widget.appState.searchAirports(
    _query.text.trim(),
    nearAnchor: widget.destination,
  );

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.destination ? 'Bandara kedatangan' : 'Bandara asal'),
    content: SizedBox(
      width: double.maxFinite,
      height: 300,
      child: Column(
        children: [
          TextField(
            controller: _query,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(
              labelText: 'Nama kota, bandara, atau kode IATA',
              suffixIcon: IconButton(
                tooltip: 'Cari bandara',
                icon: const Icon(Icons.search),
                onPressed: _submit,
              ),
            ),
          ),
          if (_results != null)
            Expanded(
              child: FutureBuilder<List<DiscoveryAirport>>(
                future: _results,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text(_error(snapshot.error!)));
                  }
                  final airports = snapshot.data ?? [];
                  if (airports.isEmpty) {
                    return const Center(
                      child: Text('Bandara belum ditemukan.'),
                    );
                  }
                  return ListView.builder(
                    itemCount: airports.length,
                    itemBuilder: (context, index) {
                      final airport = airports[index];
                      return ListTile(
                        title: Text(airport.label),
                        subtitle: Text(
                          airport.distanceMeters == null
                              ? airport.city
                              : '${airport.city} · ${_distance(airport.distanceMeters!)}',
                        ),
                        onTap: () => Navigator.pop(context, airport),
                      );
                    },
                  );
                },
              ),
            ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Batal'),
      ),
    ],
  );

  void _submit() {
    if (_query.text.trim().length < 2) return;
    setState(() => _results = _search());
  }
}
