import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/core/settings_store.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/widgets/design.dart';

/// Nullable lookups via `Provider.of<AppState?>` do not match a concrete
/// `ChangeNotifierProvider<AppState>`; use a typed read with a safe fallback so
/// isolated widget tests still work without a provider above the splash.
AppState? _watchApp(BuildContext context) {
  try {
    return context.watch<AppState>();
  } on ProviderNotFoundException {
    return null;
  }
}

AppState? _readApp(BuildContext context) {
  try {
    return context.read<AppState>();
  } on ProviderNotFoundException {
    return null;
  }
}

SettingsStore? _readSettings(BuildContext context) {
  try {
    return context.read<SettingsStore>();
  } on ProviderNotFoundException {
    return null;
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  static const Duration _hold = Duration(milliseconds: 1150);

  Timer? _timer;
  AppState? _app;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = _readApp(context);
    if (identical(_app, app)) return;
    _app?.removeListener(_onAppChanged);
    _app = app;
    _app?.addListener(_onAppChanged);
    _maybeStartTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _app?.removeListener(_onAppChanged);
    super.dispose();
  }

  void _onAppChanged() {
    if (!mounted) return;
    setState(() {});
    _maybeStartTimer();
  }

  void _maybeStartTimer() {
    if (_timer != null) return;
    final app = _app;
    // Without a provider (isolated widget tests) the old finite hold still
    // applies. With a provider, wait for local initialization and never route
    // on the error latch — that state gets a visible retry button instead.
    if (app != null && !app.initialized) return;
    _timer = Timer(_hold, _routeOnwards);
  }

  void _routeOnwards() {
    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    if (router == null) return;

    // Nullable provider lookups give a safe fallback when splash is shown in
    // isolation (for example, in a widget test without a MultiProvider).
    final app = _readApp(context);
    final settings = _readSettings(context);
    if (app != null && !app.initialized) return;
    if (app?.isSignedIn ?? false) {
      router.go(VxRoutes.home);
      return;
    }
    final onboardingDone = settings?.onboardingComplete.value ?? true;
    router.go(onboardingDone ? VxRoutes.login : VxRoutes.onboarding);
  }

  @override
  Widget build(BuildContext context) {
    final app = _watchApp(context);
    final error = app?.initializationError;
    return Scaffold(
      body: Container(
        width: double.infinity,
        height: double.infinity,
        decoration: const BoxDecoration(gradient: VxColors.coolGradient),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned(
              top: -140,
              right: -110,
              child: Container(
                width: 360,
                height: 360,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.07),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Positioned(
              bottom: -170,
              left: -120,
              child: Container(
                width: 420,
                height: 420,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.05),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            VxStagger(
              step: const Duration(milliseconds: 90),
              children: [
                const Center(child: BrandMark(size: 88)),
                Text(
                  'VentureX',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                      ),
                ),
                Text(
                  'Validate ideas with evidence, not guesses',
                  textAlign: TextAlign.center,
                  style: Theme.of(context)
                      .textTheme
                      .bodyMedium
                      ?.copyWith(color: Colors.white.withValues(alpha: 0.82)),
                ),
                const SizedBox(height: VxSpacing.md),
                if (error != null) ...[
                  Text(
                    error,
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: Colors.white.withValues(alpha: 0.9)),
                  ),
                  const SizedBox(height: VxSpacing.sm),
                  FilledButton.icon(
                    onPressed: () => app!.initialize(),
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: VxColors.primary,
                    ),
                  ),
                ] else
                  const _SplashProgress(),
              ],
            ),
            Positioned(
              bottom: 42,
              child: VxEnter(
                child: Text(
                  'OFFLINE  •  EXPLAINABLE  •  ON-DEVICE',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.65),
                        letterSpacing: 1.6,
                      ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Finite reveal line — never a repeating spinner, so pumpAndSettle is safe.
class _SplashProgress extends StatelessWidget {
  const _SplashProgress();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 900),
        curve: VxMotion.standard,
        builder: (context, value, _) => Container(
          width: 160,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.20),
            borderRadius: BorderRadius.circular(VxRadius.pill),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: value.clamp(0.0, 1.0),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(VxRadius.pill),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
