import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../auth_service.dart';
import '../payment_config.dart';
import '../theme.dart';

const _plans = [
  ('Free', 0, 'Free forever, 10 AI requests a day'),
  ('Pro Monthly', 299, '50 AI requests a day for 1 month'),
  ('Pro Yearly', 2999, '50 AI requests a day for 1 year'),
];

class PlansScreen extends StatelessWidget {
  const PlansScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Plans')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          for (final (name, price, detail) in _plans)
            Card(
                child: ListTile(
              title: Text('$name: PKR $price'),
              subtitle: Text(detail),
              trailing: price == 0 ? null : const Icon(Icons.chevron_right),
              onTap: price == 0
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => PayScreen(name, price))),
            )),
          const Text(
              'Pay by Raast transfer. Pro starts after the payment is checked by hand. It does not renew automatically.',
              style: TextStyle(color: grey)),
        ]),
      );
}

class PayScreen extends StatefulWidget {
  const PayScreen(this.plan, this.amount, {super.key});
  final String plan;
  final int amount;
  @override
  State<PayScreen> createState() => _PayState();
}

class _PayState extends State<PayScreen> {
  final user = FirebaseAuth.instance.currentUser!;
  final form = GlobalKey<FormState>();
  final txn = TextEditingController();
  bool busy = false;
  late final payments = FirebaseFirestore.instance
      .collection('payments')
      .where('uid', isEqualTo: user.uid)
      .snapshots();
  late final plan =
      FirebaseFirestore.instance.doc('plans/${user.uid}').snapshots();

  @override
  void dispose() {
    txn.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final id = txn.text.trim().toUpperCase();
    await attempt(context, () async {
      try {
        await FirebaseFirestore.instance.doc('payments/$id').set({
          'uid': user.uid,
          'email': user.email,
          'plan': widget.plan,
          'amount': widget.amount,
          'status': 'Pending',
          'createdAt': FieldValue.serverTimestamp(),
        }).timeout(const Duration(seconds: 10));
        txn.clear();
        messenger.showSnackBar(const SnackBar(
            content: Text('Submitted. Waiting for verification.')));
      } on FirebaseException catch (e) {
        if (e.code != 'permission-denied') rethrow;
        messenger.showSnackBar(const SnackBar(
            content: Text(
                'Not accepted. This transaction ID may already be used.')));
      }
    });
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.plan)),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          StreamBuilder(
              stream: plan,
              builder: (context, snap) {
                final until = snap.data?.data()?['until'];
                if (until is! Timestamp ||
                    until.toDate().isBefore(DateTime.now())) {
                  return const SizedBox();
                }
                return Card(
                    child: ListTile(
                        leading: const Icon(Icons.verified, color: red),
                        title: const Text('Pro is active'),
                        subtitle: Text(
                            'Until ${MaterialLocalizations.of(context).formatMediumDate(until.toDate())}')));
              }),
          if (raastId.isEmpty)
            const Text('Payments are not open yet.')
          else ...[
            Text('1. Send exactly PKR ${widget.amount} by Raast to:'),
            Card(
                child: ListTile(
              title: const Text(raastId),
              subtitle: const Text(accountTitle),
              trailing: IconButton(
                  tooltip: 'Copy Raast ID',
                  icon: const Icon(Icons.copy),
                  onPressed: () => attempt(
                      context,
                      () => Clipboard.setData(
                          const ClipboardData(text: raastId)),
                      success: 'Raast ID copied.')),
            )),
            const Text('2. Enter the transaction ID from your receipt:'),
            const SizedBox(height: 12),
            Form(
              key: form,
              child: TextFormField(
                  controller: txn,
                  decoration:
                      const InputDecoration(labelText: 'Transaction ID'),
                  validator: (v) =>
                      RegExp(r'^[A-Za-z0-9-]{6,40}$').hasMatch(v!.trim())
                          ? null
                          : '6 to 40 letters, numbers or hyphens'),
            ),
            const SizedBox(height: 12),
            FilledButton(
                onPressed: busy ? null : submit,
                child: const Text('Submit for verification')),
          ],
          const SizedBox(height: 24),
          StreamBuilder(
              stream: payments,
              builder: (context, snap) => Column(children: [
                    if (snap.hasError)
                      const Text('Could not load your payments.'),
                    for (final d in snap.data?.docs ?? [])
                      ListTile(
                          title: Text(d.id),
                          subtitle: Text(
                              '${d['plan']}, PKR ${d['amount']}: ${d['status']}')),
                  ])),
        ]),
      );
}
