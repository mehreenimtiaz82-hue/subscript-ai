import 'package:flutter_test/flutter_test.dart';
import 'package:subscript_ai/gmail_parser.dart';

void main() {
  test('detects only billing mail from the real domain', () {
    expect(detectService('Netflix <info@account.netflix.com>', 'Your receipt'),
        'Netflix');
    expect(detectService('x@netflix.com.evil.com', 'Your receipt'), null);
    expect(detectService('a@fakenetflix.com', 'Payment due'), null);
    expect(detectService('info@netflix.com', 'New shows this week'), null);
  });
}
