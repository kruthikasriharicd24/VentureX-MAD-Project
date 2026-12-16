import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:venturex/core/settings_store.dart';
import 'package:venturex/core/typed_routes.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/screens/area_analysis.dart';
import 'package:venturex/ui/screens/creator_dashboard.dart';
import 'package:venturex/ui/screens/discovery.dart';
import 'package:venturex/ui/screens/feedback_analytics.dart';
import 'package:venturex/ui/screens/publish_idea.dart';
import 'package:venturex/ui/screens/reviewer_dashboard.dart';
import 'package:venturex/ui/screens/shell.dart';
import 'package:venturex/ui/screens/startup_detail.dart';
import 'package:venturex/ui/screens/startup_review.dart';

/// Path constants kept for compatibility with existing screens and tests.
/// New code should use the typed route objects in `typed_routes.dart`.
class VxRoutes {
  VxRoutes._();

  static const String splash = VxSplashRoute.routePath;
  static const String onboarding = VxOnboardingRoute.routePath;
  static const String login = VxLoginRoute.routePath;
  static const String register = VxRegisterRoute.routePath;
  static const String resetPassword = VxResetPasswordRoute.routePath;
  static const String home = VxHomeRoute.routePath;
  static const String companies = VxCompaniesRoute.routePath;
  static const String evaluate = VxEvaluateRoute.routePath;
  static const String history = VxHistoryRoute.routePath;
  static const String profile = VxProfileRoute.routePath;
  static const String addCompany = VxAddCompanyRoute.routePath;
  static const String discover = '/discover';
  static const String publish = '/publish';
  static const String feedback = '/feedback';
  static const String creator = '/creator';
  static const String reviewer = '/reviewer';
  static const String areas = '/areas';
  static const String dashboard = VxDashboardRoute.routePath;

  static String startupDetail(String id) => '/ideas/${Uri.encodeComponent(id)}';
  static String startupReview(String id) =>
      '/ideas/${Uri.encodeComponent(id)}/review';

  static String companyDetail(int id) => VxCompanyDetailRoute(id).location;
  static String reviewEditor(int companyId, int reviewId) =>
      VxReviewEditorRoute(companyId, reviewId).location;
  static String ideaResult(int id) => VxResultRoute(id).location;
  static String ideaDetail(int id) => VxIdeaDetailRoute(id).location;
  static String compare(int first, int second) =>
      VxCompareRoute(first, second).location;

  static const List<String> topLevel = [
    home,
    companies,
    evaluate,
    history,
    profile,
  ];
}

GoRouter buildRouter(AppState app, {SettingsStore? settings}) {
  // Onboarding completion lives in SettingsStore, auth lives in AppState.
  // Listening to both avoids a redirect that depends on one explicit `go`.
  final refreshables = <Listenable>[app];
  if (settings != null) refreshables.add(settings.settingsListenable);
  return GoRouter(
    initialLocation: VxRoutes.splash,
    refreshListenable: Listenable.merge(refreshables),
    debugLogDiagnostics: false,
    redirect: (context, state) {
      if (!app.initialized) return VxRoutes.splash;
      final location = state.matchedLocation;
      if (location == VxRoutes.splash) return null;
      final isAuthPage =
          location == VxRoutes.login || location == VxRoutes.register;
      final isOnboarding = location == VxRoutes.onboarding;
      final isReset = location == VxRoutes.resetPassword;
      // A recovery email signs the person in with a short-lived session. Keep
      // them on the reset screen until a new password is saved.
      if (app.passwordRecovery && !isReset) return VxRoutes.resetPassword;
      if (isReset && !app.isSignedIn) return VxRoutes.login;
      if (isOnboarding && settings?.onboardingComplete.value == true) {
        return app.isSignedIn ? VxRoutes.home : VxRoutes.login;
      }
      if (!app.isSignedIn && !isAuthPage && !isOnboarding && !isReset) {
        return VxRoutes.login;
      }
      if (app.isSignedIn && (isAuthPage || isOnboarding) && !isReset) {
        return VxRoutes.home;
      }
      // Role workflows are also guarded at the database layer; redirecting
      // here prevents a reviewer landing on founder-only routes (and vice
      // versa) after a deep link or a role change on another device.
      if (app.isSignedIn && app.cloudProfile != null && !isReset) {
        final founderRoute = location == VxRoutes.publish ||
            location == VxRoutes.creator ||
            location == VxRoutes.evaluate ||
            location == VxRoutes.dashboard ||
            location == VxRoutes.addCompany ||
            location == VxRoutes.feedback;
        final reviewRoute =
            location.startsWith('/ideas/') && location.endsWith('/review');
        if (app.isReviewer && founderRoute) {
          return VxRoutes.home;
        }
        if (app.isReviewer &&
            (location == VxRoutes.history ||
                location.startsWith('/result/') ||
                location.startsWith('/idea/') ||
                location.startsWith('/compare/'))) {
          return VxRoutes.home;
        }
        if (app.isEntrepreneur &&
            (location == VxRoutes.reviewer || reviewRoute)) {
          return VxRoutes.home;
        }
      }
      return null;
    },
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(title: const Text('Page not found')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('No route for ${state.uri}'),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => context.go(VxRoutes.home),
              child: const Text('Back to VentureX'),
            ),
          ],
        ),
      ),
    ),
    routes: [
      GoRoute(
        path: VxSplashRoute.routePath,
        builder: (context, state) => const VxSplashRoute().build(state),
      ),
      GoRoute(
        path: VxOnboardingRoute.routePath,
        builder: (context, state) => const VxOnboardingRoute().build(state),
      ),
      GoRoute(
        path: VxLoginRoute.routePath,
        builder: (context, state) => const VxLoginRoute().build(state),
      ),
      GoRoute(
        path: VxRegisterRoute.routePath,
        builder: (context, state) => const VxRegisterRoute().build(state),
      ),
      GoRoute(
        path: VxResetPasswordRoute.routePath,
        builder: (context, state) => const VxResetPasswordRoute().build(state),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            MainShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(
            path: VxHomeRoute.routePath,
            builder: (context, state) => const DiscoveryScreen(),
          ),
          GoRoute(
            path: VxRoutes.discover,
            builder: (context, state) => const DiscoveryScreen(),
          ),
          GoRoute(
            path: VxRoutes.areas,
            builder: (context, state) => AreaAnalysisScreen(
              evaluationId:
                  int.tryParse(state.uri.queryParameters['evaluationId'] ?? ''),
            ),
          ),
          GoRoute(
            path: VxRoutes.feedback,
            builder: (context, state) => const FeedbackAnalyticsScreen(),
          ),
          GoRoute(
            path: VxRoutes.creator,
            builder: (context, state) => const CreatorDashboardScreen(),
          ),
          GoRoute(
            path: VxRoutes.reviewer,
            builder: (context, state) => const ReviewerDashboardScreen(),
          ),
          GoRoute(
            path: VxRoutes.dashboard,
            builder: (context, state) => const VxDashboardRoute().build(state),
          ),
          GoRoute(
            path: VxCompaniesRoute.routePath,
            builder: (context, state) => const VxCompaniesRoute().build(state),
            routes: [
              GoRoute(
                path: ':companyId',
                builder: (context, state) =>
                    VxCompanyDetailRoute(0).build(state),
                routes: [
                  GoRoute(
                    path: VxReviewEditorRoute.routePath,
                    builder: (context, state) =>
                        const VxReviewEditorRoute(0, 0).build(state),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(
            path: VxEvaluateRoute.routePath,
            builder: (context, state) => const VxEvaluateRoute().build(state),
          ),
          GoRoute(
            path: VxHistoryRoute.routePath,
            builder: (context, state) => const VxHistoryRoute().build(state),
          ),
          GoRoute(
            path: VxProfileRoute.routePath,
            builder: (context, state) => const VxProfileRoute().build(state),
          ),
        ],
      ),
      GoRoute(
        path: VxRoutes.publish,
        builder: (context, state) => const PublishIdeaScreen(),
      ),
      GoRoute(
        path: '/publish/:ideaId',
        builder: (context, state) => PublishIdeaScreen(
          ideaId: state.pathParameters['ideaId'],
        ),
      ),
      GoRoute(
        path: '/ideas/:ideaId/review',
        builder: (context, state) => StartupReviewScreen(
          ideaId: state.pathParameters['ideaId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/ideas/:ideaId',
        builder: (context, state) => StartupDetailScreen(
          ideaId: state.pathParameters['ideaId'] ?? '',
        ),
      ),
      GoRoute(
        path: VxAddCompanyRoute.routePath,
        builder: (context, state) => const VxAddCompanyRoute().build(state),
      ),
      GoRoute(
        path: VxResultRoute.routePath,
        builder: (context, state) => VxResultRoute(0).build(state),
      ),
      GoRoute(
        path: VxIdeaDetailRoute.routePath,
        builder: (context, state) => VxIdeaDetailRoute(0).build(state),
      ),
      GoRoute(
        path: VxCompareRoute.routePath,
        builder: (context, state) => VxCompareRoute(0, 0).build(state),
      ),
    ],
  );
}
