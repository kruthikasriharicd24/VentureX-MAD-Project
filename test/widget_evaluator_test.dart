import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:venturex/data/database.dart';
import 'package:venturex/data/repository.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/state/evaluation_state.dart';
import 'package:venturex/ui/screens/evaluate.dart';

Widget _wrap() {
  final repository = AppRepository(AppDatabase.instance);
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

  testWidgets('what-if projection appears after complete inputs and updates',
      (tester) async {
    await _prepare(tester);
    await tester.pumpWidget(_wrap());

    expect(find.text('Live what-if lab'), findsNothing);
    await tester.enterText(find.byType(TextField).at(0), 'Local tutor');
    final category = find.byType(DropdownButtonFormField<String>).first;
    await tester.tap(category);
    await tester.pumpAndSettle();
    await tester.tap(find.text('EdTech').last);
    await tester.enterText(
      find.byType(TextField).at(1),
      'Students need affordable help preparing for exams.',
    );
    await tester.enterText(find.byType(TextField).at(2), 'College students');
    await tester.enterText(
        find.byType(TextField).at(3), 'Monthly subscription');
    await tester.enterText(find.byType(TextField).at(4), '100000');
    await tester.enterText(find.byType(TextField).at(5), '3');
    await tester.pumpAndSettle();

    expect(find.text('Live what-if lab'), findsOneWidget);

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
