import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:workmanager/workmanager.dart';

import 'package:venturex/core/settings_store.dart';
import 'package:venturex/data/database.dart';
import 'package:venturex/data/seed.dart';
import 'package:venturex/logic/trends.dart';

/// Offline analytics cache warmed by WorkManager.
///
/// The task never uses the network: it re-aggregates the local SQLite tables,
/// writes a JSON snapshot and records a human-readable "last updated" time.
class AnalyticsCoordinator {
  AnalyticsCoordinator(this._settings);

  final SettingsStore _settings;

  static const taskName = 'refreshVentureXAnalyticsCache';
  static const cacheKey = 'dashboard_snapshot_v2';
  static const workspaceReadyKey = 'venturex.workspace_ready';

  /// Called only after the main isolate has finished seeding and reading the
  /// local database, so a queued task can never contend with first startup.
  Future<void> initialize() async {
    await Workmanager().initialize(
      analyticsCallbackDispatcher,
      isInDebugMode: kDebugMode,
    );
    await Workmanager().registerPeriodicTask(
      'venturex-analytics-cache',
      taskName,
      frequency: const Duration(hours: 6),
      initialDelay: const Duration(minutes: 15),
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(workspaceReadyKey, true);
  }

  /// Foreground refresh used by pull-to-refresh and the dashboard header.
  Future<void> refreshNow(AppDatabase database) async {
    final snapshot = await buildSnapshot(database);
    await database.writeCache(cacheKey, snapshot);
    await _settings.markAnalyticsUpdated(DateTime.now());
  }

  static Future<Map<String, Object?>> buildSnapshot(
      AppDatabase database) async {
    final companies = await database.allCompanies();
    final reviews = await database.allReviews();
    final trends = <String, double>{};
    for (final category in SeedData.categories) {
      final ids = companies
          .where((c) => c.category.toLowerCase() == category.toLowerCase())
          .map((c) => c.id)
          .toSet();
      final categoryReviews =
          reviews.where((r) => ids.contains(r.companyId)).toList();
      if (categoryReviews.isEmpty) continue;
      trends[category] = categoryReviews.fold<double>(
              0, (sum, review) => sum + review.sentimentScore) /
          categoryReviews.length;
    }
    final monthly = MonthlyTrendAnalyzer.analyze(reviews);
    return {
      'companies': companies.length,
      'reviews': reviews.length,
      'trends': trends,
      'monthly_sentiment': [
        for (final month in monthly)
          {
            'label': month.shortLabel,
            'score': month.averageSentiment,
            'count': month.reviewCount,
          },
      ],
      'momentum': MonthlyTrendAnalyzer.momentum(monthly),
      'generated_at': DateTime.now().millisecondsSinceEpoch,
    };
  }
}

@pragma('vm:entry-point')
void analyticsCallbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    if (task != AnalyticsCoordinator.taskName) return true;
    try {
      // A task queued by an older install can still run on boot. Wait until
      // this install has finished its first local workspace initialization.
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(AnalyticsCoordinator.workspaceReadyKey) != true) {
        return true;
      }
      final db = AppDatabase.instance;
      await db.open();
      final snapshot = await AnalyticsCoordinator.buildSnapshot(db);
      await db.writeCache(AnalyticsCoordinator.cacheKey, snapshot);
      await db.close();
      await prefs.setInt(
        SettingsStore.lastUpdatedKey,
        DateTime.now().millisecondsSinceEpoch,
      );
      return true;
    } catch (error) {
      // Returning `false` asks WorkManager to retry immediately, which used to
      // hammer SQLite with a concurrent `open()` while the UI isolate was still
      // creating the schema. The cache is optional: skip this run and let the
      // next scheduled one (or a foreground refresh) do the work.
      debugPrint('Analytics cache skipped: $error');
      return true;
    }
  });
}
