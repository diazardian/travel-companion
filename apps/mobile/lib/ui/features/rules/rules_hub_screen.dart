import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../app/theme/app_colors.dart';
import '../../../domain/models/local_rule.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/motion_widgets.dart';

class RulesHubScreen extends StatefulWidget {
  const RulesHubScreen({super.key, required this.appState});

  final NitikaraAppState appState;

  @override
  State<RulesHubScreen> createState() => _RulesHubScreenState();
}

class _RulesHubScreenState extends State<RulesHubScreen> {
  String _selectedCategory = 'all';
  bool _downloading = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isEn = Localizations.localeOf(context).languageCode == 'en';

    final categories = [
      ('all', l10n.all),
      ('legal_fine', isEn ? 'Fines & Law' : 'Denda & Hukum'),
      ('transit', isEn ? 'Rail & Transit' : 'Kereta & Transit'),
      ('dining', isEn ? 'Dining & Tipping' : 'Makan & Tipping'),
      ('scam', 'Scam'),
      ('taboo', isEn ? 'Etiquette' : 'Etika'),
    ];

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final check = widget.appState.rulesCheck;
        final filtered = _selectedCategory == 'all'
            ? check.rules
            : check.rules
                .where((r) => r.category == _selectedCategory)
                .toList();

        return Scaffold(
          backgroundColor: p.canvas,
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
                  onPressed: _downloading
                      ? null
                      : () async {
                          final ok = await AppDialogs.confirm(
                            context,
                            title: l10n.confirmDownloadPackTitle(
                              check.detectedCountryCode,
                            ),
                            body: l10n.confirmDownloadPackBody(
                              check.detectedCountryCode,
                            ),
                          );
                          if (!ok || !context.mounted) return;
                          setState(() => _downloading = true);
                          try {
                            await widget.appState
                                .downloadOfflinePack(check.detectedCountryCode);
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    l10n.packSavedSuccess(
                                      check.detectedCountryCode,
                                    ),
                                  ),
                                ),
                              );
                            }
                          } catch (_) {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(l10n.packDownloadFailed)),
                              );
                            }
                          } finally {
                            if (mounted) setState(() => _downloading = false);
                          }
                        },
                  icon: _downloading
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.download_for_offline_outlined,
                          size: 18),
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
                  color: check.isOutsideHome ? p.peachBg : p.mintBg,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: check.isOutsideHome
                        ? p.peachFg.withValues(alpha: 0.3)
                        : p.mintFg.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      check.isOutsideHome
                          ? Icons.flight_land_rounded
                          : Icons.home_outlined,
                      color: check.isOutsideHome ? p.coral : p.mintFg,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            check.isOutsideHome
                                ? (isEn
                                    ? 'Detected in ${check.detectedCity}, ${check.detectedCountryCode}'
                                    : 'Terdeteksi di ${check.detectedCity}, ${check.detectedCountryCode}')
                                : (isEn
                                    ? 'You are in your home city (${widget.appState.profile.homeCity})'
                                    : 'Anda berada di kota asal (${widget.appState.profile.homeCity})'),
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          const SizedBox(height: 2),
                          Text(
                            check.fromOfflineCache
                                ? (isEn
                                    ? 'Source: Offline SQLite Cache'
                                    : 'Sumber: Cache SQLite Offline')
                                : (isEn
                                    ? 'Verified Curated Rules · Home: ${widget.appState.profile.homeCity}'
                                    : 'Kurasi Terverifikasi · Asal: ${widget.appState.profile.homeCity}'),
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
                  itemCount: categories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, i) {
                    final (key, label) = categories[i];
                    final selected = _selectedCategory == key;
                    return ChoiceChip(
                      label: Text(label),
                      selected: selected,
                      onSelected: (_) =>
                          setState(() => _selectedCategory = key),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              if (!check.isOutsideHome)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: p.subtle,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.hairline),
                  ),
                  child: Text(
                    isEn
                        ? 'Traveler rule alerts are quiet while you are in your home region. Search another city on Explore to preview its unwritten local rules.'
                        : 'Notifikasi pantangan wisatawan dinonaktifkan saat berada di kota asalmu. Pilih kota tujuan lain di Jelajah untuk meninjau aturan lokalnya.',
                  ),
                )
              else if (filtered.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Center(
                    child: Text(
                      isEn
                          ? 'No rules in this category yet.'
                          : 'Belum ada aturan di kategori ini.',
                    ),
                  ),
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
    final p = context.palette;
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final isCritical = rule.severity == 'critical';

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Material(
        color: p.elevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: p.hairline),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: isCritical ? p.dangerBg : p.subtle,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      isCritical
                          ? (isEn ? 'CRITICAL / FINE' : 'KRITIS / DENDA')
                          : rule.category.toUpperCase(),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: isCritical ? p.dangerFg : p.textPrimary,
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
                  color: p.dangerBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${isEn ? 'Avoid' : 'Hindari'}: ${rule.dontSummary}',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: p.textPrimary),
                ),
              ),
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.mintBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${isEn ? 'Do instead' : 'Lakukan ini'}: ${rule.doInstead}',
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: p.textPrimary),
                ),
              ),
              if (rule.sources.isNotEmpty) ...[
                const SizedBox(height: 8),
                ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(
                    '${isEn ? 'Verified Sources' : 'Sumber Terverifikasi'} (${rule.sources.length})',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: p.skyFg,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                  children: rule.sources
                      .map(
                        (src) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            Icons.verified_outlined,
                            size: 16,
                            color: p.mintFg,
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
                          trailing:
                              const Icon(Icons.open_in_new_rounded, size: 16),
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
