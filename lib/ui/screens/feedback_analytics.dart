import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/config.dart';
import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/data/backend.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/state/discovery_state.dart';

/// Feedback analytics derived from stored reviews, not hardcoded figures.
class FeedbackAnalyticsScreen extends StatefulWidget {
  const FeedbackAnalyticsScreen({super.key});

  @override
  State<FeedbackAnalyticsScreen> createState() =>
      _FeedbackAnalyticsScreenState();
}

class _FeedbackAnalyticsScreenState extends State<FeedbackAnalyticsScreen> {
  String? _ownerId;
  bool _checkingOwner = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final backend = context.read<Backend>();
      if (backend.isCloud) {
        _ownerId = backend.supabase.client?.auth.currentUser?.id;
      } else {
        _ownerId = 'demo-${context.read<AppState>().user?.id ?? 0}';
      }
      if (mounted) setState(() => _checkingOwner = false);
      if (_ownerId != null && _ownerId!.isNotEmpty) {
        context.read<DiscoveryState>().loadAnalytics(_ownerId!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_checkingOwner) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }
    if (_ownerId == null || _ownerId!.isEmpty) {
      return Scaffold(
        body: Center(
          child: VxEmptyState(
            title: 'Sign in to see analytics',
            message: 'Feedback numbers appear once your workspace is connected.',
            actionLabel: 'Go to sign in',
            onAction: () => context.go(VxRoutes.login),
          ),
        ),
      );
    }
    final state = context.watch<DiscoveryState>();
    final analytics = state.analytics;
    final maxAspect = analytics.aspects.isEmpty
        ? 1
        : analytics.aspects.values.reduce((a, b) => a > b ? a : b);

    return VxRefreshable(
      onRefresh: () async {
        final id = _ownerId;
        if (id != null && id.isNotEmpty) {
          await state.loadAnalytics(id);
        }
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
                    title: 'Feedback analytics',
                    subtitle:
                        'Every number here is calculated from reviews stored in your workspace.',
                    child: VxSentimentPill(
                      label: state.isCloud ? 'LIVE DATA' : 'DEMO DATA',
                      icon: Icons.analytics_outlined,
                      color: VxTokens.onBrand(context),
                    ),
                  ),
                  const SizedBox(height: VxTokens.spaceLg),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final columns = constraints.maxWidth >= 760 ? 4 : 2;
                      final width =
                          (constraints.maxWidth - VxTokens.spaceSm * (columns - 1)) /
                          columns;
                      return Wrap(
                        spacing: VxTokens.spaceSm,
                        runSpacing: VxTokens.spaceSm,
                        children: [
                          SizedBox(
                            width: width,
                            child: VxMetricTile(
                              value: '${analytics.reviewCount}',
                              label: 'Reviews',
                              icon: Icons.rate_review_outlined,
                              color: VxTokens.primary(context),
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: VxMetricTile(
                              value: analytics.averageRating == 0
                                  ? '—'
                                  : analytics.averageRating.toStringAsFixed(1),
                              label: 'Average rating',
                              icon: Icons.star_outline,
                              color: VxTokens.warning(context),
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: VxMetricTile(
                              value: '${analytics.savedCount}',
                              label: 'Saves',
                              icon: Icons.bookmark_outline,
                              color: VxTokens.warning(context),
                            ),
                          ),
                          SizedBox(
                            width: width,
                            child: VxMetricTile(
                              value: '${analytics.publishedCount}',
                              label: 'Published ideas',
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
                    title: 'Aspects mentioned in feedback',
                    subtitle: 'What reviewers repeatedly call out',
                    icon: Icons.tune,
                  ),
                  const SizedBox(height: VxTokens.spaceSm),
                  VxTonalCard(
                    child: analytics.aspects.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(VxTokens.spaceMd),
                            child: Text(
                              'No aspects have been mentioned yet. Structured reviews will populate this chart.',
                            ),
                          )
                        : Column(
                            children: [
                              for (final entry in analytics.aspects.entries.toList()
                                ..sort((a, b) => b.value.compareTo(a.value)))
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      vertical: VxTokens.spaceXs),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        width: 120,
                                        child: Text(
                                          entry.key,
                                          overflow: TextOverflow.ellipsis,
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall,
                                        ),
                                      ),
                                      const SizedBox(width: VxTokens.spaceSm),
                                      Expanded(
                                        child: LinearProgressIndicator(
                                          value: entry.value / maxAspect,
                                          minHeight: 8,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                      ),
                                      const SizedBox(width: VxTokens.spaceSm),
                                      SizedBox(
                                        width: 28,
                                        child: Text(
                                          '${entry.value}',
                                          textAlign: TextAlign.right,
                                          style: Theme.of(context)
                                              .textTheme
                                              .labelSmall,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                  ),
                  const SizedBox(height: VxTokens.spaceLg),
                  VxTonalCard(
                    color: Theme.of(context).colorScheme.primaryContainer,
                    child: Row(
                      children: [
                        Icon(Icons.lightbulb_outline,
                            color: Theme.of(context).colorScheme.primary),
                        const SizedBox(width: VxTokens.spaceSm),
                        Expanded(
                          child: Text(
                            'Average sentiment: ${analytics.averageSentiment.toStringAsFixed(2)}. Use this with the review text before deciding what to change.',
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: VxTokens.spaceSm),
                  OutlinedButton.icon(
                    onPressed: () => context.go(VxRoutes.creator),
                    icon: const Icon(Icons.dashboard_outlined),
                    label: const Text('Open creator dashboard'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
