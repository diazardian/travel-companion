import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../domain/models/trip_models.dart';
import '../ui/core/app_state.dart';
import '../ui/core/widgets/bottom_nav_shell.dart';
import '../ui/features/auth/auth_screen.dart';
import '../ui/features/companion_ai/companion_screen.dart';
import '../ui/features/flights/flights_screen.dart';
import '../ui/features/home/home_screen.dart';
import '../ui/features/onboarding/calibration_screen.dart';
import '../ui/features/onboarding/onboarding_screen.dart';
import '../ui/features/profile/profile_screen.dart';
import '../ui/features/rules/rules_hub_screen.dart';
import '../ui/features/splash/launch_splash_screen.dart';
import '../ui/features/stay_detail/stay_detail_screen.dart';
import '../ui/features/transit/transit_screen.dart';
import '../ui/features/trip_setup/trip_setup_screen.dart';
import '../ui/features/wallet_kurs/wallet_kurs_screen.dart';

CustomTransitionPage<void> _fadeSlidePage({
  required GoRouterState state,
  required Widget child,
  Offset beginOffset = const Offset(0, 0.04),
}) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: const Duration(milliseconds: 240),
    reverseTransitionDuration: const Duration(milliseconds: 200),
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, pageChild) {
      if (MediaQuery.disableAnimationsOf(context)) {
        return pageChild;
      }
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: beginOffset,
            end: Offset.zero,
          ).animate(curved),
          child: pageChild,
        ),
      );
    },
  );
}

GoRouter buildAppRouter(
  NitikaraAppState appState, {
  bool renderMapTiles = true,
  Duration splashDuration = const Duration(milliseconds: 520),
}) {
  return GoRouter(
    initialLocation: !appState.launchSplashDone
        ? '/splash'
        : !appState.isIntroSeen
            ? '/onboarding'
            : !appState.isAuthenticated
                ? '/auth'
                : !appState.isCalibrated
                    ? '/calibration'
                    : '/home',
    refreshListenable: appState,
    redirect: (context, state) {
      final path = state.uri.path;

      if (!appState.launchSplashDone) {
        return path == '/splash' ? null : '/splash';
      }
      if (!appState.isIntroSeen) {
        return path == '/onboarding' ? null : '/onboarding';
      }
      if (!appState.isAuthenticated) {
        return path == '/auth' ? null : '/auth';
      }
      if (!appState.isCalibrated) {
        return path == '/calibration' ? null : '/calibration';
      }
      if (path == '/splash' ||
          path == '/onboarding' ||
          path == '/auth' ||
          path == '/calibration') {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          beginOffset: Offset.zero,
          child: LaunchSplashScreen(
            appState: appState,
            duration: splashDuration,
          ),
        ),
      ),
      GoRoute(
        path: '/onboarding',
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          beginOffset: const Offset(0.03, 0),
          child: OnboardingScreen(appState: appState),
        ),
      ),
      GoRoute(
        path: '/auth',
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          beginOffset: const Offset(0.03, 0),
          child: AuthScreen(appState: appState),
        ),
      ),
      GoRoute(
        path: '/calibration',
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          beginOffset: const Offset(0.03, 0),
          child: CalibrationScreen(appState: appState),
        ),
      ),
      GoRoute(
        path: '/rules',
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          beginOffset: const Offset(0, 0.06),
          child: RulesHubScreen(appState: appState),
        ),
      ),
      GoRoute(
        path: '/trip-setup',
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          beginOffset: const Offset(0, 0.05),
          child: TripSetupScreen(appState: appState),
        ),
      ),
      GoRoute(
        path: '/flights',
        pageBuilder: (context, state) => _fadeSlidePage(
          state: state,
          beginOffset: const Offset(0, 0.05),
          child: FlightsScreen(
            appState: appState,
            initialTab: state.uri.queryParameters['tab'] == 'tickets' ? 1 : 0,
          ),
        ),
      ),
      GoRoute(
        path: '/stay/:id',
        pageBuilder: (context, state) {
          final extra = state.extra;
          final id = state.pathParameters['id'];
          final stay = extra is BudgetStay
              ? extra
              : appState.stays.firstWhere(
                  (s) => s.id == id,
                  orElse: () => appState.stays.first,
                );
          return _fadeSlidePage(
            state: state,
            beginOffset: const Offset(0, 0.05),
            child: StayDetailScreen(appState: appState, stay: stay),
          );
        },
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return BottomNavShell(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                builder: (context, state) => HomeScreen(
                  appState: appState,
                  renderMapTiles: renderMapTiles,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/transit',
                builder: (context, state) => TransitScreen(
                  appState: appState,
                  renderMapTiles: renderMapTiles,
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/companion',
                builder: (context, state) => CompanionScreen(appState: appState),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/wallet',
                builder: (context, state) => WalletKursScreen(appState: appState),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (context, state) => ProfileScreen(appState: appState),
              ),
            ],
          ),
        ],
      ),
    ],
  );
}
