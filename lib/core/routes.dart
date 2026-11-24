import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/screens/add_company.dart';
import 'package:venturex/ui/screens/auth.dart';
import 'package:venturex/ui/screens/compare.dart';
import 'package:venturex/ui/screens/company_detail.dart';
import 'package:venturex/ui/screens/dashboard.dart';
import 'package:venturex/ui/screens/evaluate.dart';
import 'package:venturex/ui/screens/history.dart';
import 'package:venturex/ui/screens/profile.dart';
import 'package:venturex/ui/screens/review_editor.dart';
import 'package:venturex/ui/screens/result.dart';
import 'package:venturex/ui/screens/shell.dart';
import 'package:venturex/ui/screens/splash.dart';
import 'package:venturex/ui/screens/companies.dart';

/// Every route in the app, matching the Compose navigation graph.
class VxRoutes {
  VxRoutes._();

  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/';
  static const String companies = '/companies';
  static const String evaluate = '/evaluate';
  static const String history = '/history';
  static const String profile = '/profile';
  static const String addCompany = '/add-company';

  static String companyDetail(int id) => '/companies/$id';
  static String reviewEditor(int companyId, int reviewId) =>
      '/companies/$companyId/reviews/$reviewId';
  static String ideaResult(int id) => '/result/$id';
  static String ideaDetail(int id) => '/idea/$id';
  static String compare(int first, int second) => '/compare/$first/$second';

  static const List<String> topLevel = [
    home,
    companies,
    evaluate,
    history,
    profile,
  ];
}

GoRouter buildRouter(AppState app) {
  return GoRouter(
    initialLocation: VxRoutes.splash,
    refreshListenable: app,
    debugLogDiagnostics: false,
    redirect: (context, state) {
      if (!app.initialized) return VxRoutes.splash;
      final location = state.matchedLocation;
      if (location == VxRoutes.splash) return null;
      final isAuthPage =
          location == VxRoutes.login || location == VxRoutes.register;
      if (!app.isSignedIn && !isAuthPage) return VxRoutes.login;
      if (app.isSignedIn && isAuthPage) return VxRoutes.home;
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
      GoRoute(path: VxRoutes.splash, builder: (context, state) => const SplashScreen()),
      GoRoute(
        path: VxRoutes.login,
        builder: (context, state) => const AuthScreen(isRegister: false),
      ),
      GoRoute(
        path: VxRoutes.register,
        builder: (context, state) => const AuthScreen(isRegister: true),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            MainShell(location: state.matchedLocation, child: child),
        routes: [
          GoRoute(path: VxRoutes.home, builder: (context, state) => const DashboardScreen()),
          GoRoute(
            path: VxRoutes.companies,
            builder: (context, state) => const CompaniesScreen(),
            routes: [
              GoRoute(
                path: ':companyId',
                builder: (context, state) => CompanyDetailScreen(
                  companyId: int.tryParse(state.pathParameters['companyId'] ?? '') ?? 0,
                ),
                routes: [
                  GoRoute(
                    path: 'reviews/:reviewId',
                    builder: (context, state) => ReviewEditorScreen(
                      companyId:
                          int.tryParse(state.pathParameters['companyId'] ?? '') ?? 0,
                      reviewId:
                          int.tryParse(state.pathParameters['reviewId'] ?? '') ?? 0,
                    ),
                  ),
                ],
              ),
            ],
          ),
          GoRoute(path: VxRoutes.evaluate, builder: (context, state) => const EvaluateScreen()),
          GoRoute(path: VxRoutes.history, builder: (context, state) => const HistoryScreen()),
          GoRoute(path: VxRoutes.profile, builder: (context, state) => const ProfileScreen()),
        ],
      ),
      GoRoute(
        path: VxRoutes.addCompany,
        builder: (context, state) => const AddCompanyScreen(),
      ),
      GoRoute(
        path: '/result/:evaluationId',
        builder: (context, state) => ResultScreen(
          evaluationId:
              int.tryParse(state.pathParameters['evaluationId'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/idea/:evaluationId',
        builder: (context, state) => IdeaDetailScreen(
          evaluationId:
              int.tryParse(state.pathParameters['evaluationId'] ?? '') ?? 0,
        ),
      ),
      GoRoute(
        path: '/compare/:firstId/:secondId',
        builder: (context, state) => CompareScreen(
          firstId: int.tryParse(state.pathParameters['firstId'] ?? '') ?? 0,
          secondId: int.tryParse(state.pathParameters['secondId'] ?? '') ?? 0,
        ),
      ),
    ],
  );
}
