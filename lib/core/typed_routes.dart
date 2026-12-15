import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:venturex/ui/screens/add_company.dart';
import 'package:venturex/ui/screens/auth.dart';
import 'package:venturex/ui/screens/compare.dart';
import 'package:venturex/ui/screens/company_detail.dart';
import 'package:venturex/ui/screens/dashboard.dart';
import 'package:venturex/ui/screens/discovery.dart';
import 'package:venturex/ui/screens/evaluate.dart';
import 'package:venturex/ui/screens/history.dart';
import 'package:venturex/ui/screens/onboarding.dart';
import 'package:venturex/ui/screens/profile.dart';
import 'package:venturex/ui/screens/review_editor.dart';
import 'package:venturex/ui/screens/result.dart';
import 'package:venturex/ui/screens/splash.dart';
import 'package:venturex/ui/screens/companies.dart';

/// Typed route objects — the Flutter counterpart of typed Navigation Compose
/// routes. Screens can navigate with `context.go(const VxCompanyRoute(7).location)`
/// while the router definition and all path parsing stay in one file.
sealed class VxTypedRoute {
  const VxTypedRoute();

  String get path;
  String get location => path;
  Widget build(GoRouterState state);
}

final class VxSplashRoute extends VxTypedRoute {
  const VxSplashRoute();
  static const String routePath = '/splash';
  @override
  String get path => VxSplashRoute.routePath;
  @override
  Widget build(GoRouterState state) => const SplashScreen();
}

/// First-run story, shown once before the login screen.
final class VxOnboardingRoute extends VxTypedRoute {
  const VxOnboardingRoute();
  static const String routePath = '/onboarding';
  @override
  String get path => VxOnboardingRoute.routePath;
  @override
  Widget build(GoRouterState state) => const OnboardingScreen();
}

final class VxLoginRoute extends VxTypedRoute {
  const VxLoginRoute();
  static const String routePath = '/login';
  @override
  String get path => VxLoginRoute.routePath;
  @override
  Widget build(GoRouterState state) => const AuthScreen(isRegister: false);
}

final class VxRegisterRoute extends VxTypedRoute {
  const VxRegisterRoute();
  static const String routePath = '/register';
  @override
  String get path => VxRegisterRoute.routePath;
  @override
  Widget build(GoRouterState state) => const AuthScreen(isRegister: true);
}

/// Recovery screen opened by the Supabase email deep link.
final class VxResetPasswordRoute extends VxTypedRoute {
  const VxResetPasswordRoute();
  static const String routePath = '/reset-password';
  @override
  String get path => VxResetPasswordRoute.routePath;
  @override
  Widget build(GoRouterState state) => const ResetPasswordScreen();
}

final class VxHomeRoute extends VxTypedRoute {
  const VxHomeRoute();
  static const String routePath = '/';
  @override
  String get path => VxHomeRoute.routePath;
  @override
  Widget build(GoRouterState state) => const DiscoveryScreen();
}

/// The preserved local evaluator workspace remains reachable separately so
/// its charts and history do not replace the new discovery home.
final class VxDashboardRoute extends VxTypedRoute {
  const VxDashboardRoute();
  static const String routePath = '/dashboard';
  @override
  String get path => VxDashboardRoute.routePath;
  @override
  Widget build(GoRouterState state) => const DashboardScreen();
}

final class VxCompaniesRoute extends VxTypedRoute {
  const VxCompaniesRoute();
  static const String routePath = '/companies';
  @override
  String get path => VxCompaniesRoute.routePath;
  @override
  Widget build(GoRouterState state) => const CompaniesScreen();
}

final class VxCompanyDetailRoute extends VxTypedRoute {
  const VxCompanyDetailRoute(this.companyId);
  static const String routePath = '/companies/:companyId';
  final int companyId;
  @override
  String get path => VxCompanyDetailRoute.routePath;
  @override
  String get location => '/companies/$companyId';
  @override
  Widget build(GoRouterState state) =>
      CompanyDetailScreen(companyId: VxRouteIds.read(state, 'companyId'));
}

final class VxReviewEditorRoute extends VxTypedRoute {
  const VxReviewEditorRoute(this.companyId, this.reviewId);
  static const String routePath = 'reviews/:reviewId';
  final int companyId;
  final int reviewId;
  @override
  String get path => VxReviewEditorRoute.routePath;
  @override
  String get location => '/companies/$companyId/reviews/$reviewId';
  @override
  Widget build(GoRouterState state) => ReviewEditorScreen(
        companyId: VxRouteIds.read(state, 'companyId'),
        reviewId: VxRouteIds.read(state, 'reviewId'),
      );
}

final class VxAddCompanyRoute extends VxTypedRoute {
  const VxAddCompanyRoute();
  static const String routePath = '/add-company';
  @override
  String get path => VxAddCompanyRoute.routePath;
  @override
  Widget build(GoRouterState state) => const AddCompanyScreen();
}

final class VxEvaluateRoute extends VxTypedRoute {
  const VxEvaluateRoute();
  static const String routePath = '/evaluate';
  @override
  String get path => VxEvaluateRoute.routePath;
  @override
  Widget build(GoRouterState state) => const EvaluateScreen();
}

final class VxResultRoute extends VxTypedRoute {
  const VxResultRoute(this.evaluationId);
  static const String routePath = '/result/:evaluationId';
  final int evaluationId;
  @override
  String get path => VxResultRoute.routePath;
  @override
  String get location => '/result/$evaluationId';
  @override
  Widget build(GoRouterState state) => ResultScreen(
        evaluationId: VxRouteIds.read(state, 'evaluationId'),
      );
}

final class VxIdeaDetailRoute extends VxTypedRoute {
  const VxIdeaDetailRoute(this.evaluationId);
  static const String routePath = '/idea/:evaluationId';
  final int evaluationId;
  @override
  String get path => VxIdeaDetailRoute.routePath;
  @override
  String get location => '/idea/$evaluationId';
  @override
  Widget build(GoRouterState state) => IdeaDetailScreen(
        evaluationId: VxRouteIds.read(state, 'evaluationId'),
      );
}

final class VxHistoryRoute extends VxTypedRoute {
  const VxHistoryRoute();
  static const String routePath = '/history';
  @override
  String get path => VxHistoryRoute.routePath;
  @override
  Widget build(GoRouterState state) => const HistoryScreen();
}

final class VxCompareRoute extends VxTypedRoute {
  const VxCompareRoute(this.firstId, this.secondId);
  static const String routePath = '/compare/:firstId/:secondId';
  final int firstId;
  final int secondId;
  @override
  String get path => VxCompareRoute.routePath;
  @override
  String get location => '/compare/$firstId/$secondId';
  @override
  Widget build(GoRouterState state) => CompareScreen(
        firstId: VxRouteIds.read(state, 'firstId'),
        secondId: VxRouteIds.read(state, 'secondId'),
      );
}

final class VxProfileRoute extends VxTypedRoute {
  const VxProfileRoute();
  static const String routePath = '/profile';
  @override
  String get path => VxProfileRoute.routePath;
  @override
  Widget build(GoRouterState state) => const ProfileScreen();
}

/// Safe parameter parsing: malformed deep links become id `0`, which all
/// screens already handle with their existing empty/error states.
class VxRouteIds {
  VxRouteIds._();

  static int read(GoRouterState state, String key) =>
      int.tryParse(state.pathParameters[key] ?? '') ?? 0;
}

extension VxTypedNavigation on BuildContext {
  void goTyped(VxTypedRoute route) => go(route.location);

  Future<Object?> pushTyped(VxTypedRoute route) => push<Object>(route.location);
}
