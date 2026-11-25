import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:venturex/core/routes.dart';
import 'package:venturex/data/database.dart';
import 'package:venturex/data/repository.dart';
import 'package:venturex/state/app_state.dart';

Widget _app(AppState app) => ChangeNotifierProvider<AppState>.value(
      value: app,
      child: MaterialApp.router(routerConfig: buildRouter(app)),
    );

void main() {
  testWidgets('splash holds until asynchronous local initialization finishes',
      (tester) async {
    final app = AppState(AppRepository(AppDatabase.instance));
    await tester.pumpWidget(_app(app));
    await tester.pumpAndSettle();

    expect(find.text('Validate ideas with evidence, not guesses'), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);

    app.initialized = true;
    app.notifyListeners();
    // The finite hold starts when initialization completes, so the test must
    // advance that clock explicitly before settling the routed screen.
    await tester.pump(const Duration(milliseconds: 1200));
    await tester.pumpAndSettle();

    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('splash exposes a retry latch when initialization fails',
      (tester) async {
    final app = AppState(AppRepository(AppDatabase.instance))
      ..initializationError = 'Could not open your local workspace.';
    await tester.pumpWidget(_app(app));
    await tester.pumpAndSettle();

    expect(find.text('Could not open your local workspace.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Welcome back'), findsNothing);
  });
}
