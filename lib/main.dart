import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:venturex/core/analytics_cache.dart';
import 'package:venturex/core/biometric_service.dart';
import 'package:venturex/core/di.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/core/secure_session.dart';
import 'package:venturex/core/settings_store.dart';
import 'package:venturex/core/theme.dart';
import 'package:venturex/data/database.dart';
import 'package:venturex/data/repository.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/state/directory_state.dart';
import 'package:venturex/state/evaluation_state.dart';
import 'package:venturex/state/review_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Edge-to-edge content: the scaffold draws behind the system bars.
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
  ));

  final prefs = await SharedPreferences.getInstance();
  final settings = SettingsStore(prefs);
  await settings.load();
  final database = AppDatabase.instance;
  final session = SecureSession();
  final biometrics = BiometricService();
  final repository = AppRepository(database, session: session);
  configureDependencies(
    database: database,
    repository: repository,
    settings: settings,
    session: session,
    biometrics: biometrics,
  );

  final app = AppState(repository, settings: settings);
  await app.initialize();

  final analytics = AnalyticsCoordinator(settings);
  await analytics.initialize();

  runApp(VentureXApp(
    app: app,
    settings: settings,
    database: database,
    analytics: analytics,
    biometrics: biometrics,
  ));
}

class VentureXApp extends StatefulWidget {
  const VentureXApp({
    super.key,
    required this.app,
    required this.settings,
    required this.database,
    required this.analytics,
    required this.biometrics,
  });

  final AppState app;
  final SettingsStore settings;
  final AppDatabase database;
  final AnalyticsCoordinator analytics;
  final BiometricService biometrics;

  @override
  State<VentureXApp> createState() => _VentureXAppState();
}

class _VentureXAppState extends State<VentureXApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _router = buildRouter(widget.app, settings: widget.settings);
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: widget.app),
        Provider<SettingsStore>.value(value: widget.settings),
        Provider<BiometricService>.value(value: widget.biometrics),
        Provider<AnalyticsCoordinator>.value(value: widget.analytics),
        ChangeNotifierProvider(create: (_) => DirectoryState()),
        ChangeNotifierProvider(create: (_) => EvaluationState()),
        ChangeNotifierProvider(create: (_) => ReviewState()),
      ],
      child: DynamicColorBuilder(
        builder: (lightDynamic, darkDynamic) => ListenableBuilder(
          listenable: widget.settings.settingsListenable,
          builder: (context, _) {
            final useDynamic = widget.settings.dynamicColor.value &&
                lightDynamic != null &&
                darkDynamic != null;
            final light = useDynamic
                ? buildVxTheme(
                    colorScheme: ColorScheme.fromSeed(
                      seedColor: lightDynamic.primary,
                      brightness: Brightness.light,
                    ),
                  )
                : buildVxTheme();
            final dark = useDynamic
                ? buildVxTheme(
                    colorScheme: ColorScheme.fromSeed(
                      seedColor: darkDynamic.primary,
                      brightness: Brightness.dark,
                    ),
                  )
                : buildVxTheme(brightness: Brightness.dark);
            return MaterialApp.router(
              title: 'VentureX',
              debugShowCheckedModeBanner: false,
              theme: light,
              darkTheme: dark,
              themeMode: _themeMode(widget.settings.themeMode.value),
              routerConfig: _router,
            );
          },
        ),
      ),
    );
  }

  ThemeMode _themeMode(VxThemeMode mode) => switch (mode) {
        VxThemeMode.light => ThemeMode.light,
        VxThemeMode.dark => ThemeMode.dark,
        VxThemeMode.system => ThemeMode.system,
      };
}
