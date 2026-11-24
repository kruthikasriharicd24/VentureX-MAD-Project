import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/widgets/design.dart';

/// Adaptive app shell: bottom navigation on phones, a persistent rail plus a
/// contextual pane on tablets/desktops. [PopScope] gives predictive-back a
/// single place to hook analytics/haptics without swallowing system back.
class MainShell extends StatelessWidget {
  const MainShell({super.key, required this.child, required this.location});

  final Widget child;
  final String location;

  int get _index {
    if (location.startsWith(VxRoutes.companies)) return 1;
    if (location.startsWith(VxRoutes.evaluate)) return 2;
    if (location.startsWith(VxRoutes.history) ||
        location.startsWith('/result/') ||
        location.startsWith('/idea/') ||
        location.startsWith('/compare/')) {
      return 3;
    }
    if (location.startsWith(VxRoutes.profile)) return 4;
    return 0;
  }

  static const _destinations = [
    NavigationDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard), label: 'Home'),
    NavigationDestination(icon: Icon(Icons.business_outlined), selectedIcon: Icon(Icons.business), label: 'Companies'),
    NavigationDestination(icon: Icon(Icons.lightbulb_outline), selectedIcon: Icon(Icons.lightbulb), label: 'Evaluate'),
    NavigationDestination(icon: Icon(Icons.history), label: 'History'),
    NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Profile'),
  ];

  static const _routes = [
    VxRoutes.home,
    VxRoutes.companies,
    VxRoutes.evaluate,
    VxRoutes.history,
    VxRoutes.profile,
  ];

  @override
  Widget build(BuildContext context) {
    final index = _index;
    final wide = MediaQuery.sizeOf(context).width >= 840;

    return PopScope<dynamic>(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop && index != 0) {
          // Predictive back returns to the stable home tab from a tab change.
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted && _index == index) context.go(VxRoutes.home);
          });
        }
      },
      child: Scaffold(
        body: wide
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.surface,
                      border: Border(
                        right: BorderSide(
                          color: VxTokens.outline(context),
                        ),
                      ),
                    ),
                    child: NavigationRail(
                      selectedIndex: index > 4 ? 0 : index,
                      onDestinationSelected: (selected) {
                        if (selected != index) context.go(_routes[selected]);
                      },
                      labelType: NavigationRailLabelType.all,
                      minWidth: 96,
                      extended: false,
                      leading: Padding(
                        padding: const EdgeInsets.only(
                          top: VxSpacing.lg,
                          bottom: VxSpacing.lg,
                        ),
                        child: BrandMark(size: 42),
                      ),
                      destinations: const [
                        NavigationRailDestination(icon: Icon(Icons.space_dashboard_outlined), selectedIcon: Icon(Icons.space_dashboard), label: Text('Home')),
                        NavigationRailDestination(icon: Icon(Icons.business_outlined), selectedIcon: Icon(Icons.business), label: Text('Companies')),
                        NavigationRailDestination(icon: Icon(Icons.lightbulb_outline), selectedIcon: Icon(Icons.lightbulb), label: Text('Evaluate')),
                        NavigationRailDestination(icon: Icon(Icons.history), label: Text('History')),
                        NavigationRailDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: Text('Profile')),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Align(
                      alignment: Alignment.topCenter,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: VxTokens.maxContentWidth,
                        ),
                        child: child,
                      ),
                    ),
                  ),
                  const SizedBox(width: VxSpacing.md),
                  SizedBox(width: 272, child: _ContextPane(location: location)),
                ],
              )
            : child,
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: index > 4 ? 0 : index,
                onDestinationSelected: (selected) {
                  if (selected != index) context.go(_routes[selected]);
                },
                destinations: _destinations,
              ),
      ),
    );
  }
}

class _ContextPane extends StatelessWidget {
  const _ContextPane({required this.location});

  final String location;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: VxSpacing.lg),
      child: SingleChildScrollView(
        child: VxTonalCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              VxSectionHeader(
                title: 'Workspace',
                subtitle: 'Local evidence at a glance',
                icon: Icons.space_dashboard_outlined,
              ),
              const SizedBox(height: VxSpacing.md),
              VxMetricTile(
                value: '${app.companies.length}',
                label: 'Companies',
                icon: Icons.business_outlined,
                color: VxColors.primary,
              ),
              const SizedBox(height: VxSpacing.sm),
              VxMetricTile(
                value: '${app.reviews.length}',
                label: 'Reviews',
                icon: Icons.rate_review_outlined,
                color: VxColors.tertiary,
              ),
              const SizedBox(height: VxSpacing.sm),
              VxMetricTile(
                value: '${app.evaluations.length}',
                label: 'Evaluations',
                icon: Icons.analytics_outlined,
                color: VxColors.secondary,
              ),
              const Divider(height: VxSpacing.lg),
              VxSentimentPill(
                label: '100% ON-DEVICE',
                icon: Icons.lock_outline,
                color: VxColors.positive,
              ),
              const SizedBox(height: VxSpacing.sm),
              Text(
                'Every score is computed on this device from local reviews. '
                'No account data leaves the phone.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
