import 'package:flutter_test/flutter_test.dart';
import 'package:subscript_ai/screens/dashboard.dart';

void main() {
  test('due days', () {
    final r = DateTime(2027, 1, 31);
    expect(dueDay(r, 'Monthly', DateTime(2027, 2)), 28);
    expect(dueDay(r, 'Yearly', DateTime(2027, 2)), null);
    expect(dueDay(r, 'Yearly', DateTime(2028, 1)), 31);
    expect(dueDay(r, 'Monthly', DateTime(2026, 12)), null);
  });
}
