import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:venturex/data/database.dart';
import 'package:venturex/data/repository.dart';
import 'package:venturex/data/seed.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/state/evaluation_state.dart';
import 'package:venturex/ui/screens/evaluate.dart';

Widget _wrap() {
  final repository = AppRepository(AppDatabase.instance)
    ..companies.value = SeedData.previewCompanies()
    ..reviews.value = SeedData.previewReviews();
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(create: (_) => AppState(repository)),
      ChangeNotifierProvider(create: (_) => EvaluationState()),
    ],
    child: const MaterialApp(
      home: Scaffold(body: EvaluateScreen()),
    ),
  );
}

String _projectedScore(WidgetTester tester) => tester
    .widgetList<Text>(find.byType(Text))
    .map((text) => text.data ?? '')
    .firstWhere((value) => RegExp(r'^\d+ / 100$').hasMatch(value));

Future<void> _prepare(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(900, 1800));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

void main() {
  testWidgets('evaluator wizard reveals every required field error',
      (tester) async {
    await _prepare(tester);
    await tester.pumpWidget(_wrap());

    await tester.tap(find.text('Evaluate idea'));
    await tester.pump();

    expect(find.text('Company name must be 2-60 characters'), findsOneWidget);
    expect(find.text('Budget is required'), findsOneWidget);
    expect(find.text('Team size is required'), findsOneWidget);
  });

  testWidgets('sample idea and price slider recompute the projection offline',
      (tester) async {
    await _prepare(tester);
    await tester.pumpWidget(_wrap());

    await tester.tap(find.text('Load sample idea'));
    await tester.pumpAndSettle();

    expect(
        find.text('Sample benchmark loaded — the bundled idea is prefilled.'),
        findsOneWidget);
    expect(find.text('Live what-if lab'), findsOneWidget);
    expect(find.textContaining('Saved baseline: 63 / 100 (Tweak)'),
        findsOneWidget);

    final priceSlider = find.byType(Slider).last;
    await tester.ensureVisible(priceSlider);
    final before = _projectedScore(tester);
    final rect = tester.getRect(priceSlider);
    await tester.tapAt(Offset(rect.right - 8, rect.center.dy));
    await tester.pumpAndSettle();

    expect(find.text('₹1000'), findsOneWidget);
    expect(_projectedScore(tester), isNot(before));
  });
}
