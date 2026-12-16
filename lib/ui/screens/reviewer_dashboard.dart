import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/config.dart';
import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/data/cloud_models.dart';
import 'package:venturex/state/discovery_state.dart';

/// Reviewer-facing workspace. It is deliberately separate from the founder
/// dashboard: reviewers see the feedback they wrote, not someone else's idea
/// management tools.
class ReviewerDashboardScreen extends StatefulWidget {
  const ReviewerDashboardScreen({super.key});

  @override
  State<ReviewerDashboardScreen> createState() =>
      _ReviewerDashboardScreenState();
}

class _ReviewerDashboardScreenState extends State<ReviewerDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final state = context.read<DiscoveryState>();
      await state.load();
      await state.loadMyReviews();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<DiscoveryState>();
    final reviews = state.myReviews;
    final average = reviews.isEmpty
        ? 0.0
        : reviews.fold<int>(0, (sum, review) => sum + review.rating) /
            reviews.length;
    final ideasById = {for (final idea in state.ideas) idea.id: idea};

    return VxRefreshable(
      onRefresh: () async {
        await state.load();
        await state.loadMyReviews();
      },
      child: ListView(
        padding: const EdgeInsets.all(VxTokens.spaceMd),
        children: [
          Center(
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: VxTokens.maxContentWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  VxHero(
                    eyebrow: VxConfig.workspaceLabel,
                    title: 'Reviewer workspace',
                    subtitle:
                        'Your structured feedback, the ideas you helped and the signals you contributed.',
                    child: Wrap(
                      spacing: VxTokens.spaceSm,
                      runSpacing: VxTokens.spaceSm,
                      children: [
                        VxSentimentPill(
                          label: '${reviews.length} reviews submitted',
                          icon: Icons.rate_review_outlined,
                          color: VxTokens.onBrand(context),
                        ),
                        VxSentimentPill(
                          label: state.isCloud
                              ? 'SUPABASE DATA'
                              : 'SETUP REQUIRED',
                          icon: state.isCloud
                              ? Icons.cloud_done_outlined
                              : Icons.cloud_off_outlined,
                          color: VxTokens.onBrand(context),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: VxTokens.spaceLg),
                  if (!state.isCloud)
                    VxEmptyState(
                      title: 'Supabase is not configured',
                      message: VxConfig.configErrorMessage,
                      actionLabel: 'Back to discovery',
                      onAction: () => context.go(VxRoutes.discover),
                    )
                  else ...[
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 720 ? 3 : 1;
                        final width = (constraints.maxWidth -
                                VxTokens.spaceSm * (columns - 1)) /
                            columns;
                        return Wrap(
                          spacing: VxTokens.spaceSm,
                          runSpacing: VxTokens.spaceSm,
                          children: [
                            SizedBox(
                              width: width,
                              child: VxMetricTile(
                                value: '${reviews.length}',
                                label: 'Reviews submitted',
                                icon: Icons.rate_review_outlined,
                                color: VxTokens.primary(context),
                              ),
                            ),
                            SizedBox(
                              width: width,
                              child: VxMetricTile(
                                value: average == 0
                                    ? '—'
                                    : average.toStringAsFixed(1),
                                label: 'Average rating given',
                                icon: Icons.star_outline,
                                color: VxTokens.warning(context),
                              ),
                            ),
                            SizedBox(
                              width: width,
                              child: VxMetricTile(
                                value:
                                    '${reviews.map((r) => r.ideaId).toSet().length}',
                                label: 'Ideas reviewed',
                                icon: Icons.auto_stories_outlined,
                                color: VxTokens.positive(context),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: VxTokens.spaceLg),
                    VxSectionHeader(
                      title: 'Your recent feedback',
                      subtitle:
                          'Structured reviews you submitted. Open an idea to review it again or read the response.',
                      icon: Icons.forum_outlined,
                    ),
                    const SizedBox(height: VxTokens.spaceSm),
                    if (state.loading && reviews.isEmpty)
                      const SizedBox(
                        height: 160,
                        child: VxShimmer(width: double.infinity, height: 160),
                      )
                    else if (state.error != null && reviews.isEmpty)
                      VxErrorState(
                        message: state.error!,
                        onRetry: () async {
                          await state.load();
                          await state.loadMyReviews();
                        },
                      )
                    else if (reviews.isEmpty)
                      VxEmptyState(
                        title: 'No reviews yet',
                        message:
                            'Open a startup from discovery and submit structured feedback.',
                        actionLabel: 'Browse startups',
                        onAction: () => context.go(VxRoutes.discover),
                      )
                    else
                      ...reviews.map(
                        (review) => Padding(
                          padding:
                              const EdgeInsets.only(bottom: VxTokens.spaceSm),
                          child: _ReviewTile(
                            review: review,
                            idea: ideasById[review.ideaId],
                          ),
                        ),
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

class _ReviewTile extends StatelessWidget {
  const _ReviewTile({required this.review, required this.idea});

  final StartupReview review;
  final StartupIdea? idea;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return VxTonalCard(
      onTap: idea == null
          ? null
          : () => context.go(VxRoutes.startupDetail(idea!.id)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: scheme.primaryContainer,
            child: Icon(Icons.rate_review_outlined, color: scheme.primary),
          ),
          const SizedBox(width: VxTokens.spaceSm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        idea?.title ?? 'Startup',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    VxRatingBar(rating: review.rating.toDouble()),
                  ],
                ),
                const SizedBox(height: VxTokens.spaceXs),
                Text(
                  review.title,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: VxTokens.spaceXs),
                Text(
                  review.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context)
                      .textTheme
                      .bodySmall
                      ?.copyWith(color: VxTokens.muted(context)),
                ),
                const SizedBox(height: VxTokens.spaceXs),
                Text(
                  _time(review.createdAt),
                  style: Theme.of(context)
                      .textTheme
                      .labelSmall
                      ?.copyWith(color: VxTokens.muted(context)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _time(DateTime value) {
    final difference = DateTime.now().difference(value);
    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inHours < 1) return '${difference.inMinutes}m ago';
    if (difference.inDays < 1) return '${difference.inHours}h ago';
    if (difference.inDays < 7) return '${difference.inDays}d ago';
    return value.toLocal().toString().split(' ').first;
  }
}
