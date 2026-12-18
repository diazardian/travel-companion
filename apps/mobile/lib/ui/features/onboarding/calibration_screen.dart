import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/motion_widgets.dart';

class CalibrationScreen extends StatefulWidget {
  const CalibrationScreen({super.key, required this.appState});

  final NitikaraAppState appState;

  @override
  State<CalibrationScreen> createState() => _CalibrationScreenState();
}

class _CalibrationScreenState extends State<CalibrationScreen> {
  late String _selectedCountry;
  late String _selectedCity;
  late double _selectedLat;
  late double _selectedLng;
  late String _selectedCurrency;
  late String _selectedLang;
  bool _saving = false;

  static const _homePresets = [
    (
      country: 'ID',
      city: 'Jakarta',
      lat: -6.2088,
      lng: 106.8456,
      currency: 'IDR',
      countryName: 'Indonesia',
    ),
    (
      country: 'ID',
      city: 'Surabaya',
      lat: -7.2575,
      lng: 112.7521,
      currency: 'IDR',
      countryName: 'Indonesia',
    ),
    (
      country: 'ID',
      city: 'Bali',
      lat: -8.6705,
      lng: 115.2126,
      currency: 'IDR',
      countryName: 'Indonesia',
    ),
    (
      country: 'MY',
      city: 'Kuala Lumpur',
      lat: 3.1390,
      lng: 101.6869,
      currency: 'MYR',
      countryName: 'Malaysia',
    ),
    (
      country: 'SG',
      city: 'Singapore',
      lat: 1.3521,
      lng: 103.8198,
      currency: 'SGD',
      countryName: 'Singapore',
    ),
    (
      country: 'TH',
      city: 'Bangkok',
      lat: 13.7563,
      lng: 100.5018,
      currency: 'THB',
      countryName: 'Thailand',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _selectedCountry = widget.appState.profile.homeCountryCode;
    _selectedCity = widget.appState.profile.homeCity;
    _selectedLat = widget.appState.profile.homeLat;
    _selectedLng = widget.appState.profile.homeLng;
    _selectedCurrency = widget.appState.profile.homeCurrency;
    _selectedLang = widget.appState.profile.preferredLang;
  }

  Future<void> _saveAndEnter() async {
    if (_saving) return;
    setState(() => _saving = true);
    await widget.appState.completeCalibration(
      homeCountryCode: _selectedCountry,
      homeCity: _selectedCity,
      homeLat: _selectedLat,
      homeLng: _selectedLng,
      homeCurrency: _selectedCurrency,
      preferredLang: _selectedLang,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    context.go('/home');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final firstName = widget.appState.profile.fullName.trim().split(' ').first;

    return Scaffold(
      backgroundColor: p.canvas,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.calibrationTitle,
                        style: Theme.of(context).textTheme.displaySmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        l10n.calibrationSubtitle(firstName),
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 20),
                      Text(
                        l10n.pickHomeCityCurrency,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 12),
                      GridView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _homePresets.length,
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 10,
                          childAspectRatio: 0.72,
                        ),
                        itemBuilder: (context, index) {
                          final preset = _homePresets[index];
                          final selected = _selectedCity == preset.city &&
                              _selectedCountry == preset.country;
                          return _HomeCityTile(
                            city: preset.city,
                            subtitle:
                                '${preset.countryName} · ${preset.currency}',
                            imageUrl:
                                EditorialDestinations.photoForCity(preset.city),
                            selected: selected,
                            onTap: () => setState(() {
                              _selectedCountry = preset.country;
                              _selectedCity = preset.city;
                              _selectedLat = preset.lat;
                              _selectedLng = preset.lng;
                              _selectedCurrency = preset.currency;
                            }),
                          );
                        },
                      ),
                      const SizedBox(height: 20),
                      Text(
                        l10n.appLanguage,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: const Text('Indonesia'),
                            selected: _selectedLang == 'id',
                            onSelected: (_) {
                              setState(() => _selectedLang = 'id');
                              widget.appState.updateLanguage('id');
                            },
                          ),
                          ChoiceChip(
                            label: const Text('English'),
                            selected: _selectedLang == 'en',
                            onSelected: (_) {
                              setState(() => _selectedLang = 'en');
                              widget.appState.updateLanguage('en');
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              LoadingElevatedButton(
                isLoading: _saving,
                label: l10n.saveAndContinue,
                loadingLabel: l10n.saving,
                onPressed: _saveAndEnter,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeCityTile extends StatelessWidget {
  const _HomeCityTile({
    required this.city,
    required this.subtitle,
    required this.imageUrl,
    required this.selected,
    required this.onTap,
  });

  final String city;
  final String subtitle;
  final String imageUrl;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: selected ? p.coral : p.hairline,
                  width: selected ? 2.5 : 1,
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    EditorialPhoto(
                      imageUrl: imageUrl,
                      fallbackLabel: city,
                    ),
                    if (selected)
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: p.coral,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.check_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            city,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  fontSize: 13,
                  color: selected ? p.textPrimary : p.textSecondary,
                ),
          ),
          Text(
            subtitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}
