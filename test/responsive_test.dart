import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:subscript_ai/screens/intro.dart';
import 'package:subscript_ai/screens/plans.dart';
import 'package:subscript_ai/theme.dart';

void main() {
  final screens = <String, Widget>{
    'onboarding': Onboarding(onStart: () {}, onSignIn: () {}),
    'plans': const PlansScreen(),
  };
  for (final size in const [Size(320, 568), Size(412, 915), Size(800, 1280)]) {
    for (final entry in screens.entries) {
      testWidgets('${entry.key} fits $size with large text', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(MaterialApp(
          theme: appTheme,
          builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: const TextScaler.linear(1.5)),
              child: child!),
          home: entry.value,
        ));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  }
}
