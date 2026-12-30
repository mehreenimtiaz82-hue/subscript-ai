import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscript_ai/auth_service.dart';
import 'package:subscript_ai/screens/intro.dart';

void main() {
  testWidgets('Get Started works', (tester) async {
    var started = false;
    await tester.pumpWidget(MaterialApp(
        home: Onboarding(onStart: () => started = true, onSignIn: () {})));
    for (final label in ['Next', 'Next', 'Get Started']) {
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text(label));
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }
    expect(started, true);
  });

  test('offline error is clear', () {
    expect(authMessage('network-request-failed'), contains('No connection'));
  });
}
