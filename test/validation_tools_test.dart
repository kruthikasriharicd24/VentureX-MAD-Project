import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:venturex/data/database.dart';
import 'package:venturex/data/models.dart';
import 'package:venturex/data/repository.dart';
import 'package:venturex/logic/report.dart';
import 'package:venturex/logic/validation_tools.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/widgets/validation_tools_card.dart';

EvaluationEntity _report({String validationData = '{}'}) => EvaluationEntity(
      userId: 1,
      ideaName: 'Campus study groups',
      category: 'EdTech',
      problemStatement: 'Students need affordable exam practice.',
      targetAudience: 'College students',
      revenueModel: 'Monthly subscription',
      budget: 50000,
      teamSize: 2,
      marketDemand: 50,
      painPointGap: 50,
      competitionSaturation: 50,
      feasibility: 50,
      viabilityScore: 50,
      verdict: 'Tweak',
      recommendations: '',
      competitors: '',
      painPoints: '',
      createdAt: 1,
      validationData: validationData,
    );

void main() {
  test('TAM, SAM and SOM use the displayed formulas', () {
    const data = ValidationToolsData(
      totalPotentialUsers: 1000,
      annualPricePerUser: 1200,
      serviceableMarketPercent: 50,
      targetAdoptionPercent: 10,
    );

    expect(data.tam, 1200000);
    expect(data.sam, 600000);
    expect(data.som, 60000);
  });

  test('unit economics includes acquisition cost in break-even', () {
    const data = ValidationToolsData(
      monthlyPrice: 100,
      variableCostPerCustomer: 20,
      monthlyFixedCost: 700,
      customerAcquisitionCost: 10,
      newCustomersPerMonth: 5,
    );

    expect(data.monthlyContribution, 70);
    expect(data.customersToBreakEven, 10);
    expect(data.monthlyNetBurn, 350);
  });

  test('break-even is unavailable when contribution is not positive', () {
    const data = ValidationToolsData(
      monthlyPrice: 20,
      variableCostPerCustomer: 15,
      monthlyFixedCost: 500,
      customerAcquisitionCost: 10,
    );

    expect(data.customersToBreakEven, isNull);
  });

  test('validation assumptions round-trip with the evaluation report', () {
    const data = ValidationToolsData(
      totalPotentialUsers: 2000,
      annualPricePerUser: 2400,
      serviceableMarketPercent: 25,
      targetAdoptionPercent: 8,
      customerValidationYesCount: 6,
    );
    final entity = _report(validationData: data.toJson()).copyWith(userId: 4);
    final restored = EvaluationEntity.fromMap(entity.toMap());
    final summary = ReportFormatter.validationSummary(restored).join('\n');

    expect(ReportFormatter.validationData(restored).toMap(), data.toMap());
    expect(summary, contains('TAM:'));
    expect(summary, contains('SAM:'));
    expect(summary, contains('SOM:'));
    expect(summary, contains('6 people reported saying yes'));
    expect(summary, contains('Survey 5:'));
  });

  testWidgets('report assumptions update the visible TAM/SAM/SOM values',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(900, 1600));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(AppRepository(AppDatabase.instance)),
        child: MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [ValidationToolsCard(evaluation: _report())],
            ),
          ),
        ),
      ),
    );

    expect(find.text('TAM / SAM / SOM'), findsOneWidget);
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), '1000');
    await tester.enterText(fields.at(1), '1200');
    await tester.enterText(fields.at(2), '50');
    await tester.enterText(fields.at(3), '10');
    await tester.pumpAndSettle();

    expect(find.text('₹12,00,000'), findsOneWidget);
    expect(find.text('₹6,00,000'), findsOneWidget);
    expect(find.text('₹60,000'), findsOneWidget);
    expect(find.text('Copy survey'), findsOneWidget);
    expect(find.text('Save validation tools'), findsOneWidget);
  });
}
