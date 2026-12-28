import 'package:flutter_test/flutter_test.dart';
import 'package:subscript_ai/subscription.dart';

void main() {
  test('month end renewal', () {
    expect(nextRenewal(DateTime(2027, 1, 31), 'Monthly', DateTime(2027, 2, 1)),
        DateTime(2027, 2, 28));
  });
  test('cancelled items are not counted', () {
    final s = {'status': 'Active', 'priceMinor': 1000,
      'cycle': 'Monthly', 'currency': 'USD'};
    expect(yearlyTotals([s, {...s, 'status': 'Cancelled'}]), {'USD': 120.0});
  });
}