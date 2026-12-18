import 'package:flutter/material.dart';
import '../../../../app/theme/app_colors.dart';
import '../../../../data/repositories/travel_repository.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../core/app_state.dart';
import '../../../core/widgets/app_dialogs.dart';

class WhereToSheet extends StatefulWidget {
  const WhereToSheet({super.key, required this.appState});

  final NitikaraAppState appState;

  static Future<void> show(BuildContext context, NitikaraAppState appState) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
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
  bool _syncingGps = false;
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
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final query = _queryCtrl.text.trim();
    if (query.length < 2) {
      setState(() {
        _places = [];
        _searchError = isEn
            ? 'Enter at least 2 characters to search.'
            : 'Masukkan minimal 2 huruf untuk mencari lokasi.';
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
          _searchError = isEn
              ? 'Location "$query" not found.'
              : 'Lokasi "$query" tidak ditemukan.';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _searching = false;
        _searchError = isEn
            ? 'Could not search location. Check connection.'
            : 'Gagal mencari lokasi. Periksa koneksi.';
      });
    }
  }

  Future<void> _useCurrentGps() async {
    if (_syncingGps) return;
    setState(() => _syncingGps = true);
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = AppLocalizations.of(context);
    widget.appState.setStaySearchFilters(query: '');
    final ok = await widget.appState.syncDeviceGps();
    if (!mounted) return;
    setState(() => _syncingGps = false);
    if (ok) {
      nav.pop();
    } else {
      messenger.showSnackBar(SnackBar(content: Text(l10n.gpsUnavailable)));
    }
  }

  Future<void> _apply() async {
    if (_searching) return;
    final isEn = Localizations.localeOf(context).languageCode == 'en';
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
          _searchError = isEn
              ? 'Failed to open location. Please retry.'
              : 'Gagal membuka lokasi. Coba lagi.';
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
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isEn = Localizations.localeOf(context).languageCode == 'en';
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
                      l10n.whereNext,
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
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _queryCtrl,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _searchPlaces(),
                      decoration: InputDecoration(
                        hintText: l10n.searchStayOrArea,
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _queryCtrl.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: l10n.reset,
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
                        minimumSize: const Size(64, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                      ),
                      onPressed: _searching ? null : _searchPlaces,
                      child: Text(l10n.search),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Material(
                color: p.subtle,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(color: p.hairline),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: _syncingGps ? null : _useCurrentGps,
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: p.ink,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: _syncingGps
                              ? Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: p.onInk,
                                  ),
                                )
                              : Icon(
                                  Icons.my_location_rounded,
                                  color: p.onInk,
                                  size: 20,
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.useMyGps,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              Text(
                                '${widget.appState.rulesCheck.detectedCity} (${widget.appState.currentLat.toStringAsFixed(3)}, ${widget.appState.currentLng.toStringAsFixed(3)})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: p.textPrimary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              if (_searching)
                LiveLoadingPill(
                  label: isEn ? 'Searching destinations...' : 'Mencari lokasi tujuan...',
                )
              else if (_searchError != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    _searchError!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: p.dangerFg,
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
                        color: selected ? p.coralSoft : p.subtle,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: selected ? p.coral : p.hairline,
                          ),
                        ),
                        child: ListTile(
                          leading: Icon(
                            Icons.location_on_outlined,
                            color: selected ? p.coral : p.textPrimary,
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
                  isEn
                      ? 'Type a destination city and tap Search, or tap Show Results to filter stays in this area.'
                      : 'Ketik kota tujuan lalu tekan Cari, atau tekan Tampilkan hasil untuk menyaring penginapan di area ini.',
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
                    child: LoadingElevatedButton(
                      isLoading: _searching,
                      label: _selectedPlace != null
                          ? '${isEn ? 'Open' : 'Buka'} ${_selectedPlace!.name}'
                          : (isEn ? 'Show results' : 'Tampilkan hasil'),
                      onPressed: _apply,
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
