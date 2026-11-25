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

    // Never hijack predictive back: a detail screen must pop to its parent,
    // not teleport to Home. The shell stays transparent to system navigation.
    return PopScope<dynamic>(
      canPop: true,
      child: Scaffold(
        appBar: _WorkspaceAppBar(location: location),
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
            : SafeArea(
                top: false,
                child: Container(
                  margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: VxTokens.outline(context).withValues(alpha: 0.35),
                    ),
                    boxShadow: VxElevation.soft,
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: NavigationBar(
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    selectedIndex: index > 4 ? 0 : index,
                    onDestinationSelected: (selected) {
                      if (selected != index) context.go(_routes[selected]);
                    },
                    destinations: _destinations,
                  ),
                ),
              ),
      ),
    );
  }
}

/// A persistent command bar makes every workspace screen feel like one
/// professional product instead of a stack of independent Material pages.
class _WorkspaceAppBar extends StatelessWidget implements PreferredSizeWidget {
  const _WorkspaceAppBar({required this.location});

  final String location;

  (String, String) get _heading {
    if (location.startsWith(VxRoutes.companies)) {
      final detail = RegExp(r'^/companies/\d+').hasMatch(location);
      return detail
          ? ('Company intelligence', 'Evidence behind the recommendation')
          : ('Company directory', '25 local profiles · 150 local reviews');
    }
    if (location.startsWith(VxRoutes.evaluate)) {
      return ('Idea evaluator', 'Classical scoring, fully explainable');
    }
    if (location.startsWith(VxRoutes.history) ||
        location.startsWith('/result/') ||
        location.startsWith('/idea/') ||
        location.startsWith('/compare/')) {
      return ('Decision history', 'Compare and revisit your verdicts');
    }
    if (location.startsWith(VxRoutes.profile)) {
      return ('Founder workspace', 'Preferences, privacy and demo tools');
    }
    return ('Overview', 'Your local founder command centre');
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final scheme = Theme.of(context).colorScheme;
    final heading = _heading;
    final initials = (app.user?.displayName ?? 'VentureX')
        .trim()
        .split(RegExp(r'\s+'))
        .take(2)
        .map((word) => word.isEmpty ? '' : word[0].toUpperCase())
        .join();

    return AppBar(
      automaticallyImplyLeading: false,
      toolbarHeight: 78,
      surfaceTintColor: Colors.transparent,
      title: Row(
        children: [
          const BrandMark(size: 40),
          const SizedBox(width: VxSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  heading.$1,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  heading.$2,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: VxTokens.muted(context),
                      ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        Semantics(
          label: 'Local only',
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: VxColors.positive.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(VxRadius.pill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: VxColors.positiveBright,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'LOCAL',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: VxColors.positive,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: VxSpacing.sm),
        IconButton(
          tooltip: 'Search companies',
          icon: const Icon(Icons.search_rounded),
          onPressed: () => context.go(VxRoutes.companies),
        ),
        const SizedBox(width: VxSpacing.xs),
        Padding(
          padding: const EdgeInsets.only(right: VxSpacing.md),
          child: CircleAvatar(
            radius: 18,
            backgroundColor: scheme.primaryContainer,
            child: Text(
              initials.isEmpty ? 'V' : initials,
              style: TextStyle(
                color: scheme.onPrimaryContainer,
                fontWeight: FontWeight.w800,
                fontSize: 12,
              ),
            ),
          ),
        ),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          color: VxTokens.outline(context).withValues(alpha: 0.45),
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(79);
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
