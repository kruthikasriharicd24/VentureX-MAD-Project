import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:venturex/data/database.dart';
import 'package:venturex/data/repository.dart';
import 'package:venturex/state/app_state.dart';
import 'package:venturex/ui/screens/auth.dart';

Widget _wrap(Widget child) => MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => AppState(AppRepository(AppDatabase.instance)),
        ),
      ],
      child: MaterialApp(home: child),
    );

Finder _field(String label) => find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == label,
    );

TextField _controller(WidgetTester tester, String label) =>
    tester.widget<TextField>(_field(label));

Future<void> _prepare(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(900, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

void main() {
  testWidgets('login shows inline errors for invalid credentials offline',
      (tester) async {
    await _prepare(tester);
    await tester.pumpWidget(_wrap(const AuthScreen(isRegister: false)));

    await tester.enterText(_field('Email'), 'not-an-email');
    await tester.tap(find.text('Sign in'));
    await tester.pump();

    expect(find.text('Enter a valid email address'), findsOneWidget);
    expect(find.text('Use at least 8 characters'), findsOneWidget);
    expect(_controller(tester, 'Email').controller!.text, 'not-an-email');
  });

  testWidgets('demo account shortcut fills the offline credentials',
      (tester) async {
    await _prepare(tester);
    await tester.pumpWidget(_wrap(const AuthScreen(isRegister: false)));

    await tester.tap(find.text('Use demo account'));
    await tester.pump();

    expect(_controller(tester, 'Email').controller!.text, 'demo@venturex.app');
    expect(_controller(tester, 'Password').controller!.text, 'Demo1234');
    expect(find.text('Enter a valid email address'), findsNothing);
  });
}
