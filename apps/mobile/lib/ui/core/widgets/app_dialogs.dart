import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';

abstract final class NitikaraAssets {
  static const logo = 'assets/images/nitikara_logo.png';
  static const companion3d = 'assets/images/asset_3d_companion.png';
  static const flight3d = 'assets/images/asset_3d_flight.png';
  static const stay3d = 'assets/images/asset_3d_stay.png';
  static const transit3d = 'assets/images/asset_3d_transit.png';
  static const itinerary3d = 'assets/images/asset_3d_itinerary.png';
  static const wallet3d = 'assets/images/asset_3d_wallet.png';
  static const explore3d = 'assets/images/asset_3d_explore.png';
}

/// Renders the official Nitikara geometric brand logo cleanly in any size.
class NitikaraLogoMark extends StatelessWidget {
  const NitikaraLogoMark({
    super.key,
    this.size = 44,
    this.borderRadius = 12,
  });

  final double size;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF9),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: p.hairline),
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        NitikaraAssets.logo,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          color: AppColors.coralAccent,
          child: Icon(
            Icons.explore_outlined,
            size: size * 0.52,
            color: Colors.white,
          ),
        ),
      ),
    );
  }
}

/// Renders one of Nitikara's cute 3D clay miniature icons inside a refined
/// rounded showcase frame that blends harmoniously in both Light and Dark mode.
class Cute3dAsset extends StatelessWidget {
  const Cute3dAsset({
    super.key,
    required this.assetPath,
    this.size = 56,
    this.borderRadius = 16,
    this.padding = 4,
    this.backgroundColor,
    this.showBorder = true,
  });

  final String assetPath;
  final double size;
  final double borderRadius;
  final double padding;
  final Color? backgroundColor;
  final bool showBorder;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final bg = backgroundColor ?? Colors.white;
    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(padding),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: showBorder ? Border.all(color: p.hairline) : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Image.asset(
        assetPath,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => Icon(
          Icons.travel_explore_rounded,
          size: size * 0.5,
          color: AppColors.coralAccent,
        ),
      ),
    );
  }
}

/// Standard confirmation & feedback dialogs across Nitikara.
abstract final class AppDialogs {
  static Future<bool> confirm(
    BuildContext context, {
    required String title,
    required String body,
    String? confirmLabel,
    String? cancelLabel,
    bool destructive = false,
    String? assetPath,
  }) async {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        contentPadding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
        titlePadding: const EdgeInsets.fromLTRB(24, 22, 24, 0),
        actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        title: Row(
          children: [
            if (assetPath != null) ...[
              Cute3dAsset(assetPath: assetPath, size: 42, borderRadius: 12),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Text(
                title,
                style: Theme.of(ctx).textTheme.titleMedium,
              ),
            ),
          ],
        ),
        content: Text(
          body,
          style: Theme.of(ctx).textTheme.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(
              cancelLabel ?? l10n.cancel,
              style: TextStyle(color: p.textSecondary),
            ),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              minimumSize: const Size(96, 44),
              backgroundColor: destructive ? p.dangerFg : p.ink,
              foregroundColor: destructive ? Colors.white : p.onInk,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(confirmLabel ?? l10n.confirm),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}

/// Unambiguous inline loading strip so users always know live data is fetching.
class LiveLoadingPill extends StatelessWidget {
  const LiveLoadingPill({
    super.key,
    required this.label,
  });

  final String label;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: p.subtle,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.hairline),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: p.coral,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: p.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Primary button with built-in spinner & disabled state to prevent double submits.
class LoadingElevatedButton extends StatelessWidget {
  const LoadingElevatedButton({
    super.key,
    required this.isLoading,
    required this.label,
    required this.onPressed,
    this.loadingLabel,
    this.icon,
    this.backgroundColor,
    this.foregroundColor,
  });

  final bool isLoading;
  final String label;
  final String? loadingLabel;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ElevatedButton(
      style: backgroundColor != null || foregroundColor != null
          ? ElevatedButton.styleFrom(
              backgroundColor: backgroundColor ?? p.ink,
              foregroundColor: foregroundColor ?? p.onInk,
            )
          : null,
      onPressed: isLoading ? null : onPressed,
      child: isLoading
          ? Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: foregroundColor ?? p.textPrimary,
                  ),
                ),
                const SizedBox(width: 10),
                Text(loadingLabel ?? AppLocalizations.of(context).loading),
              ],
            )
          : Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 19),
                  const SizedBox(width: 8),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
    );
  }
}
