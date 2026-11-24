import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:venturex/data/database.dart';
import 'package:venturex/data/repository.dart';
import 'package:venturex/data/seed.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/state/review_state.dart';
import 'package:venturex/ui/screens/review_editor.dart';

Finder _field(String label) => find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.labelText == label,
    );

Future<void> _prepare(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(900, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

void main() {
  testWidgets('add-review form reveals validation errors on submit',
      (tester) async {
    await _prepare(tester);
    final repository = AppRepository(AppDatabase.instance)
      ..companies.value = SeedData.previewCompanies();
    final reviewState = ReviewState();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppState(repository)),
          ChangeNotifierProvider(create: (_) => reviewState),
        ],
        child: const MaterialApp(
          home: ReviewEditorScreen(companyId: 1, reviewId: 0),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Write a review'), findsOneWidget);
    await tester.tap(find.text('Publish review'));
    await tester.pump();

    expect(find.text('Title must be at least 3 characters'), findsOneWidget);
    expect(find.text('Write at least 20 characters (0/20)'), findsOneWidget);
    expect(reviewState.isValid, isFalse);
  });

  testWidgets('short review text keeps the inline character-count error',
      (tester) async {
    await _prepare(tester);
    final repository = AppRepository(AppDatabase.instance)
      ..companies.value = SeedData.previewCompanies();

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => AppState(repository)),
          ChangeNotifierProvider(create: (_) => ReviewState()),
        ],
        child: const MaterialApp(
          home: ReviewEditorScreen(companyId: 1, reviewId: 0),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(_field('Review title'), 'Solid app');
    await tester.enterText(_field('Your review'), 'Too short');
    await tester.pump();

    expect(
      find.text('Write at least 20 characters (9/20)'),
      findsOneWidget,
    );
    expect(find.text('Title must be at least 3 characters'), findsNothing);
  });
}
