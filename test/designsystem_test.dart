import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:venturex/core/designsystem/components.dart';

Widget _wrap(Widget child) => MaterialApp(
      theme: ThemeData(useMaterial3: true),
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

void main() {
  testWidgets('premium cards, pills and buttons render with accessible labels',
      (tester) async {
    await tester.pumpWidget(_wrap(
      Column(
        children: [
          VxTonalCard(
            child: Column(
              children: [
                const VxSentimentPill(label: 'Positive', score: 0.7),
                VxScoreBar(label: 'Demand', value: 72, color: VxColors.primary),
                VxPrimaryButton(label: 'Continue', onPressed: () {}),
              ],
            ),
          ),
          const VxStepProgress(
            steps: ['Idea', 'Inputs', 'Verdict'],
            current: 1,
          ),
        ],
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Positive'), findsOneWidget);
    expect(find.byType(Semantics), findsWidgets);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Inputs'), findsOneWidget);

    final button = tester.widget<VxPrimaryButton>(
      find.ancestor(
        of: find.text('Continue'),
        matching: find.byType(VxPrimaryButton),
      ),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('offline charts render bounded animations and settle', (tester) async {
    await tester.pumpWidget(_wrap(
      Column(
        children: [
          const VxSparkline(values: [10, 24, 18, 42, 38], height: 64),
          VxRadarChart(
            labels: const ['Demand', 'Gap', 'Risk'],
            series: const [
              [70, 55, 40],
              [60, 80, 30],
            ],
            size: 220,
          ),
        ],
      ),
    ));

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.byType(CustomPaint), findsWidgets);
  });
}
