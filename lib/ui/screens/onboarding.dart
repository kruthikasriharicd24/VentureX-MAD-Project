import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/core/settings_store.dart';
import 'package:venturex/state/app_state.dart';

/// Three-page first-run story. Completed once, then never shown again.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const List<String> _steps = ['Discover', 'Evaluate', 'Decide'];
  static const List<_Page> _pages = [
    _Page(
      eyebrow: 'Welcome to VentureX',
      title: 'See the signal, not the noise.',
      subtitle:
          'Turn scattered founder interviews into one clear, evidence-backed view of an idea.',
      icon: Icons.travel_explore_outlined,
      points: [
        'Share ideas with the community',
        'Explain every signal',
        'Keep your evidence'
      ],
    ),
    _Page(
      eyebrow: 'A method you can trust',
      title: 'Score ideas with a repeatable rubric.',
      subtitle:
          'VentureX weighs demand, pain and differentiation so ideas can be compared fairly.',
      icon: Icons.analytics_outlined,
      points: [
        'Consistent scoring',
        'Common feedback themes',
        'Side-by-side comparison'
      ],
    ),
    _Page(
      eyebrow: 'From evidence to action',
      title: 'Leave with a verdict you can defend.',
      subtitle:
          'Export a readable report and revisit the evidence behind every recommendation.',
      icon: Icons.description_outlined,
      points: [
        'Go / tweak / no-go verdict',
        'Shareable PDF report',
        'Owner-scoped access'
      ],
    ),
  ];

  int _page = 0;
  int _direction = 1;

  void _next() {
    if (_page < _pages.length - 1) {
      setState(() {
        _direction = 1;
        _page++;
      });
      return;
    }
    unawaited(_finish());
  }

  void _back() {
    if (_page == 0) return;
    setState(() {
      _direction = -1;
      _page--;
    });
  }

  Future<void> _finish() async {
    // Safe fallbacks keep the screen usable in isolated widget tests.
    final settings = Provider.of<SettingsStore?>(context, listen: false);
    await settings?.completeOnboarding();
    if (!mounted) return;
    final signedIn =
        Provider.of<AppState?>(context, listen: false)?.isSignedIn ?? false;
    GoRouter.maybeOf(context)?.go(signedIn ? VxRoutes.home : VxRoutes.login);
  }

  @override
  Widget build(BuildContext context) {
    final page = _pages[_page];
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: const EdgeInsets.all(VxSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: VxStepProgress(steps: _steps, current: _page),
                        ),
                        const SizedBox(width: VxSpacing.sm),
                        TextButton(
                          onPressed: _finish,
                          child: const Text('Skip'),
                        ),
                      ],
                    ),
                    const SizedBox(height: VxSpacing.lg),
                    VxPageTransition(
                      page: _page,
                      direction: _direction,
                      child: VxEnter(
                        child: VxHero(
                          eyebrow: page.eyebrow,
                          title: page.title,
                          subtitle: page.subtitle,
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 44,
                                decoration: BoxDecoration(
                                  color: VxTokens.onBrand(context)
                                      .withValues(alpha: 0.18),
                                  borderRadius: VxRadius.mdAll,
                                ),
                                child: Icon(
                                  page.icon,
                                  color: VxTokens.onBrand(context),
                                  size: 24,
                                ),
                              ),
                              const SizedBox(width: VxSpacing.sm),
                              Text(
                                ' ${_page + 1} / ${_pages.length}',
                                style: Theme.of(context)
                                    .textTheme
                                    .labelLarge
                                    ?.copyWith(
                                      color: VxTokens.onBrand(context)
                                          .withValues(alpha: 0.85),
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: VxSpacing.lg),
                    VxStagger(
                      children: [
                        for (final point in page.points)
                          VxTonalCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: VxSpacing.md,
                              vertical: VxSpacing.sm,
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
                                  size: 20,
                                  color: VxTokens.primary(context),
                                ),
                                const SizedBox(width: VxSpacing.sm),
                                Expanded(
                                    child: Text(point,
                                        style: VxType.body(context))),
                              ],
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: VxSpacing.xl),
                    Row(
                      children: [
                        if (_page > 0)
                          TextButton.icon(
                            onPressed: _back,
                            icon: const Icon(Icons.arrow_back, size: 18),
                            label: const Text('Back'),
                          ),
                        const Spacer(),
                        VxPrimaryButton(
                          label: _page == _pages.length - 1
                              ? 'Get started'
                              : 'Continue',
                          onPressed: _next,
                          icon: _page == _pages.length - 1
                              ? Icons.rocket_launch
                              : Icons.arrow_forward,
                          expand: false,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Page {
  const _Page({
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.points,
  });

  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData icon;
  final List<String> points;
}
