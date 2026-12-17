import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/core/settings_store.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/widgets/design.dart';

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
    if (app != null && !app.initialized) return;
    _timer = Timer(_hold, _routeOnwards);
  }

  void _routeOnwards() {
    if (!mounted) return;
    final router = GoRouter.maybeOf(context);
    if (router == null) return;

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
              child: VxBotanical(
                size: 360,
                color: Colors.white,
                opacity: 0.10,
                mirrored: true,
              ),
            ),
            Positioned(
              bottom: -170,
              left: -120,
              child: VxBotanical(
                size: 420,
                color: Colors.white,
                opacity: 0.07,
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
              left: 24,
              right: 24,
              child: VxEnter(
                child: Text(
                  'From bold ideas to informed decisions.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                        letterSpacing: 0.5,
                        fontWeight: FontWeight.w500,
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
