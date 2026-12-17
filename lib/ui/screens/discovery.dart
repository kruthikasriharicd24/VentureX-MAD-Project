import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/config.dart';
import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/state/discovery_state.dart';
import 'package:venturex/ui/widgets/idea_card.dart';
import 'package:venturex/ui/widgets/notifications_panel.dart';

/// Online-first startup discovery feed. Rendered inside the app shell so the
/// navigation chrome stays consistent with the rest of VentureX.
class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen({super.key});

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen> {
  final _search = TextEditingController();
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DiscoveryState>().load();
    });
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _searchChanged(String value) {
    _searchDebounce?.cancel();

    _searchDebounce = Timer(
      const Duration(milliseconds: 320),
      () => context.read<DiscoveryState>().setQuery(value),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DiscoveryState>();
    final app = context.watch<AppState>();
    final wide = MediaQuery.sizeOf(context).width >= 900;

    return VxRefreshable(
      onRefresh: state.load,
      child: ListView(
        padding: const EdgeInsets.all(VxTokens.spaceMd),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: VxTokens.maxContentWidth,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // HERO SECTION
                  VxHero(
                    eyebrow: VxConfig.workspaceLabel,
                    title: 'Discover ideas worth backing',
                    subtitle:
                        'Read what founders are building, see real feedback and decide what deserves your attention.',
                    child: Wrap(
                      spacing: VxTokens.spaceSm,
                      runSpacing: VxTokens.spaceSm,
                      children: [
                        SizedBox(
                          height: VxTokens.hitTarget,
                          child: OutlinedButton.icon(
                            onPressed: () => context.go(
                              app.isReviewer
                                  ? VxRoutes.reviewer
                                  : VxRoutes.publish,
                            ),
                            icon: Icon(
                              app.isReviewer
                                  ? Icons.rate_review_outlined
                                  : Icons.auto_stories_outlined,
                              size: 17,
                            ),
                            label: Text(
                              app.isReviewer
                                  ? 'Reviewer workspace'
                                  : 'Publish your idea',
                            ),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: VxTokens.onBrand(context),
                              side: BorderSide(
                                color: VxTokens.onBrand(context)
                                    .withValues(alpha: 0.7),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: VxRadius.mdAll,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          height: VxTokens.hitTarget,
                          child: OutlinedButton.icon(
                            onPressed: () => context.go(VxRoutes.areas),
                            icon: const Icon(
                              Icons.public_outlined,
                              size: 17,
                            ),
                            label: const Text('Market areas'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: VxTokens.onBrand(context),
                              side: BorderSide(
                                color: VxTokens.onBrand(context)
                                    .withValues(alpha: 0.7),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: VxRadius.mdAll,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(
                          height: VxTokens.hitTarget,
                          child: OutlinedButton.icon(
                            onPressed: () => showNotificationsPanel(context),
                            icon: const Icon(
                              Icons.notifications_none,
                              size: 17,
                            ),
                            label: const Text('Notifications'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: VxTokens.onBrand(context),
                              side: BorderSide(
                                color: VxTokens.onBrand(context)
                                    .withValues(alpha: 0.7),
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: VxRadius.mdAll,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: VxTokens.spaceLg),

                  // SEARCH
                  VxSearchField(
                    controller: _search,
                    hint: 'Search ideas, categories or problems',
                    onChanged: _searchChanged,
                    onClear: () {
                      _searchDebounce?.cancel();
                      state.setQuery('');
                    },
                  ),

                  const SizedBox(height: VxTokens.spaceSm),

                  // CATEGORY FILTERS AND SORTING
                  // Separate rows prevent overlap on narrow screens.
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Horizontally scrollable categories.
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (final category in state.categories)
                              Padding(
                                padding: const EdgeInsets.only(
                                  right: VxTokens.spaceXs,
                                ),
                                child: FilterChip(
                                  label: Text(category),
                                  selected: state.category == category,
                                  onSelected: (_) =>
                                      state.setCategory(category),
                                ),
                              ),
                          ],
                        ),
                      ),

                      const SizedBox(height: VxTokens.spaceXs),

                      // Sorting dropdown aligned to the right.
                      Align(
                        alignment: Alignment.centerRight,
                        child: DropdownButton<String>(
                          value: state.sort,
                          underline: const SizedBox.shrink(),
                          items: const [
                            DropdownMenuItem(
                              value: 'recent',
                              child: Text('Recent'),
                            ),
                            DropdownMenuItem(
                              value: 'rating',
                              child: Text('Top rated'),
                            ),
                            DropdownMenuItem(
                              value: 'discussed',
                              child: Text('Most discussed'),
                            ),
                            DropdownMenuItem(
                              value: 'title',
                              child: Text('A–Z'),
                            ),
                          ],
                          onChanged: (value) {
                            if (value != null) {
                              state.setSort(value);
                            }
                          },
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: VxTokens.spaceLg),

                  // LOADING STATE
                  if (state.loading && state.ideas.isEmpty)
                    const SizedBox(
                      height: 220,
                      child: VxShimmer(
                        width: double.infinity,
                        height: 220,
                      ),
                    )

                  // ERROR STATE
                  else if (state.error != null && state.ideas.isEmpty)
                    VxErrorState(
                      message: state.error!,
                      onRetry: state.load,
                    )

                  // EMPTY STATE
                  else if (state.ideas.isEmpty)
                    VxEmptyState(
                      title: 'No ideas here yet',
                      message:
                          'Try another category or publish the first idea.',
                      actionLabel: 'Publish an idea',
                      onAction: () => context.go(VxRoutes.publish),
                    )

                  // STARTUP IDEAS
                  else ...[
                    IdeaRail(
                      title: 'Featured ideas',
                      subtitle:
                          'The strongest early signals from the community',
                      ideas: state.featured,
                      onOpen: (idea) => context.go(
                        VxRoutes.startupDetail(idea.id),
                      ),
                      onSave: (idea) => state.toggleSave(idea.id),
                    ),

                    const SizedBox(height: VxTokens.spaceLg),

                    IdeaRail(
                      title: 'Trending now',
                      subtitle: 'Ideas people are discussing the most',
                      ideas: state.trending,
                      onOpen: (idea) => context.go(
                        VxRoutes.startupDetail(idea.id),
                      ),
                      onSave: (idea) => state.toggleSave(idea.id),
                    ),

                    const SizedBox(height: VxTokens.spaceLg),

                    VxSectionHeader(
                      title: 'Recently published',
                      subtitle: 'Fresh thinking, straight from founders',
                      icon: Icons.auto_stories_outlined,
                    ),

                    const SizedBox(height: VxTokens.spaceSm),

                    // RESPONSIVE IDEA GRID
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columns =
                            wide && constraints.maxWidth > 900 ? 3 : 2;

                        final width = (constraints.maxWidth -
                                VxTokens.spaceSm * (columns - 1)) /
                            columns;

                        return Wrap(
                          spacing: VxTokens.spaceSm,
                          runSpacing: VxTokens.spaceSm,
                          children: [
                            for (final idea in state.ideas)
                              SizedBox(
                                width: width,
                                child: IdeaCard(
                                  idea: idea,
                                  width: double.infinity,
                                  onTap: () => context.go(
                                    VxRoutes.startupDetail(
                                      idea.id,
                                    ),
                                  ),
                                  onSave: () => state.toggleSave(idea.id),
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
