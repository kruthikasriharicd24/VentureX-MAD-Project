import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/routes.dart';
import 'package:venturex/data/database.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/data/repository.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/screens/result.dart';

void main() {
  testWidgets('returning from report details does not stack a duplicate result',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(600, 1400));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = AppRepository(AppDatabase.instance);
    (repository.evaluationsListenable as ValueNotifier<List<EvaluationEntity>>)
        .value = [
      const EvaluationEntity(
        id: 1,
        userId: 1,
        ideaName: 'Learning helper',
        category: 'EdTech',
        problemStatement: 'Help students prepare for exams',
        targetAudience: 'College students',
        revenueModel: 'Subscription',
        budget: 100000,
        teamSize: 3,
        marketDemand: 62,
        painPointGap: 70,
        competitionSaturation: 35,
        feasibility: 65,
        areaFit: 72,
        founderReadiness: 68,
        viabilityScore: 66.4,
        verdict: 'Tweak',
        recommendations: 'Validate with users',
        competitors: '',
        painPoints: '',
        createdAt: 1760000000000,
      ),
    ];
    final app = AppState(repository)
      ..initialized = true
      ..user = UserEntity(
        id: 1,
        email: 'founder@example.com',
        passwordHash: '',
        salt: '',
        displayName: 'Founder',
        createdAt: 1,
      );
    expect(app.evaluation(1), isNotNull);
    final router = buildRouter(app);
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: app,
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    router.go(VxRoutes.ideaResult(1));
    await tester.pumpAndSettle();

    expect(
        router.routeInformationProvider.value.uri.path, VxRoutes.ideaResult(1));
    expect(find.byType(ResultScreen), findsOneWidget);
    expect(find.text('This evaluation is no longer available.'), findsNothing);
    expect(app.evaluation(1), isNotNull);
    await tester.drag(
      find.byType(Scrollable).first,
      const Offset(0, -5000),
    );
    await tester.pumpAndSettle();
    expect(find.text('View city recommendations'), findsNothing);
    await tester.drag(
      find.byType(Scrollable).first,
      const Offset(0, 5000),
    );
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Full details'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Full details'));
    expect(find.text('Full details'), findsOneWidget);

    await tester.tap(find.text('Full details'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('View result card'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('View result card'));
    expect(find.text('View result card'), findsOneWidget);

    await tester.tap(find.text('View result card'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
        router.routeInformationProvider.value.uri.path, VxRoutes.ideaResult(1));
    expect(find.text('Full details'), findsOneWidget);
    expect(find.text('View result card'), findsNothing);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, VxRoutes.history);
  });
}
