import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../domain/models/local_rule.dart';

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

    final criticalCount =
        rulesCheck.rules.where((r) => r.severity == 'critical').length;

    return Material(
      color: AppColors.peachBg,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFF3D7BE)),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.gpp_maybe_outlined,
                  color: AppColors.coralAccent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${rulesCheck.rules.length} aturan lokal di ${rulesCheck.detectedCity}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      criticalCount > 0
                          ? '$criticalCount pantangan kritis / denda aktif'
                          : 'Terverifikasi dari sumber kurasi resmi',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.peachIcon,
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.inkPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
