import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:venturex/data/database.dart';
import 'package:venturex/data/repository.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/state/evaluation_state.dart';
import 'package:venturex/ui/screens/auth.dart';
import 'package:venturex/ui/screens/evaluate.dart';
import 'package:venturex/ui/screens/shell.dart';

Finder _field(String label) => find.byWidgetPredicate(
      (widget) => widget is TextField && widget.decoration?.labelText == label,
    );

Widget _withApp(AppState app, Widget child) =>
    ChangeNotifierProvider<AppState>.value(
      value: app,
      child: MaterialApp(home: child),
    );

Future<void> _phone(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(420, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

void main() {
  testWidgets('auth fields accept typing and keep the submit action live',
      (tester) async {
    await _phone(tester);
    final app = AppState(AppRepository(AppDatabase.instance));
    await tester.pumpWidget(_withApp(app, const AuthScreen(isRegister: false)));

    await tester.enterText(_field('Email'), 'founder@example.com');
    await tester.enterText(_field('Password'), 'SuperSecret1');
    await tester.pump();

    expect(
      tester.widget<TextField>(_field('Email')).controller!.text,
      'founder@example.com',
    );
    expect(
      tester.widget<TextField>(_field('Password')).controller!.text,
      'SuperSecret1',
    );
    final signIn = tester.widget<InkWell>(
      find.ancestor(
        of: find.text('Sign in'),
        matching: find.byType(InkWell),
      ),
    );
    expect(signIn.onTap, isNotNull);
  });

  testWidgets('evaluator opens with blank fields and no sample idea',
      (tester) async {
    await _phone(tester);
    final app = AppState(AppRepository(AppDatabase.instance));
    await tester.pumpWidget(MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: app),
        ChangeNotifierProvider(create: (_) => EvaluationState()),
      ],
      child: const MaterialApp(home: Scaffold(body: EvaluateScreen())),
    ));
    await tester.pumpAndSettle();

    expect(
      tester.widget<TextField>(_field('Idea name')).controller!.text,
      '',
    );
    expect(
      tester.widget<TextField>(_field('Target audience')).controller!.text,
      '',
    );
    expect(tester.widget<TextField>(_field('Budget (₹)')).controller!.text, '');
    expect(tester.widget<TextField>(_field('Team size')).controller!.text, '');
    expect(find.text('Load sample idea'), findsNothing);
    expect(find.text('Choose a category'), findsOneWidget);
  });

  testWidgets('shell leaves system back to the router and exposes every tab',
      (tester) async {
    await _phone(tester);
    final app = AppState(AppRepository(AppDatabase.instance));
    await tester.pumpWidget(_withApp(
      app,
      const MainShell(location: '/', child: SizedBox.expand()),
    ));

    final scope = tester.widget(find.byType(PopScope)) as PopScope;
    expect(scope.canPop, isTrue);
    expect(scope.onPopInvokedWithResult, isNull);

    for (final label in [
      'Home',
      'Companies',
      'Evaluate',
      'History',
      'Profile'
    ]) {
      expect(find.text(label), findsOneWidget);
    }
  });
}
