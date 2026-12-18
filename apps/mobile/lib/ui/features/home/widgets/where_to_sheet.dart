import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../data/repositories/travel_repository.dart';
import '../../../core/app_state.dart';

class WhereToSheet extends StatefulWidget {
  const WhereToSheet({super.key, required this.appState});

  final NitikaraAppState appState;

  static Future<void> show(BuildContext context, NitikaraAppState appState) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => WhereToSheet(appState: appState),
    );
  }

  @override
  State<WhereToSheet> createState() => _WhereToSheetState();
}

class _WhereToSheetState extends State<WhereToSheet> {
  late final TextEditingController _queryCtrl;
  List<DestinationSuggestion> _places = [];
  DestinationSuggestion? _selectedPlace;
  bool _searching = false;
  String? _searchError;

  @override
  void initState() {
    super.initState();
    _queryCtrl = TextEditingController(text: widget.appState.stayQuery);
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  Future<void> _searchPlaces() async {
    if (_searching) return;
    final query = _queryCtrl.text.trim();
    if (query.length < 2) {
      setState(() {
        _places = [];
        _searchError = 'Masukkan minimal 2 huruf untuk mencari lokasi.';
      });
      return;
    }
    setState(() {
      _searching = true;
      _searchError = null;
    });
    try {
      final results = await widget.appState.suggestDestinations(query);
      if (!mounted) return;
      setState(() {
        _places = results;
        _searching = false;
        if (results.isEmpty) {
          _searchError = 'Lokasi "$query" tidak ditemukan.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _searchError = 'Gagal mencari lokasi. Periksa koneksi.';
      });
    }
  }

  Future<void> _useCurrentGps() async {
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    widget.appState.setStaySearchFilters(query: '');
    final ok = await widget.appState.syncDeviceGps();
    if (!mounted) return;
    if (ok) {
      nav.pop();
    } else {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'GPS perangkat belum aktif atau izin lokasi belum diberikan.',
          ),
        ),
      );
    }
  }

  Future<void> _apply() async {
    if (_searching) return;
    final nav = Navigator.of(context);
    final selected = _selectedPlace;
    if (selected != null) {
      widget.appState.setStaySearchFilters(query: '');
      setState(() => _searching = true);
      try {
        await widget.appState.selectSuggestedDestination(selected);
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _searching = false;
          _searchError = 'Gagal membuka lokasi. Coba lagi.';
        });
        return;
      }
    } else {
      widget.appState.setStaySearchFilters(query: _queryCtrl.text.trim());
    }
    if (mounted) nav.pop();
  }

  void _reset() {
    setState(() {
      _queryCtrl.clear();
      _places = [];
      _selectedPlace = null;
      _searchError = null;
    });
    widget.appState.setStaySearchFilters(query: '');
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 14, 20, 16 + bottomInset),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.85,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.strongBorder,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Ke mana berikutnya?',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: IconButton(
                      tooltip: 'Tutup',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _queryCtrl,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _searchPlaces(),
                      decoration: InputDecoration(
                        hintText: 'Cari kota, stasiun, atau homestay',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _queryCtrl.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Hapus kata kunci',
                                onPressed: () => setState(() {
                                  _queryCtrl.clear();
                                  _places = [];
                                  _selectedPlace = null;
                                }),
                                icon: const Icon(Icons.clear_rounded),
                              ),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 48,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size(52, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      onPressed: _searching ? null : _searchPlaces,
                      child: const Text('Cari'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Real GPS quick action card
              Material(
                color: AppColors.subtleSurface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: const BorderSide(color: AppColors.hairline),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _useCurrentGps,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppColors.inkPrimary,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.my_location_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Gunakan Lokasi GPS Saya Saat Ini',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              Text(
                                'Saat ini: ${widget.appState.rulesCheck.detectedCity} (${widget.appState.currentLat.toStringAsFixed(3)}, ${widget.appState.currentLng.toStringAsFixed(3)})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.inkPrimary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              if (_searching)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 18),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.inkPrimary),
                  ),
                )
              else if (_searchError != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    _searchError!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.dangerFg,
                        ),
                  ),
                )
              else if (_places.isNotEmpty)
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: _places.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, idx) {
                      final place = _places[idx];
                      final selected = _selectedPlace == place;
                      return Material(
                        color: selected
                            ? AppColors.coralSoft
                            : AppColors.subtleSurface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: selected
                                ? AppColors.inkPrimary
                                : AppColors.hairline,
                          ),
                        ),
                        child: ListTile(
                          leading: Icon(
                            Icons.location_on_outlined,
                            color: selected
                                ? AppColors.coralAccent
                                : AppColors.inkPrimary,
                          ),
                          title: Text(
                            place.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            place.displayName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          onTap: () => setState(() => _selectedPlace = place),
                        ),
                      );
                    },
                  ),
                )
              else
                Text(
                  'Ketik kota tujuan lalu tekan "Cari" untuk memuat lokasi live via OpenStreetMap, atau tekan "Tampilkan hasil" untuk menyaring penginapan di area ini.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),

              const SizedBox(height: 16),
              const Divider(),
              const SizedBox(height: 12),
              Row(
                children: [
                  SizedBox(
                    height: 48,
                    child: TextButton(
                      onPressed: _reset,
                      child: const Text(
                        'Reset',
                        style: TextStyle(
                          decoration: TextDecoration.underline,
                          color: AppColors.inkPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _searching ? null : _apply,
                      child: Text(
                        _selectedPlace != null
                            ? 'Buka ${_selectedPlace!.name}'
                            : 'Tampilkan hasil',
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
