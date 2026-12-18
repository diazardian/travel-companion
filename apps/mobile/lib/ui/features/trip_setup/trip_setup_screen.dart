import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../domain/models/trip_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';
import '../../core/widgets/app_dialogs.dart';

/// Guided Trip Setup Hub supporting both:
/// 1. Travelers who ALREADY have an itinerary / booked flight / booked hotel (upload + template import + anchor setup)
/// 2. Travelers who DON'T have a plan yet (budget estimator + explore stays/attractions/flights OR AI plan generator)
class TripSetupScreen extends StatefulWidget {
  const TripSetupScreen({super.key, required this.appState});

  final NitikaraAppState appState;

  @override
  State<TripSetupScreen> createState() => _TripSetupScreenState();
}

class _TripSetupScreenState extends State<TripSetupScreen> {
  // null = chooser, 'has_plan', 'no_plan'
  String? _selectedPath;
  String _importFormat = 'csv';
  final _importCtrl = TextEditingController();
  final _destCtrl = TextEditingController();
  int _days = 4;
  int _travelers = 1;
  String _style = 'comfort'; // backpacker | comfort | boutique
  bool _importing = false;

  static const _csvTemplate = '''day,time,category,title,location,cost,notes
1,09:30,flight,Arrive at Airport,Kansai Airport (KIX),2200,Pick up transit IC card
1,14:00,stay,Hotel Check-in,Higashiyama Kyoto,0,Primary Stay Anchor
1,18:30,food,Local Dinner Walk,Gion District,1500,Try local ramen
2,08:30,activity,Morning Landmark Visit,Fushimi Inari,0,Arrive early''';

  static const _jsonTemplate = '''{
  "items": [
    {"dayNumber": 1, "startTime": "09:30", "category": "flight", "title": "Arrive at Airport", "locationName": "Airport"},
    {"dayNumber": 1, "startTime": "14:00", "category": "stay", "title": "Hotel Check-in", "locationName": "City Center"},
    {"dayNumber": 1, "startTime": "18:30", "category": "food", "title": "Neighborhood Dinner", "locationName": "Old Town"}
  ]
}''';

  @override
  void initState() {
    super.initState();
    _destCtrl.text = widget.appState.rulesCheck.detectedCity;
  }

  @override
  void dispose() {
    _importCtrl.dispose();
    _destCtrl.dispose();
    super.dispose();
  }

  String _fmtNum(double v) => NumberFormat('#,##0', 'en_US').format(v.round());

  Future<void> _pickItineraryFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['json', 'csv', 'txt', 'md'],
      );
      if (files.isEmpty) return;
      final file = files.first;
      final content = await file.xFile.readAsString();
      if (content.isNotEmpty && mounted) {
        final ext = (file.extension ?? '').toLowerCase();
        setState(() {
          if (ext == 'json') _importFormat = 'json';
          if (ext == 'csv') _importFormat = 'csv';
          if (ext == 'txt' || ext == 'md') _importFormat = 'text';
          _importCtrl.text = content;
        });
      }
    } catch (_) {
      if (mounted) {
        final isEn = Localizations.localeOf(context).languageCode == 'en';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isEn
                  ? 'Unable to read selected file. You can paste the text directly below.'
                  : 'Tidak dapat membaca file. Kamu bisa langsung menempel teksnya di bawah.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _runImport() async {
    final l10n = AppLocalizations.of(context);
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final text = _importCtrl.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEn
                ? 'Paste your itinerary or copy our sample template first.'
                : 'Tempel jadwal itinerary atau gunakan contoh template terlebih dulu.',
          ),
        ),
      );
      return;
    }

    var replace = false;
    if (widget.appState.itinerary.isNotEmpty) {
      replace = await AppDialogs.confirm(
        context,
        title: isEn ? 'Replace existing itinerary?' : 'Ganti itinerary lama?',
        body: isEn
            ? 'Tap Confirm to replace your existing ${widget.appState.itinerary.length} item(s), or Cancel to append new stops.'
            : 'Ketuk Konfirmasi untuk mengganti ${widget.appState.itinerary.length} agenda lama, atau Batal untuk menambahkan di bawahnya.',
        confirmLabel: l10n.confirm,
        cancelLabel: isEn ? 'Append instead' : 'Tambahkan saja',
      );
    }

    setState(() => _importing = true);
    try {
      final count = await widget.appState.importItinerary(
        format: _importFormat,
        content: text,
        replaceExisting: replace,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEn
                ? 'Imported $count itinerary stop(s) into your trip!'
                : 'Berhasil mengimpor $count agenda ke itinerary trip!',
          ),
        ),
      );
      setState(() => _importCtrl.clear());
    } catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(err.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _importing = false);
    }
  }

  Future<void> _openAddBookingModal(String bookingType) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BookingUploadSheet(
        appState: widget.appState,
        initialType: bookingType,
      ),
    );
  }

  Future<void> _askAiToBuildPlan() async {
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final dest = _destCtrl.text.trim().isEmpty
        ? widget.appState.rulesCheck.detectedCity
        : _destCtrl.text.trim();
    final estimatedTotalHome = _estimateBudgetHome();
    await widget.appState.updateActiveTrip(
      title: isEn ? '$dest $_days-Day Trip' : 'Liburan $dest $_days Hari',
      destinationCity: dest,
      startDate: DateTime.now(),
      endDate: DateTime.now().add(Duration(days: _days - 1)),
      totalBudgetHome: estimatedTotalHome,
      travelersCount: _travelers,
    );
    final prompt = isEn
        ? 'Build a complete $_days-day $_style itinerary for $_travelers traveler(s) in $dest with an estimated total budget around ${_fmtNum(estimatedTotalHome)} ${widget.appState.profile.homeCurrency}, including meals, transit tips, and highlights.'
        : 'Tolong buatkan itinerary lengkap $_days hari gaya $_style untuk $_travelers orang di $dest dengan perkiraan total budget sekitar ${_fmtNum(estimatedTotalHome)} ${widget.appState.profile.homeCurrency}, lengkap dengan makan, transit, dan tempat seru.';
    if (!mounted) return;
    context.go('/companion');
    widget.appState.askCompanion(prompt);
  }

  double _estimateBudgetHome() {
    // Realistic base daily estimate per traveler in IDR, then converted if homeCurrency != IDR
    final dailyIdr = switch (_style) {
      'backpacker' => 950000.0,
      'boutique' => 3200000.0,
      _ => 1850000.0,
    };
    final home = widget.appState.profile.homeCurrency;
    final factor = switch (home) {
      'IDR' => 1.0,
      'USD' => 1 / 16200.0,
      'SGD' => 1 / 12100.0,
      'MYR' => 1 / 3650.0,
      'THB' => 1 / 470.0,
      'EUR' => 1 / 17400.0,
      _ => 1 / 16200.0,
    };
    return dailyIdr * factor * _days * _travelers;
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
        return Scaffold(
          backgroundColor: p.canvas,
          appBar: AppBar(
            title: Text(l10n.tripSetupTitle),
            leading: IconButton(
              tooltip: l10n.back,
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () {
                if (_selectedPath != null) {
                  setState(() => _selectedPath = null);
                } else {
                  context.pop();
                }
              },
            ),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              if (_selectedPath == null) ...[
                Text(
                  l10n.tripSetupSubtitle,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 18),
                _PathChoiceCard(
                  assetPath: NitikaraAssets.itinerary3d,
                  title: l10n.hasPlanTitle,
                  subtitle: l10n.hasPlanSubtitle,
                  badge: isEn ? 'Upload & Anchor' : 'Upload & Anchor',
                  onTap: () => setState(() => _selectedPath = 'has_plan'),
                ),
                const SizedBox(height: 14),
                _PathChoiceCard(
                  assetPath: NitikaraAssets.companion3d,
                  title: l10n.noPlanTitle,
                  subtitle: l10n.noPlanSubtitle,
                  badge: isEn ? 'AI & Discover' : 'AI & Jelajah',
                  onTap: () => setState(() => _selectedPath = 'no_plan'),
                ),
                const SizedBox(height: 22),
                // Live status summary of what's already attached to the trip
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.subtle,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.tripReadiness,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 10),
                      _ReadinessRow(
                        icon: Icons.event_note_outlined,
                        label: l10n.itineraryTitle,
                        status: '${state.itinerary.length} ${isEn ? 'stops' : 'agenda'}',
                        ready: state.itinerary.isNotEmpty,
                      ),
                      const SizedBox(height: 8),
                      _ReadinessRow(
                        icon: Icons.flight_takeoff_rounded,
                        label: l10n.flightsTitle,
                        status:
                            '${state.flightBookings.length} ${isEn ? 'ticket(s)' : 'tiket'}',
                        ready: state.flightBookings.isNotEmpty,
                      ),
                      const SizedBox(height: 8),
                      _ReadinessRow(
                        icon: Icons.home_work_outlined,
                        label: 'Stay Anchor',
                        status: state.primaryStay?.name ??
                            (isEn ? 'Not set yet' : 'Belum dipilih'),
                        ready: state.primaryStay != null,
                      ),
                    ],
                  ),
                ),
              ] else if (_selectedPath == 'has_plan') ...[
                // Section 1: Attach booked flight tickets & hotels (auto-anchor)
                Text(
                  l10n.attachBookingsTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  isEn
                      ? 'Upload flight tickets and hotels you booked anywhere. Your booked hotel can be pinned right away as your Stay Anchor.'
                      : 'Upload tiket pesawat dan hotel yang sudah kamu pesan di mana saja. Hotel yang kamu upload bisa langsung jadi Stay Anchor.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _openAddBookingModal('flight'),
                        icon: const Icon(Icons.flight_takeoff_rounded, size: 18),
                        label: Text(
                          l10n.attachFlight,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _openAddBookingModal('hotel'),
                        icon: const Icon(Icons.hotel_outlined, size: 18),
                        label: Text(
                          l10n.attachHotel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // Section 2: Upload / Import Itinerary with provided template
                Text(
                  l10n.importItineraryTitle,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  l10n.importItineraryHint,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('CSV'),
                      selected: _importFormat == 'csv',
                      onSelected: (_) => setState(() => _importFormat = 'csv'),
                    ),
                    ChoiceChip(
                      label: const Text('JSON'),
                      selected: _importFormat == 'json',
                      onSelected: (_) => setState(() => _importFormat = 'json'),
                    ),
                    ChoiceChip(
                      label: Text(isEn ? 'Free Text' : 'Teks Bebas'),
                      selected: _importFormat == 'text',
                      onSelected: (_) => setState(() => _importFormat = 'text'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton.icon(
                      onPressed: _pickItineraryFile,
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: Text(l10n.uploadFile),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        final tpl = _importFormat == 'json'
                            ? _jsonTemplate
                            : _csvTemplate;
                        setState(() => _importCtrl.text = tpl);
                        try {
                          await Clipboard.setData(ClipboardData(text: tpl));
                        } catch (_) {}
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(l10n.templateCopied)),
                          );
                        }
                      },
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: Text(l10n.copyTemplate),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _importCtrl,
                  maxLines: 7,
                  decoration: InputDecoration(
                    hintText: _importFormat == 'json'
                        ? _jsonTemplate
                        : _csvTemplate,
                    alignLabelWithHint: true,
                  ),
                ),
                const SizedBox(height: 14),
                LoadingElevatedButton(
                  isLoading: _importing,
                  label: l10n.importNow,
                  loadingLabel: l10n.saving,
                  icon: Icons.check_circle_outline_rounded,
                  onPressed: _runImport,
                ),
              ] else ...[
                // Path B: No plan yet -> Budget Estimator + AI Builder + Explore shortcuts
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
                            assetPath: NitikaraAssets.wallet3d,
                            size: 48,
                            borderRadius: 14,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.budgetEstimateTitle,
                                  style: Theme.of(context).textTheme.titleMedium,
                                ),
                                Text(
                                  isEn
                                      ? 'Illustrative estimate based on trip length & style'
                                      : 'Perkiraan awal berdasarkan durasi dan gaya liburan',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _destCtrl,
                        decoration: InputDecoration(
                          labelText: isEn ? 'Destination City' : 'Kota Tujuan',
                          prefixIcon: const Icon(Icons.place_outlined),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: _StepperBox(
                              label: isEn ? 'Days' : 'Durasi (Hari)',
                              value: '$_days',
                              onMinus: _days > 1
                                  ? () => setState(() => _days--)
                                  : null,
                              onPlus: _days < 30
                                  ? () => setState(() => _days++)
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _StepperBox(
                              label: l10n.passengersLabel,
                              value: '$_travelers',
                              onMinus: _travelers > 1
                                  ? () => setState(() => _travelers--)
                                  : null,
                              onPlus: _travelers < 12
                                  ? () => setState(() => _travelers++)
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ('backpacker', isEn ? 'Backpacker' : 'Hemat'),
                          ('comfort', isEn ? 'Comfort' : 'Nyaman'),
                          ('boutique', isEn ? 'Boutique' : 'Butik'),
                        ].map((pair) {
                          return ChoiceChip(
                            label: Text(pair.$2),
                            selected: _style == pair.$1,
                            onSelected: (_) => setState(() => _style = pair.$1),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 12),
                      Text(
                        isEn ? 'Estimated Total' : 'Perkiraan Total',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        '${_fmtNum(_estimateBudgetHome())} ${state.profile.homeCurrency}',
                        style: Theme.of(context)
                            .textTheme
                            .headlineMedium
                            ?.copyWith(
                              color: p.coral,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                LoadingElevatedButton(
                  isLoading: state.isSavingTrip,
                  label: l10n.buildWithAi,
                  loadingLabel: l10n.loading,
                  icon: Icons.forum_rounded,
                  backgroundColor: p.coral,
                  foregroundColor: Colors.white,
                  onPressed: _askAiToBuildPlan,
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => context.go('/home'),
                  icon: const Icon(Icons.explore_outlined),
                  label: Text(l10n.exploreFirst),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () => context.push('/flights'),
                  icon: const Icon(Icons.flight_takeoff_rounded),
                  label: Text(l10n.searchFlightsAction),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _PathChoiceCard extends StatelessWidget {
  const _PathChoiceCard({
    required this.assetPath,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.onTap,
  });

  final String assetPath;
  final String title;
  final String subtitle;
  final String badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.elevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: p.hairline),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Cute3dAsset(assetPath: assetPath, size: 64, borderRadius: 18),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      badge,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: p.coral,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, color: p.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReadinessRow extends StatelessWidget {
  const _ReadinessRow({
    required this.icon,
    required this.label,
    required this.status,
    required this.ready,
  });

  final IconData icon;
  final String label;
  final String status;
  final bool ready;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Row(
      children: [
        Icon(icon, size: 18, color: ready ? p.mintFg : p.textMuted),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        Text(
          status,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: ready ? p.mintFg : p.textMuted,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

class _StepperBox extends StatelessWidget {
  const _StepperBox({
    required this.label,
    required this.value,
    this.onMinus,
    this.onPlus,
  });

  final String label;
  final String value;
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: p.canvas,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onMinus,
                icon: const Icon(Icons.remove_circle_outline_rounded, size: 20),
              ),
              Text(
                value,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: onPlus,
                icon: const Icon(Icons.add_circle_outline_rounded, size: 20),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Reusable modal sheet to upload/paste or enter a Flight Ticket or Booked Hotel.
class BookingUploadSheet extends StatefulWidget {
  const BookingUploadSheet({
    super.key,
    required this.appState,
    this.initialType = 'flight',
  });

  final NitikaraAppState appState;
  final String initialType;

  @override
  State<BookingUploadSheet> createState() => _BookingUploadSheetState();
}

class _BookingUploadSheetState extends State<BookingUploadSheet> {
  late String _type;
  final _rawCtrl = TextEditingController();
  final _titleCtrl = TextEditingController();
  final _providerCtrl = TextEditingController();
  final _pnrCtrl = TextEditingController();
  final _originCtrl = TextEditingController();
  final _destCtrl = TextEditingController();
  final _timeCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  bool _setAsAnchor = true;
  bool _parsing = false;
  bool _saving = false;
  String? _attachmentName;

  @override
  void initState() {
    super.initState();
    _type = widget.initialType;
  }

  @override
  void dispose() {
    _rawCtrl.dispose();
    _titleCtrl.dispose();
    _providerCtrl.dispose();
    _pnrCtrl.dispose();
    _originCtrl.dispose();
    _destCtrl.dispose();
    _timeCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['txt', 'json', 'csv', 'pdf', 'png', 'jpg'],
      );
      if (files.isEmpty) return;
      final file = files.first;
      setState(() => _attachmentName = file.name);
      if (const ['txt', 'json', 'csv']
          .contains((file.extension ?? '').toLowerCase())) {
        final content = await file.xFile.readAsString();
        if (content.isNotEmpty) {
          _rawCtrl.text = content;
          await _autoExtract();
        }
      } else if (_titleCtrl.text.trim().isEmpty) {
        _titleCtrl.text = file.name.replaceAll(RegExp(r'\.[^.]+$'), '');
      }
    } catch (_) {}
  }

  Future<void> _autoExtract() async {
    final raw = _rawCtrl.text.trim();
    if (raw.length < 4 || _parsing) return;
    setState(() => _parsing = true);
    try {
      final parsed = await widget.appState.parseBookingDocument(
        bookingType: _type,
        rawText: raw,
      );
      if (!mounted) return;
      if (parsed['title'] is String) _titleCtrl.text = parsed['title'] as String;
      if (parsed['provider'] is String) {
        _providerCtrl.text = parsed['provider'] as String;
      }
      if (parsed['confirmationCode'] is String) {
        _pnrCtrl.text = parsed['confirmationCode'] as String;
      }
      if (parsed['originCode'] is String) {
        _originCtrl.text = parsed['originCode'] as String;
      }
      if (parsed['destinationCode'] is String) {
        _destCtrl.text = parsed['destinationCode'] as String;
      }
      if (parsed['departureTime'] is String) {
        _timeCtrl.text = parsed['departureTime'] as String;
      }
      if (parsed['address'] is String) {
        _addressCtrl.text = parsed['address'] as String;
      }
      setState(() {});
    } finally {
      if (mounted) setState(() => _parsing = false);
    }
  }

  Future<void> _save() async {
    final title = _titleCtrl.text.trim();
    if (title.isEmpty || _saving) return;
    setState(() => _saving = true);
    try {
      await widget.appState.addTripBooking(
        TripBooking(
          id: 'bk-${DateTime.now().microsecondsSinceEpoch}',
          bookingType: _type,
          title: title,
          provider: _providerCtrl.text.trim().isEmpty
              ? null
              : _providerCtrl.text.trim(),
          confirmationCode:
              _pnrCtrl.text.trim().isEmpty ? null : _pnrCtrl.text.trim().toUpperCase(),
          originCode: _originCtrl.text.trim().isEmpty
              ? null
              : _originCtrl.text.trim().toUpperCase(),
          destinationCode: _destCtrl.text.trim().isEmpty
              ? null
              : _destCtrl.text.trim().toUpperCase(),
          departureTime:
              _timeCtrl.text.trim().isEmpty ? null : _timeCtrl.text.trim(),
          address: _addressCtrl.text.trim().isEmpty
              ? widget.appState.rulesCheck.detectedCity
              : _addressCtrl.text.trim(),
          lat: widget.appState.currentLat,
          lng: widget.appState.currentLng,
          currencyLocal: widget.appState.liveRate.base,
          attachmentName: _attachmentName,
          isAnchor: _type == 'hotel' && _setAsAnchor,
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final p = context.palette;

    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          16,
          20,
          MediaQuery.viewInsetsOf(context).bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      l10n.uploadTicketOrHotel,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: l10n.close,
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(l10n.flightsTitle),
                    selected: _type == 'flight',
                    onSelected: (_) => setState(() => _type = 'flight'),
                  ),
                  ChoiceChip(
                    label: Text(isEn ? 'Hotel / Stay' : 'Hotel / Penginapan'),
                    selected: _type == 'hotel',
                    onSelected: (_) => setState(() => _type = 'hotel'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _rawCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  hintText: l10n.pasteTicketHint,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickFile,
                    icon: const Icon(Icons.attach_file_rounded, size: 17),
                    label: Text(
                      _attachmentName ?? (isEn ? 'Attach file' : 'Pilih file'),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _parsing ? null : _autoExtract,
                    icon: _parsing
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_fix_high_rounded, size: 17),
                    label: Text(l10n.parseWithAi),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: _type == 'flight'
                      ? (isEn ? 'Flight Title (e.g. GA 880 CGK -> KIX)' : 'Judul Penerbangan (mis. GA 880 CGK -> KIX)')
                      : (isEn ? 'Hotel / Homestay Name' : 'Nama Hotel / Homestay'),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _pnrCtrl,
                      decoration: InputDecoration(
                        labelText: isEn ? 'Booking / PNR Code' : 'Kode Booking / PNR',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _providerCtrl,
                      decoration: InputDecoration(
                        labelText: _type == 'flight'
                            ? (isEn ? 'Airline' : 'Maskapai')
                            : (isEn ? 'Platform (Airbnb, etc)' : 'Platform (Airbnb, dll)'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (_type == 'flight') ...[
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _originCtrl,
                        decoration: InputDecoration(
                          labelText: '${l10n.fromLabel} (IATA)',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _destCtrl,
                        decoration: InputDecoration(
                          labelText: '${l10n.toLabel} (IATA)',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _timeCtrl,
                  decoration: InputDecoration(
                    labelText: isEn ? 'Departure Date & Time' : 'Tanggal & Jam Berangkat',
                  ),
                ),
              ] else ...[
                TextField(
                  controller: _addressCtrl,
                  decoration: InputDecoration(
                    labelText: isEn ? 'Hotel Address / Area' : 'Alamat / Area Hotel',
                  ),
                ),
                const SizedBox(height: 6),
                SwitchListTile.adaptive(
                  contentPadding: EdgeInsets.zero,
                  activeTrackColor: p.coral,
                  value: _setAsAnchor,
                  onChanged: (v) => setState(() => _setAsAnchor = v),
                  title: Text(
                    l10n.setAsStayAnchor,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              LoadingElevatedButton(
                isLoading: _saving,
                label: l10n.save,
                loadingLabel: l10n.saving,
                onPressed: _save,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
