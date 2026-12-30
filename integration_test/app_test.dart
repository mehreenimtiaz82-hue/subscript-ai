import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:subscript_ai/main.dart' as app;

const email = String.fromEnvironment('TEST_EMAIL');
const password = String.fromEnvironment('TEST_PASSWORD');

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('log in, add and delete a subscription', (tester) async {
    expect(email, contains('+test'), reason: 'Pass the test account');
    expect(password, isNotEmpty);

    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      expect(finder, findsWidgets);
    }

    Future<void> tap(Finder finder) async {
      await waitFor(finder);
      await tester.ensureVisible(finder.first);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(finder.first);
      await tester.pump(const Duration(seconds: 1));
    }

    Future<void> closeKeyboard() async {
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump(const Duration(seconds: 1));
    }

    Future<void> scrollTo(Finder finder, [double step = 200]) async {
      await closeKeyboard();
      await tester.scrollUntilVisible(
        finder,
        step,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pump(const Duration(milliseconds: 500));
    }

    Future<void> scrollTap(String label) async {
      await scrollTo(find.text(label));
      await tap(find.text(label));
    }

    Finder field(String label) {
      return find.widgetWithText(TextFormField, label);
    }

    final searchField = field('Search name or category');
    final nameField = field('Service name');
    final record = find.widgetWithText(ListTile, 'Integration Test');

    final handler = FlutterError.onError;
    await app.main();
    FlutterError.onError = handler;
    await FirebaseAuth.instance.signOut();
    await tester.pump(const Duration(seconds: 3));

    await waitFor(find.text('Sign In'));
    if (find.text('Welcome Back!').evaluate().isEmpty) {
      await tap(find.text('Sign In'));
    }
    await waitFor(field('Email'));
    await tester.enterText(field('Email'), email);
    await tester.enterText(field('Password'), password);
    await closeKeyboard();
    await tap(find.text('Sign In'));

    await tap(find.text('Subs'));
    await waitFor(searchField);
    await scrollTap('Add Subscription');
    await waitFor(nameField);
    await tester.enterText(nameField, 'Integration Test');
    await tester.enterText(field('Amount'), '5');
    await scrollTap('Choose renewal date');
    await tap(find.text('OK'));
    await scrollTap('Save');
    await tester.pump(const Duration(seconds: 3));

    await scrollTo(searchField, -200);
    await tester.enterText(searchField, 'Integration');
    await closeKeyboard();
    await tap(record);
    await scrollTap('Delete');
    await tap(find.text('Yes'));
    await tester.pump(const Duration(seconds: 3));
    expect(record, findsNothing);
  });
}