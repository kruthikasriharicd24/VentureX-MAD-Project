import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/config.dart';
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
                        NavigationRailDestination(
                            icon: Icon(Icons.space_dashboard_outlined),
                            selectedIcon: Icon(Icons.space_dashboard),
                            label: Text('Home')),
                        NavigationRailDestination(
                            icon: Icon(Icons.business_outlined),
                            selectedIcon: Icon(Icons.business),
                            label: Text('Companies')),
                        NavigationRailDestination(
                            icon: Icon(Icons.lightbulb_outline),
                            selectedIcon: Icon(Icons.lightbulb),
                            label: Text('Evaluate')),
                        NavigationRailDestination(
                            icon: Icon(Icons.history), label: Text('History')),
                        NavigationRailDestination(
                            icon: Icon(Icons.person_outline),
                            selectedIcon: Icon(Icons.person),
                            label: Text('Profile')),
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
                  margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                  decoration: BoxDecoration(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFF0B0F14)
                        : Theme.of(context).colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: VxTokens.outline(context).withValues(alpha: 0.9),
                    ),
                    boxShadow: VxElevation.soft,
                  ),
                  child: Row(
                    children: [
                      _NavItem(
                        icon: Icons.home_outlined,
                        activeIcon: Icons.home_rounded,
                        label: 'Home',
                        selected: index == 0,
                        onTap: () => context.go(_routes[0]),
                      ),
                      _NavItem(
                        icon: Icons.grid_view_outlined,
                        activeIcon: Icons.grid_view_rounded,
                        label: 'Companies',
                        selected: index == 1,
                        onTap: () => context.go(_routes[1]),
                      ),
                      _NavItem(
                        icon: Icons.bolt_rounded,
                        activeIcon: Icons.bolt_rounded,
                        label: 'Evaluate',
                        selected: index == 2,
                        accent: true,
                        onTap: () => context.go(_routes[2]),
                      ),
                      _NavItem(
                        icon: Icons.history_rounded,
                        activeIcon: Icons.history_rounded,
                        label: 'History',
                        selected: index == 3,
                        onTap: () => context.go(_routes[3]),
                      ),
                      _NavItem(
                        icon: Icons.person_outline_rounded,
                        activeIcon: Icons.person_rounded,
                        label: 'Profile',
                        selected: index == 4,
                        onTap: () => context.go(_routes[4]),
                      ),
                    ],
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
    if (location.startsWith(VxRoutes.notifications)) {
      return ('Notifications', 'Activity from your connected workspace');
    }
    if (location.startsWith(VxRoutes.feedback)) {
      return ('Feedback analytics', 'Signals calculated from stored reviews');
    }
    if (location.startsWith(VxRoutes.creator)) {
      return ('Creator dashboard', 'Your published ideas and their feedback');
    }
    if (location.startsWith(VxRoutes.reviewer)) {
      return (
        'Reviewer workspace',
        'Your structured feedback and review history'
      );
    }
    if (location.startsWith(VxRoutes.areas)) {
      return ('Geographic analysis', 'Normalized area evidence and comparison');
    }
    if (location.startsWith(VxRoutes.dashboard)) {
      return ('Local decision desk', 'Preserved evaluator analytics workspace');
    }
    if (location.startsWith(VxRoutes.discover) || location == VxRoutes.home) {
      return ('Discover', 'Ideas worth your attention');
    }
    if (location.startsWith(VxRoutes.companies)) {
      final detail = RegExp(r'^/companies/\d+').hasMatch(location);
      return detail
          ? ('Company intelligence', 'Evidence behind the recommendation')
          : ('Company directory', 'Community profiles and reviews');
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
      return ('Workspace profile', 'Role, location and account preferences');
    }
    return ('Overview', 'Your founder workspace');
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
          label: VxConfig.isCloudConfigured
              ? 'Supabase connected'
              : 'Supabase setup required',
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: VxConfig.isCloudConfigured
                  ? VxTokens.positive(context).withValues(alpha: 0.12)
                  : VxTokens.warning(context).withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(VxRadius.pill),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: VxConfig.isCloudConfigured
                        ? VxTokens.positive(context)
                        : VxTokens.warning(context),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  VxConfig.isCloudConfigured ? 'CONNECTED' : 'SETUP',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: VxConfig.isCloudConfigured
                            ? VxTokens.positive(context)
                            : VxTokens.warning(context),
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
          tooltip: 'Search ideas',
          icon: const Icon(Icons.search_rounded),
          onPressed: () => context.go(VxRoutes.discover),
        ),
        IconButton(
          tooltip: 'Notifications',
          icon: const Icon(Icons.notifications_none),
          onPressed: () => context.go(VxRoutes.notifications),
        ),
        const SizedBox(width: VxSpacing.xs),
        Padding(
          padding: const EdgeInsets.only(right: VxSpacing.md),
          child: Tooltip(
            message: 'Open profile',
            child: IconButton(
              onPressed: () => context.go(VxRoutes.profile),
              icon: CircleAvatar(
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

/// One destination in the floating phone bar. The middle item is the lime
/// action from the reference; the rest stay quiet until selected.
class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
    this.accent = false,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final active = dark ? VxColors.lime : scheme.primary;
    final idle = scheme.onSurfaceVariant;
    final color = selected ? active : idle;

    return Expanded(
      child: Semantics(
        button: true,
        selected: selected,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (accent)
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: dark ? VxColors.lime : scheme.primary,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: (dark ? VxColors.lime : scheme.primary)
                              .withValues(alpha: 0.35),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(
                      icon,
                      size: 23,
                      color: dark ? VxColors.night : scheme.onPrimary,
                    ),
                  )
                else
                  SizedBox(
                    height: 42,
                    child: Icon(
                      selected ? activeIcon : icon,
                      size: 22,
                      color: color,
                    ),
                  ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10,
                    height: 1.2,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: color,
                  ),
                ),
              ],
            ),
          ),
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
                subtitle: VxConfig.isCloudConfigured
                    ? 'Community evidence at a glance'
                    : 'Connect Supabase to load evidence',
                icon: Icons.space_dashboard_outlined,
              ),
              const SizedBox(height: VxSpacing.md),
              VxMetricTile(
                value: '${app.companies.length}',
                label: 'Companies',
                icon: Icons.business_outlined,
                color: VxTokens.primary(context),
              ),
              const SizedBox(height: VxSpacing.sm),
              VxMetricTile(
                value: '${app.reviews.length}',
                label: 'Reviews',
                icon: Icons.rate_review_outlined,
                color: VxTokens.warning(context),
              ),
              const SizedBox(height: VxSpacing.sm),
              VxMetricTile(
                value: '${app.evaluations.length}',
                label: 'Evaluations',
                icon: Icons.analytics_outlined,
                color: VxTokens.positive(context),
              ),
              const Divider(height: VxSpacing.lg),
              VxSentimentPill(
                label: VxConfig.isCloudConfigured
                    ? 'SUPABASE CONNECTED'
                    : 'SETUP REQUIRED',
                icon: VxConfig.isCloudConfigured
                    ? Icons.cloud_done_outlined
                    : Icons.cloud_off_outlined,
                color: VxConfig.isCloudConfigured
                    ? VxTokens.positive(context)
                    : VxTokens.warning(context),
              ),
              const SizedBox(height: VxSpacing.sm),
              Text(
                'Scores are computed from stored reviews with a visible formula. '
                'Supabase is the source of truth for accounts, ideas and reviews.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
