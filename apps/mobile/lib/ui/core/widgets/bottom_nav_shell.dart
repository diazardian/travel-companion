import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';

class BottomNavShell extends StatelessWidget {
  const BottomNavShell({
    super.key,
    required this.navigationShell,
  });

  final StatefulNavigationShell navigationShell;

  static const _items = [
    (
      icon: Icons.explore_outlined,
      activeIcon: Icons.explore_rounded,
      label: 'Jelajah',
      tooltip: 'Explore',
    ),
    (
      icon: Icons.directions_subway_outlined,
      activeIcon: Icons.directions_subway_rounded,
      label: 'Transit',
      tooltip: 'Transit & Map',
    ),
    (
      icon: Icons.auto_awesome_outlined,
      activeIcon: Icons.auto_awesome_rounded,
      label: 'AI',
      tooltip: 'Nitikara AI',
    ),
    (
      icon: Icons.account_balance_wallet_outlined,
      activeIcon: Icons.account_balance_wallet_rounded,
      label: 'Kurs',
      tooltip: 'Kurs & Budget',
    ),
    (
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Profil',
      tooltip: 'Profile',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final currentIndex = navigationShell.currentIndex;

    return Scaffold(
      body: navigationShell,
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          color: AppColors.canvas,
          border: Border(top: BorderSide(color: AppColors.hairline)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 66,
            child: Row(
              children: List.generate(_items.length, (idx) {
                final item = _items[idx];
                final active = idx == currentIndex;
                final color =
                    active ? AppColors.coralAccent : AppColors.textMuted;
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
