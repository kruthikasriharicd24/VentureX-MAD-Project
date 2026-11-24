import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/analytics_cache.dart';
import 'package:venturex/core/routes.dart';
import 'package:venturex/core/settings_store.dart';
import 'package:venturex/core/theme.dart';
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

    return RefreshIndicator(
      onRefresh: () async {
        await analytics.refreshNow(app.repository.database);
        await app.repository.refresh();
      },
      child: ListView(
        padding: const EdgeInsets.all(VxSpacing.md),
        children: [
          GradientCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const BrandMark(size: 44),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        borderRadius: BorderRadius.circular(50),
                      ),
                      child: Text(
                        'OFFLINE READY',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: VxSpacing.lg),
                Text('${_greeting()}, $name',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        )),
                const SizedBox(height: VxSpacing.xs),
                Text(
                  'Turn local founder feedback into a clear next decision.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                ),
                if (settings.lastUpdated.value != null)
                  Padding(
                    padding: const EdgeInsets.only(top: VxSpacing.xs),
                    child: Text(
                      'Analytics last updated: ${settings.lastUpdated.value}',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: Colors.white.withValues(alpha: 0.75),
                          ),
                    ),
                  ),
                const SizedBox(height: VxSpacing.lg),
                Row(
                  children: [
                    Expanded(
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
                    const SizedBox(width: VxSpacing.sm),
                    Expanded(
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
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: VxSpacing.md,
            crossAxisSpacing: VxSpacing.md,
            childAspectRatio: 1.45,
            children: [
              StatCard(
                label: 'Companies',
                value: '${data.totalCompanies}',
                icon: Icons.business,
                color: VxColors.primary,
              ),
              StatCard(
                label: 'Reviews',
                value: '${data.totalReviews}',
                icon: Icons.rate_review,
                color: VxColors.tertiary,
              ),
              StatCard(
                label: 'Evaluations',
                value: '${data.evaluationCount}',
                icon: Icons.analytics,
                color: VxColors.secondary,
              ),
              StatCard(
                label: 'Avg. viability',
                value: data.averageViability.toInt().toString(),
                icon: Icons.speed,
                color: VxColors.warning,
              ),
            ],
          ),
          const SizedBox(height: VxSpacing.md),
          SectionCard(
            padding: const EdgeInsets.fromLTRB(
                VxSpacing.md, VxSpacing.md, VxSpacing.md, VxSpacing.sm),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeading(
                  title: 'Sentiment by category',
                  subtitle: topCategory == null
                      ? 'Reviews are scored on-device'
                      : '${topCategory.category} leads at '
                          '${(topCategory.averageSentiment * 100).round()}%',
                ),
                const SizedBox(height: VxSpacing.sm),
                SentimentChart(trends: data.trends),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionHeading(
                  title: 'Sentiment momentum',
                  subtitle:
                      '${MonthlyTrendAnalyzer.describe(data.sentimentMomentum)} · '
                      '${data.sentimentMomentum >= 0 ? '+' : ''}'
                      '${(data.sentimentMomentum * 100).toInt()} points',
                ),
                const SizedBox(height: VxSpacing.sm),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final month in data.monthlySentiment)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Column(
                            children: [
                              Container(
                                height: (56 +
                                        month.averageSentiment.clamp(-1.0, 1.0) *
                                            34)
                                    .toDouble(),
                                decoration: BoxDecoration(
                                  color: month.averageSentiment >= 0
                                      ? VxColors.primary
                                      : VxColors.negativeBright,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(month.shortLabel.split(' ').first,
                                  style: Theme.of(context).textTheme.labelSmall),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: VxSpacing.md),
          SectionHeading(
            title: 'Latest feedback',
            subtitle: 'Most recent reviews in your local database',
            actionLabel: 'See all',
            onAction: () => context.go(VxRoutes.companies),
          ),
          const SizedBox(height: VxSpacing.sm),
          if (data.recentReviews.isEmpty)
            const SectionCard(
                child: Padding(
              padding: EdgeInsets.all(VxSpacing.lg),
              child: Text('No reviews yet.'),
            ))
          else
            ...data.recentReviews.map(
              (review) => Padding(
                padding: const EdgeInsets.only(bottom: VxSpacing.sm),
                child: SectionCard(
                  onTap: () => context.go(VxRoutes.companyDetail(review.companyId)),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CompanyAvatar(
                        name: _companyName(app, review.companyId),
                        category: _companyCategory(app, review.companyId),
                      ),
                      const SizedBox(width: VxSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _companyName(app, review.companyId),
                              style: Theme.of(context).textTheme.titleSmall,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              review.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                RatingBar(rating: review.rating.toDouble(), size: 13),
                                const SizedBox(width: VxSpacing.sm),
                                SentimentBadge(
                                  label: SentimentScorer.label(review.sentimentScore),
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
          const SizedBox(height: VxSpacing.lg),
        ],
      ),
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
