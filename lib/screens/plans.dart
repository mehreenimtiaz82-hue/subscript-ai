import 'package:flutter/material.dart';
import '../theme.dart';

const _plans = [
  ('Free', 'USD 0', 'Everything the app offers today'),
  ('Pro (proposed)', 'USD 4.99 / month', 'Higher AI limits and data reports'),
  ('Premium (proposed)', 'USD 9.99 / month', 'Family sharing and priority help'),
];

const _notice =
    'Design preview for the business model. Nothing is sold, no card details are asked for and nothing is charged.';

class PlansScreen extends StatelessWidget {
  const PlansScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Plans (preview)')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          const Text(_notice, style: TextStyle(color: grey)),
          for (final (name, price, detail) in _plans)
            Card(
                child: ListTile(
              title: Text('$name: $price'),
              subtitle: Text(detail),
              trailing:
                  name == 'Free' ? const Text('Current') : const Icon(Icons.chevron_right),
              onTap: name == 'Free'
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => CheckoutMockup(name, price))),
            )),
        ]),
      );
}

class CheckoutMockup extends StatefulWidget {
  const CheckoutMockup(this.plan, this.price, {super.key});
  final String plan, price;
  @override
  State<CheckoutMockup> createState() => _CheckoutState();
}

class _CheckoutState extends State<CheckoutMockup> {
  bool? success;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Checkout mockup')),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          const Text(_notice, style: TextStyle(color: grey)),
          const SizedBox(height: 16),
          Card(
              child: ListTile(
                  title: Text(widget.plan), subtitle: Text(widget.price))),
          FilledButton(
              onPressed: () => setState(() => success = true),
              child: const Text('Preview success screen')),
          const SizedBox(height: 12),
          OutlinedButton(
              onPressed: () => setState(() => success = false),
              child: const Text('Preview failure screen')),
          if (success != null)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                Icon(success! ? Icons.check_circle_outline : Icons.error_outline,
                    size: 72, color: red),
                Text(
                    success!
                        ? 'Example: payment successful'
                        : 'Example: payment failed. Your plan is unchanged.',
                    textAlign: TextAlign.center),
              ]),
            ),
        ]),
      );
}
