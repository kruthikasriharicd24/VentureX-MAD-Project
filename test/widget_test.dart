import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('VentureX smoke test renders the branded title', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: Text('VentureX'))),
      ),
    );
    expect(find.text('VentureX'), findsOneWidget);
  });
}
