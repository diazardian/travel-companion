import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';

class BottomNavShell extends StatelessWidget {
  const BottomNavShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final currentIndex = navigationShell.currentIndex;

    final items = [
      (
        icon: Icons.explore_outlined,
        activeIcon: Icons.explore_rounded,
        label: l10n.navExplore,
        tooltip: 'Explore',
      ),
      (
        icon: Icons.directions_subway_outlined,
        activeIcon: Icons.directions_subway_rounded,
        label: l10n.navTransit,
        tooltip: 'Transit & Map',
      ),
      (
        icon: Icons.forum_outlined,
        activeIcon: Icons.forum_rounded,
        label: l10n.navAi,
        tooltip: 'Nitikara AI',
      ),
      (
        icon: Icons.account_balance_wallet_outlined,
        activeIcon: Icons.account_balance_wallet_rounded,
        label: l10n.navWallet,
        tooltip: 'Kurs & Budget',
      ),
      (
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
        label: l10n.navProfile,
        tooltip: 'Profile',
      ),
    ];

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: p.canvas,
          border: Border(top: BorderSide(color: p.hairline)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 66,
            child: Row(
              children: List.generate(items.length, (idx) {
                final item = items[idx];
                final active = idx == currentIndex;
                final color = active ? p.coral : p.textMuted;
                return Expanded(
                  child: Tooltip(
                    message: item.tooltip,
                    child: Semantics(
                      selected: active,
                      button: true,
                      label: item.tooltip,
                      child: InkWell(
                        onTap: () => navigationShell.goBranch(
                          idx,
                          initialLocation: idx == currentIndex,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedScale(
                              scale: active ? 1.08 : 1.0,
                              duration: const Duration(milliseconds: 160),
                              child: Icon(
                                active ? item.activeIcon : item.icon,
                                size: 24,
                                color: color,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight:
                                    active ? FontWeight.w700 : FontWeight.w500,
                                color: color,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}
