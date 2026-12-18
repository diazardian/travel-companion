import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../domain/models/local_rule.dart';
import '../../../l10n/app_localizations.dart';

class GeoRuleAlertBanner extends StatelessWidget {
  const GeoRuleAlertBanner({
    super.key,
    required this.rulesCheck,
    required this.onTap,
  });

  final GeoRulesCheckResult rulesCheck;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    if (!rulesCheck.isOutsideHome || rulesCheck.rules.isEmpty) {
      return const SizedBox.shrink();
    }

    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final criticalCount =
        rulesCheck.rules.where((r) => r.severity == 'critical').length;

    return Material(
      color: p.peachBg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: p.isDark
                  ? p.peachFg.withValues(alpha: 0.35)
                  : const Color(0xFFF3D7BE),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: p.canvas,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(
                  Icons.gpp_maybe_outlined,
                  color: p.coral,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.rulesActiveSummary(
                        rulesCheck.rules.length,
                        rulesCheck.detectedCity,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      criticalCount > 0
                          ? (isEn
                              ? '$criticalCount critical fine / etiquette alert(s)'
                              : '$criticalCount pantangan kritis / denda aktif')
                          : (isEn
                              ? 'Verified from curated local sources'
                              : 'Terverifikasi dari sumber kurasi resmi'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: p.peachFg,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                Icons.chevron_right_rounded,
                color: p.textPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
