import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../domain/models/finance_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/motion_widgets.dart';

/// Revamped Professional Editorial Profile & Settings Screen
/// Inspired by clean Light & Dark Settings references (#4 & #5) + Nitikara 3D craft.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.appState});

  final NitikaraAppState appState;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _downloadingPack;
  bool _syncingGps = false;

  Future<void> _openEditProfileSheet() async {
    final l10n = AppLocalizations.of(context);
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final profile = widget.appState.profile;
    final nameCtrl = TextEditingController(text: profile.fullName);
    final cityCtrl = TextEditingController(text: profile.homeCity);
    var currency = profile.homeCurrency;
    var saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.viewInsetsOf(ctx).bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.editProfile,
                  style: Theme.of(ctx).textTheme.headlineMedium,
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(labelText: l10n.fullNameLabel),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: cityCtrl,
                  decoration: InputDecoration(
                    labelText: isEn ? 'Home City' : 'Kota Asal',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: CurrencyInfo.catalog.any((c) => c.code == currency)
                      ? currency
                      : 'IDR',
                  decoration: InputDecoration(
                    labelText: isEn ? 'Home Currency' : 'Mata Uang Utama',
                  ),
                  items: CurrencyInfo.catalog
                      .map(
                        (c) => DropdownMenuItem(
                          value: c.code,
                          child: Text('${c.code} · ${c.label(isEn)}'),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setModalState(() => currency = v);
                  },
                ),
                const SizedBox(height: 18),
                LoadingElevatedButton(
                  isLoading: saving,
                  label: l10n.save,
                  loadingLabel: l10n.saving,
                  onPressed: () async {
                    final name = nameCtrl.text.trim();
                    final city = cityCtrl.text.trim();
                    if (name.length < 2 || city.isEmpty) return;
                    setModalState(() => saving = true);
                    await widget.appState.updateProfile(
                      fullName: name,
                      homeCity: city,
                      homeCurrency: currency,
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openGpsSheet() async {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isEn = Localizations.localeOf(context).languageCode == 'en';

    await showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => ListenableBuilder(
        listenable: widget.appState,
        builder: (ctx, _) => SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.gpsToolsLabel,
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.subtle,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${widget.appState.rulesCheck.detectedCity}, ${widget.appState.rulesCheck.detectedCountryCode}',
                        style: Theme.of(ctx).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${widget.appState.currentLat.toStringAsFixed(5)}, ${widget.appState.currentLng.toStringAsFixed(5)}',
                        style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                LoadingElevatedButton(
                  isLoading: _syncingGps,
                  label: isEn
                      ? 'Sync Live Device GPS'
                      : 'Perbarui Lokasi GPS Perangkat',
                  icon: Icons.my_location_rounded,
                  onPressed: () async {
                    setState(() => _syncingGps = true);
                    final messenger = ScaffoldMessenger.of(context);
                    final ok = await widget.appState.syncDeviceGps();
                    if (mounted) setState(() => _syncingGps = false);
                    if (ctx.mounted) Navigator.pop(ctx);
                    if (mounted) {
                      messenger.showSnackBar(
                        SnackBar(
                          content: Text(
                            ok ? l10n.gpsUpdated : l10n.gpsUnavailable,
                          ),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openAboutDialog() async {
    final l10n = AppLocalizations.of(context);
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const NitikaraLogoMark(size: 40, borderRadius: 12),
            const SizedBox(width: 12),
            Text(l10n.appName),
          ],
        ),
        content: Text(
          isEn
              ? 'Nitikara is your bilingual smart travel companion for planning itineraries, comparing flights and budget stays, interactive transit maps, live multi-currency rates, unwritten local rules, and voice AI assistance.'
              : 'Nitikara adalah teman perjalanan pintar bilingual untuk mengatur itinerary, membandingkan penerbangan dan penginapan, peta transit interaktif, kurs live multi-mata uang, aturan lokal tidak tertulis, dan teman AI bersuara.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmSignOut() async {
    final l10n = AppLocalizations.of(context);
    final ok = await AppDialogs.confirm(
      context,
      title: l10n.confirmSignOutTitle,
      body: l10n.confirmSignOutBody,
      confirmLabel: l10n.signOut,
      destructive: true,
    );
    if (ok) {
      await widget.appState.signOut();
    }
  }

  Future<void> _downloadPack(String code) async {
    final l10n = AppLocalizations.of(context);
    final ok = await AppDialogs.confirm(
      context,
      title: l10n.confirmDownloadPackTitle(code),
      body: l10n.confirmDownloadPackBody(code),
    );
    if (!ok || !mounted) return;
    setState(() => _downloadingPack = code);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await widget.appState.downloadOfflinePack(code);
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.packSavedSuccess(code))),
        );
      }
    } catch (_) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(l10n.packDownloadFailed)),
        );
      }
    } finally {
      if (mounted) setState(() => _downloadingPack = null);
    }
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
        final profile = state.profile;
        final savedStays = state.stays
            .where((s) => state.savedStayIds.contains(s.id))
            .toList();

        return Scaffold(
          backgroundColor: p.canvas,
          appBar: AppBar(
            title: Text(l10n.profileTitle),
            actions: [
              IconButton(
                tooltip: l10n.editProfile,
                onPressed: _openEditProfileSheet,
                icon: const Icon(Icons.edit_outlined),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
            children: [
              // Centered Editorial Avatar Header (Ref Images #4 & #5)
              Column(
                children: [
                  Stack(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: p.coral, width: 2),
                        ),
                        child: CircleAvatar(
                          radius: 40,
                          backgroundColor: p.ink,
                          backgroundImage: profile.avatarUrl != null
                              ? NetworkImage(profile.avatarUrl!)
                              : null,
                          child: profile.avatarUrl == null
                              ? Text(
                                  profile.fullName.isNotEmpty
                                      ? profile.fullName[0].toUpperCase()
                                      : 'N',
                                  style: TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w700,
                                    color: p.onInk,
                                  ),
                                )
                              : null,
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Material(
                          color: p.ink,
                          shape: const CircleBorder(),
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: _openEditProfileSheet,
                            child: Padding(
                              padding: const EdgeInsets.all(7),
                              child: Icon(
                                Icons.edit_rounded,
                                size: 14,
                                color: p.onInk,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    profile.fullName,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 3),
                  Text(
                    profile.email,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 12),
                  // Real Live Trip Stats Strip (zero fabricated numbers)
                  Row(
                    children: [
                      Expanded(
                        child: _ProfileStatBox(
                          value: '${state.itinerary.length}',
                          label: isEn ? 'Stops' : 'Agenda',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ProfileStatBox(
                          value: '${state.bookings.length}',
                          label: isEn ? 'Bookings' : 'Tiket',
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ProfileStatBox(
                          value: '${savedStays.length}',
                          label: isEn ? 'Saved' : 'Disimpan',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Editorial Hero Feature Banner (Inspired by Ref Image #4 & #5)
              Material(
                color: AppColors.inkPrimary,
                borderRadius: BorderRadius.circular(22),
                child: InkWell(
                  borderRadius: BorderRadius.circular(22),
                  onTap: () => context.push('/trip-setup'),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Cute3dAsset(
                          assetPath: NitikaraAssets.itinerary3d,
                          size: 56,
                          borderRadius: 16,
                          showBorder: false,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                state.activeTrip.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleMedium
                                    ?.copyWith(color: Colors.white),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${state.isTravelMode ? l10n.modeTravel : l10n.modePlanning} · ${profile.homeCity} (${profile.homeCurrency})',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.78),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const Icon(
                          Icons.arrow_forward_rounded,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),

              // Section 1: Travel Setup
              _SectionLabel(l10n.sectionTravelSetup),
              _GroupedSettingsCard(
                children: [
                  _SettingsRow(
                    icon: Icons.public_rounded,
                    title: l10n.homeRegionLabel,
                    trailingText:
                        '${profile.homeCity}, ${profile.homeCountryCode} · ${profile.homeCurrency}',
                    onTap: _openEditProfileSheet,
                  ),
                  const Divider(indent: 52),
                  _SettingsRow(
                    icon: Icons.confirmation_number_outlined,
                    title: l10n.myTicketsTab,
                    trailingText: '${state.bookings.length}',
                    onTap: () => context.push('/flights?tab=tickets'),
                  ),
                  const Divider(indent: 52),
                  _SettingsRow(
                    icon: Icons.event_note_outlined,
                    title: l10n.tripSetupTitle,
                    trailingText: state.isTravelMode
                        ? l10n.modeTravel
                        : l10n.modePlanning,
                    onTap: () => context.push('/trip-setup'),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Section 2: Preferences (Language, Dark Mode, Voice)
              _SectionLabel(l10n.sectionPreferences),
              _GroupedSettingsCard(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.translate_rounded,
                            size: 20, color: p.textPrimary),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            l10n.appLanguage,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        SegmentedButton<String>(
                          showSelectedIcon: false,
                          style: const ButtonStyle(
                            visualDensity: VisualDensity.compact,
                          ),
                          segments: const [
                            ButtonSegment(value: 'id', label: Text('ID')),
                            ButtonSegment(value: 'en', label: Text('EN')),
                          ],
                          selected: {profile.preferredLang},
                          onSelectionChanged: (set) =>
                              state.updateLanguage(set.first),
                        ),
                      ],
                    ),
                  ),
                  const Divider(indent: 52),
                  SwitchListTile.adaptive(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 2,
                    ),
                    secondary: Icon(
                      state.isDarkMode
                          ? Icons.dark_mode_rounded
                          : Icons.light_mode_outlined,
                      size: 20,
                      color: p.textPrimary,
                    ),
                    activeTrackColor: p.coral,
                    title: Text(
                      l10n.darkModeLabel,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    value: state.isDarkMode,
                    onChanged: state.setDarkMode,
                  ),
                  const Divider(indent: 52),
                  SwitchListTile.adaptive(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 2,
                    ),
                    secondary: Icon(
                      Icons.record_voice_over_outlined,
                      size: 20,
                      color: p.textPrimary,
                    ),
                    activeTrackColor: p.coral,
                    title: Text(
                      l10n.voiceSettingsLabel,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    value: state.voiceService.autoSpeak,
                    onChanged: state.setVoiceAutoSpeak,
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Section 3: Offline Packs & Location
              _SectionLabel(l10n.sectionOfflineTools),
              _GroupedSettingsCard(
                children: [
                  _SettingsRow(
                    icon: Icons.my_location_rounded,
                    title: l10n.gpsToolsLabel,
                    trailingText: state.rulesCheck.detectedCity,
                    onTap: _openGpsSheet,
                  ),
                  const Divider(indent: 52),
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.offlinePacksLabel,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: ['JP', 'SG', 'TH', 'ID'].map((code) {
                            final ready = state.downloadedPacks.contains(code);
                            final busy = _downloadingPack == code;
                            return ActionChip(
                              backgroundColor: p.canvas,
                              side: BorderSide(color: p.hairline),
                              avatar: busy
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : Icon(
                                      ready
                                          ? Icons.check_circle_rounded
                                          : Icons.download_rounded,
                                      size: 16,
                                      color: ready ? p.mintFg : p.coral,
                                    ),
                              label: Text(
                                ready
                                    ? '$code ${isEn ? 'Ready' : 'Siap'}'
                                    : '${isEn ? 'Download' : 'Unduh'} $code',
                              ),
                              onPressed: busy ? null : () => _downloadPack(code),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Saved Stays Section (when present)
              if (savedStays.isNotEmpty) ...[
                _SectionLabel('${l10n.savedStaysLabel} (${savedStays.length})'),
                ...savedStays.map(
                  (stay) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: p.elevated,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                        side: BorderSide(color: p.hairline),
                      ),
                      child: ListTile(
                        leading: SizedBox(
                          width: 48,
                          height: 48,
                          child: EditorialPhoto(
                            imageUrl: stay.imageUrl,
                            fallbackLabel: stay.city,
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        title: Text(stay.name),
                        subtitle: Text('${stay.city} · ${stay.neighborhood}'),
                        trailing: Icon(
                          Icons.favorite_rounded,
                          color: p.coral,
                        ),
                        onTap: () =>
                            context.push('/stay/${stay.id}', extra: stay),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],

              // Section 4: Account & About
              _SectionLabel(l10n.sectionAccount),
              _GroupedSettingsCard(
                children: [
                  _SettingsRow(
                    icon: Icons.info_outline_rounded,
                    title: l10n.aboutNitikara,
                    trailingText: 'v1.0',
                    onTap: _openAboutDialog,
                  ),
                  const Divider(indent: 52),
                  ListTile(
                    leading: Icon(
                      Icons.logout_rounded,
                      size: 20,
                      color: p.dangerFg,
                    ),
                    title: Text(
                      l10n.signOut,
                      style: Theme.of(context)
                          .textTheme
                          .titleSmall
                          ?.copyWith(color: p.dangerFg),
                    ),
                    onTap: _confirmSignOut,
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class _GroupedSettingsCard extends StatelessWidget {
  const _GroupedSettingsCard({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.subtle,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: p.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: children),
    );
  }
}

class _SettingsRow extends StatelessWidget {
  const _SettingsRow({
    required this.icon,
    required this.title,
    this.trailingText,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? trailingText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ListTile(
      leading: Icon(icon, size: 20, color: p.textPrimary),
      title: Text(title, style: Theme.of(context).textTheme.titleSmall),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (trailingText != null)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 130),
              child: Text(
                trailingText!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, size: 20, color: p.textMuted),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _ProfileStatBox extends StatelessWidget {
  const _ProfileStatBox({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
      decoration: BoxDecoration(
        color: p.subtle,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.hairline),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}
