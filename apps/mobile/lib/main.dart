import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';
import 'app/router.dart';
import 'app/theme/app_theme.dart';
import 'data/local/offline_cache_db.dart';
import 'data/repositories/travel_repository.dart';
import 'data/services/api_client.dart';
import 'l10n/app_localizations.dart';
import 'ui/core/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final cacheDb = OfflineCacheDb();
  final apiClient = ApiClient();
  final repository = TravelRepository(apiClient: apiClient, cacheDb: cacheDb);
  final appState = NitikaraAppState(repository: repository);
  await appState.initializeLocal();

  runApp(NitikaraApp(appState: appState));
  unawaited(appState.refreshLiveStartupData());
}

class NitikaraApp extends StatefulWidget {
  const NitikaraApp({
    super.key,
    required this.appState,
    this.allowNetworkFont = true,
    this.renderMapTiles = true,
    this.splashDuration = const Duration(milliseconds: 520),
  });

  final NitikaraAppState appState;
  final bool allowNetworkFont;
  final bool renderMapTiles;
  final Duration splashDuration;

  @override
  State<NitikaraApp> createState() => _NitikaraAppState();
}

class _NitikaraAppState extends State<NitikaraApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = buildAppRouter(
      widget.appState,
      renderMapTiles: widget.renderMapTiles,
      splashDuration: widget.splashDuration,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        return MaterialApp.router(
          title: 'Nitikara',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(allowNetworkFont: widget.allowNetworkFont),
          darkTheme: AppTheme.dark(allowNetworkFont: widget.allowNetworkFont),
          themeMode: widget.appState.themeMode,
          locale: Locale(widget.appState.profile.preferredLang),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const [
            Locale('id'),
            Locale('en'),
          ],
          routerConfig: _router,
        );
      },
    );
  }
}
