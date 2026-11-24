import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/analytics_cache.dart';
import 'package:venturex/core/designsystem/components.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/core/settings_store.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/logic/sentiment.dart';
import 'package:venturex/logic/trends.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/widgets/chart.dart';
import 'package:venturex/ui/widgets/design.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  String _greeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good morning';
    if (hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final settings = context.watch<SettingsStore>();
    final analytics = context.read<AnalyticsCoordinator>();
    final data = app.dashboard();
    final name = app.user?.displayName.split(' ').first ?? 'Founder';
    final topCategory = data.trends.isEmpty
        ? null
        : data.trends.reduce((a, b) =>
            a.averageSentiment > b.averageSentiment ? a : b);
    final wide = MediaQuery.sizeOf(context).width >= 1000;

    Future<void> refresh() async {
      await analytics.refreshNow(app.repository.database);
      await app.repository.refresh();
    }

    final charts = <Widget>[
      _sentimentCard(context, data, topCategory),
      _momentumCard(context, data),
    ];

    return VxRefreshable(
      onRefresh: refresh,
      child: ListView(
        padding: const EdgeInsets.all(VxTokens.spaceMd),
        children: [
          Center(
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: VxTokens.maxContentWidth),
              child: VxStagger(
                children: [
                  VxHero(
                    eyebrow: 'Offline ready · VentureX',
                    title: '${_greeting()}, $name',
                    subtitle: _heroSubtitle(settings),
                    child: Wrap(
                      spacing: VxTokens.spaceSm,
                      runSpacing: VxTokens.spaceSm,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(
                              minWidth: 160, maxWidth: 220),
                          child: SizedBox(
                            height: 44,
                            child: OutlinedButton.icon(
                              onPressed: () => context.go(VxRoutes.evaluate),
                              icon: const Icon(Icons.lightbulb_outline, size: 17),
                              label: const Text('Evaluate idea'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white70),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(13)),
                              ),
                            ),
                          ),
                        ),
                        ConstrainedBox(
                          constraints: const BoxConstraints(
                              minWidth: 160, maxWidth: 220),
                          child: SizedBox(
                            height: 44,
                            child: OutlinedButton.icon(
                              onPressed: () => context.go(VxRoutes.companies),
                              icon: const Icon(Icons.business_outlined, size: 17),
                              label: const Text('Browse companies'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: Colors.white,
                                side: const BorderSide(color: Colors.white70),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(13)),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  _metrics(data, wide),
                  if (wide)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: charts[0]),
                        const SizedBox(width: VxTokens.spaceMd),
                        Expanded(child: charts[1]),
                      ],
                    )
                  else
                    Column(
                      children: [
                        charts[0],
                        const SizedBox(height: VxTokens.spaceMd),
                        charts[1],
                      ],
                    ),
                  _latestFeedback(context, app, data),
                  const SizedBox(height: VxTokens.spaceLg),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _heroSubtitle(SettingsStore settings) {
    final base = 'Turn local founder feedback into a clear next decision.';
    final updated = settings.lastUpdated.value;
    return updated == null
        ? base
        : '$base\nAnalytics last updated: $updated';
  }

  Widget _metrics(DashboardData data, bool wide) {
    final columns = wide ? 4 : 2;
    final tiles = <Widget>[
      VxMetricTile(
        value: '${data.totalCompanies}',
        label: 'Companies',
        icon: Icons.business,
        color: VxColors.primary,
      ),
      VxMetricTile(
        value: '${data.totalReviews}',
        label: 'Reviews',
        icon: Icons.rate_review,
        color: VxColors.tertiary,
      ),
      VxMetricTile(
        value: '${data.evaluationCount}',
        label: 'Evaluations',
        icon: Icons.analytics,
        color: VxColors.secondary,
      ),
      VxMetricTile(
        value: data.averageViability.toInt().toString(),
        label: 'Avg. viability',
        icon: Icons.speed,
        color: VxColors.warning,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = VxTokens.spaceMd;
        final tileWidth = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final tile in tiles)
              SizedBox(width: tileWidth, height: 144, child: tile),
          ],
        );
      },
    );
  }

  Widget _sentimentCard(
    BuildContext context,
    DashboardData data,
    CategoryTrend? topCategory,
  ) {
    return VxTonalCard(
      padding: const EdgeInsets.fromLTRB(
        VxTokens.spaceMd,
        VxTokens.spaceMd,
        VxTokens.spaceMd,
        VxTokens.spaceSm,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VxSectionHeader(
            icon: Icons.insert_chart_outlined,
            title: 'Sentiment by category',
            subtitle: topCategory == null
                ? 'Reviews are scored on-device'
                : '${topCategory.category} leads at '
                    '${(topCategory.averageSentiment * 100).round()}%',
          ),
          const SizedBox(height: VxTokens.spaceSm),
          SentimentChart(trends: data.trends),
        ],
      ),
    );
  }

  Widget _momentumCard(BuildContext context, DashboardData data) {
    final momentum = data.sentimentMomentum;
    final values = <double>[
      for (final month in data.monthlySentiment) month.averageSentiment,
    ];

    return VxTonalCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          VxSectionHeader(
            icon: Icons.trending_up,
            title: 'Sentiment momentum',
            subtitle: '${MonthlyTrendAnalyzer.describe(data.sentimentMomentum)} · '
                '${momentum >= 0 ? '+' : ''}'
                '${(momentum * 100).toInt()} points',
          ),
          const SizedBox(height: VxTokens.spaceSm),
          VxSparkline(
            values: values,
            color: momentum >= 0 ? VxColors.primary : VxColors.negativeBright,
            height: 64,
          ),
          const SizedBox(height: VxTokens.spaceXs),
          Row(
            children: [
              for (final month in data.monthlySentiment)
                Expanded(
                  child: Text(
                    month.shortLabel.split(' ').first,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context)
                        .textTheme
                        .labelSmall
                        ?.copyWith(color: VxTokens.muted(context)),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _latestFeedback(BuildContext context, AppState app, DashboardData data) {
    final reviews = data.recentReviews;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VxSectionHeader(
          icon: Icons.forum_outlined,
          title: 'Latest feedback',
          subtitle: 'Most recent reviews in your local database',
          actionLabel: 'See all',
          onAction: () => context.go(VxRoutes.companies),
        ),
        const SizedBox(height: VxTokens.spaceSm),
        if (reviews.isEmpty)
          VxTonalCard(
            child: VxEmptyState(
              title: 'No reviews yet.',
              message: 'Feedback you add will appear here as soon as it is saved.',
              icon: Icons.rate_review,
            ),
          )
        else
          ...reviews.map(
            (review) => Padding(
              padding: const EdgeInsets.only(bottom: VxTokens.spaceSm),
              child: VxTonalCard(
                onTap: () => context.go(VxRoutes.companyDetail(review.companyId)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CompanyAvatar(
                      name: _companyName(app, review.companyId),
                      category: _companyCategory(app, review.companyId),
                    ),
                    const SizedBox(width: VxTokens.spaceMd),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _companyName(app, review.companyId),
                            style: VxType.cardTitle(context),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            review.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: VxType.caption(context),
                          ),
                          const SizedBox(height: VxTokens.spaceXs),
                          Wrap(
                            spacing: VxTokens.spaceSm,
                            runSpacing: VxTokens.spaceXs,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              VxRatingBar(
                                  rating: review.rating.toDouble(), size: 13),
                              VxSentimentPill(
                                label:
                                    SentimentScorer.label(review.sentimentScore),
                                score: review.sentimentScore,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  String _companyName(AppState app, int id) {
    for (final company in app.companies) {
      if (company.id == id) return company.name;
    }
    return 'Unknown company';
  }

  String _companyCategory(AppState app, int id) {
    for (final company in app.companies) {
      if (company.id == id) return company.category;
    }
    return 'SaaS';
  }
}
