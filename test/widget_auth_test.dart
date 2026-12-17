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
      (widget) => widget is TextField && widget.decoration?.labelText == label,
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

  testWidgets('login explains that Supabase configuration is required',
      (tester) async {
    await _prepare(tester);
    await tester.pumpWidget(_wrap(const AuthScreen(isRegister: false)));

    expect(find.text('Use demo account'), findsNothing);
    expect(find.textContaining('Supabase is not configured'), findsWidgets);

    await tester.enterText(_field('Email'), 'ava@example.com');
    await tester.enterText(_field('Password'), 'Founder123');
    await tester.tap(find.text('Sign in'));
    await tester.pump();

    expect(find.textContaining('Supabase is not configured'), findsWidgets);
    expect(_controller(tester, 'Email').controller!.text, 'ava@example.com');
  });

  testWidgets('registration asks for confirmation and blocks a mismatch',
      (tester) async {
    await _prepare(tester);
    await tester.pumpWidget(_wrap(const AuthScreen(isRegister: true)));

    await tester.enterText(_field('Full name'), 'Ava Sharma');
    await tester.enterText(_field('Email'), 'ava@example.com');
    await tester.enterText(_field('Password'), 'Founder123');
    await tester.enterText(_field('Confirm password'), 'Founder124');
    await tester.tap(find.text('Create account'));
    await tester.pump();

    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(
        _controller(tester, 'Confirm password').controller!.text, 'Founder124');
  });

  testWidgets('login exposes password recovery', (tester) async {
    await _prepare(tester);
    await tester.pumpWidget(_wrap(const AuthScreen(isRegister: false)));

    expect(find.text('Forgot password?'), findsOneWidget);

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    expect(find.text('Reset your password'), findsOneWidget);
  });
}
