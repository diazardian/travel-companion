import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';
import '../../core/widgets/motion_widgets.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.appState});

  final NitikaraAppState appState;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: appState,
      builder: (context, _) {
        final profile = appState.profile;
        final savedStays = appState.stays
            .where((s) => appState.savedStayIds.contains(s.id))
            .toList();

        return Scaffold(
          backgroundColor: AppColors.canvas,
          appBar: AppBar(title: Text(l10n.profileTitle)),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
            children: [
              // Editorial Traveler Account Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.subtleSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: AppColors.inkPrimary,
                          backgroundImage: profile.avatarUrl != null
                              ? NetworkImage(profile.avatarUrl!)
                              : null,
                          child: profile.avatarUrl == null
                              ? Text(
                                  profile.fullName.isNotEmpty
                                      ? profile.fullName[0].toUpperCase()
                                      : 'N',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                )
                              : null,
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                profile.fullName,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Tersinkron (${profile.authProvider.toUpperCase()}) · ${profile.email}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              Text(
                                'Asal: ${profile.homeCity}, ${profile.homeCountryCode} (${profile.homeCurrency})',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        height: 44,
                        child: TextButton.icon(
                          onPressed: appState.signOut,
                          icon: const Icon(
                            Icons.logout_rounded,
                            size: 18,
                            color: AppColors.dangerFg,
                          ),
                          label: const Text(
                            'Keluar Akun',
                            style: TextStyle(color: AppColors.dangerFg),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Language Toggle
              Text(
                'Bahasa Aplikasi',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Indonesia'),
                    selected: profile.preferredLang == 'id',
                    onSelected: (_) => appState.updateLanguage('id'),
                  ),
                  ChoiceChip(
                    label: const Text('English'),
                    selected: profile.preferredLang == 'en',
                    onSelected: (_) => appState.updateLanguage('en'),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Offline Country Packs (Real server packs cached in SQLite)
              Text(
                'Paket Aturan Offline (SQLite)',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: ['JP', 'SG', 'TH', 'ID'].map((code) {
                  final ready = appState.downloadedPacks.contains(code);
                  return ActionChip(
                    backgroundColor: AppColors.subtleSurface,
                    side: const BorderSide(color: AppColors.hairline),
                    avatar: Icon(
                      ready ? Icons.check_circle_rounded : Icons.download_rounded,
                      size: 16,
                      color: ready ? AppColors.mintIcon : AppColors.coralAccent,
                    ),
                    label: Text(ready ? '$code Siap Offline' : 'Unduh $code'),
                    onPressed: () async {
                      final messenger = ScaffoldMessenger.of(context);
                      try {
                        await appState.downloadOfflinePack(code);
                        if (context.mounted) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                'Paket aturan $code tersimpan ke cache SQLite.',
                              ),
                            ),
                          );
                        }
                      } catch (_) {
                        if (context.mounted) {
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Gagal mengunduh paket dari server. Periksa koneksi.',
                              ),
                            ),
                          );
                        }
                      }
                    },
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Real Device GPS Panel
              Text(
                'Lokasi GPS Real-Time',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.subtleSurface,
                  borderRadius: BorderRadius.circular(18),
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
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: appState.isUsingDeviceGps
                                ? AppColors.mintBg
                                : AppColors.peachBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            appState.isUsingDeviceGps
                                ? 'GPS PERANGKAT AKTIF'
                                : 'PENCARIAN / DEFAULT ASAL',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: appState.isUsingDeviceGps
                                  ? AppColors.mintIcon
                                  : AppColors.peachIcon,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${appState.rulesCheck.detectedCity}, ${appState.rulesCheck.detectedCountryCode}',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Koordinat: ${appState.currentLat.toStringAsFixed(5)}, ${appState.currentLng.toStringAsFixed(5)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final ok = await appState.syncDeviceGps();
                        if (context.mounted) {
                          messenger.showSnackBar(
                            SnackBar(
                              content: Text(
                                ok
                                    ? 'Lokasi disinkronkan ke GPS perangkat asli'
                                    : 'GPS perangkat tidak aktif atau izin ditolak',
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.my_location_rounded),
                      label: const Text('Perbarui Lokasi GPS Perangkat'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              // Saved Stays
              Text(
                'Penginapan Tersimpan (${savedStays.length})',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              if (savedStays.isEmpty)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.subtleSurface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Text(
                    'Belum ada penginapan disimpan. Tap ikon hati pada kartu di Explore.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              else
                ...savedStays.map(
                  (stay) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Material(
                      color: AppColors.canvas,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: AppColors.hairline),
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
                        trailing: const Icon(
                          Icons.favorite_rounded,
                          color: AppColors.coralAccent,
                        ),
                        onTap: () =>
                            context.push('/stay/${stay.id}', extra: stay),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
