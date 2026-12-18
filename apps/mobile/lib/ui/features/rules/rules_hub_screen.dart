import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/theme/app_colors.dart';
import '../../../domain/models/local_rule.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';
import '../../core/widgets/motion_widgets.dart';

class RulesHubScreen extends StatefulWidget {
  const RulesHubScreen({super.key, required this.appState});

  final NitikaraAppState appState;

  @override
  State<RulesHubScreen> createState() => _RulesHubScreenState();
}

class _RulesHubScreenState extends State<RulesHubScreen> {
  String _selectedCategory = 'all';

  static const _categories = [
    ('all', 'Semua'),
    ('legal_fine', 'Denda & Hukum'),
    ('transit', 'Kereta & Transit'),
    ('dining', 'Makan & Tipping'),
    ('scam', 'Scam'),
    ('taboo', 'Etika'),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final check = widget.appState.rulesCheck;
        final filtered = _selectedCategory == 'all'
            ? check.rules
            : check.rules.where((r) => r.category == _selectedCategory).toList();

        return Scaffold(
          backgroundColor: AppColors.canvas,
          appBar: AppBar(
            leading: IconButton(
              tooltip: 'Back',
              onPressed: () => context.pop(),
              icon: const Icon(Icons.arrow_back_rounded),
            ),
            title: Text(l10n.unwrittenRulesTitle),
            actions: [
              SizedBox(
                height: 44,
                child: TextButton.icon(
                  onPressed: () async {
                    await widget.appState
                        .downloadOfflinePack(check.detectedCountryCode);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Paket aturan offline ${check.detectedCountryCode} disimpan di SQLite!',
                          ),
                        ),
                      );
                    }
                  },
                  icon:
                      const Icon(Icons.download_for_offline_outlined, size: 18),
                  label: const Text('Offline'),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: check.isOutsideHome ? AppColors.peachBg : AppColors.mintBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: check.isOutsideHome
                        ? const Color(0xFFF3D7BE)
                        : const Color(0xFFCDE9DD),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      check.isOutsideHome
                          ? Icons.flight_land_rounded
                          : Icons.home_outlined,
                      color: check.isOutsideHome
                          ? AppColors.coralAccent
                          : AppColors.mintIcon,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            check.isOutsideHome
                                ? 'Terdeteksi di ${check.detectedCity}, ${check.detectedCountryCode}'
                                : 'Anda berada di kota asal (${widget.appState.profile.homeCity})',
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            check.fromOfflineCache
                                ? 'Sumber: Cache SQLite Offline + Kurasi Terverifikasi'
                                : 'Sumber: Server Kurasi Terverifikasi · Home: ${widget.appState.profile.homeCity}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: _categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final (key, label) = _categories[i];
                    final selected = _selectedCategory == key;
                    return ChoiceChip(
                      label: Text(label),
                      selected: selected,
                      onSelected: (_) => setState(() => _selectedCategory = key),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),

              if (!check.isOutsideHome)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.subtleSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: const Text(
                    'Notifikasi pantangan wisatawan dinonaktifkan saat berada di kota asalmu. Gunakan simulator lokasi di Profil untuk meninjau aturan kota lain.',
                  ),
                )
              else if (filtered.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: Text('Belum ada aturan di kategori ini.')),
                )
              else
                ...List.generate(
                  filtered.length,
                  (idx) => StaggeredEntrance(
                    index: idx,
                    child: _RuleCard(rule: filtered[idx]),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _RuleCard extends StatelessWidget {
  const _RuleCard({required this.rule});

  final LocalRule rule;

  @override
  Widget build(BuildContext context) {
    final isCritical = rule.severity == 'critical';
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: AppColors.canvas,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.hairline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isCritical ? AppColors.dangerBg : AppColors.subtleSurface,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  isCritical ? 'KRITIS / DENDA' : rule.category.toUpperCase(),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color:
                        isCritical ? AppColors.dangerFg : AppColors.inkPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  rule.regionName,
                  textAlign: TextAlign.end,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(rule.title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.dangerBg.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Hindari: ${rule.dontSummary}',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: AppColors.textPrimary),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.mintBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              'Lakukan ini: ${rule.doInstead}',
              style: Theme.of(context)
                  .textTheme
                  .bodySmall
                  ?.copyWith(color: AppColors.textPrimary),
            ),
          ),
          if (rule.sources.isNotEmpty) ...[
            const SizedBox(height: 8),
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              childrenPadding: EdgeInsets.zero,
              dense: true,
              title: Text(
                'Sumber Terverifikasi (${rule.sources.length})',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppColors.skyIcon,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              children: rule.sources
                  .map(
                    (src) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.verified_outlined,
                        size: 16,
                        color: AppColors.mintIcon,
                      ),
                      title: Text(
                        src.publisher,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      subtitle: Text(
                        src.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: const Icon(Icons.open_in_new_rounded, size: 16),
                      onTap: () async {
                        final uri = Uri.tryParse(src.url);
                        if (uri != null) {
                          await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                        }
                      },
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
          ),
        ),
      ),
    );
  }
}
