import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../analytics.dart';
import '../auth_service.dart';
import '../subscription.dart';
import 'assistant.dart';

class SubscriptionForm extends StatefulWidget {
  const SubscriptionForm(this.uid,
      {super.key, this.id, this.data, this.prefillName});
  final String uid;
  final String? id, prefillName;
  final Map<String, dynamic>? data;
  @override
  State<SubscriptionForm> createState() => _FormState();
}

class _FormState extends State<SubscriptionForm> {
  final form = GlobalKey<FormState>();
  late final old = widget.data;
  late final name = TextEditingController(
      text: old?['name'] ?? widget.prefillName);
  late final price = TextEditingController(
      text: old == null ? '' : (old!['priceMinor'] / 100).toStringAsFixed(2));
  late String currency = old?['currency'] ?? 'USD';
  late String cycle = old?['cycle'] ?? 'Monthly';
  late String category = old?['category'] ?? 'Other';
  late String usage = old?['usage'] ?? 'Not sure';
  late DateTime? renewal = old?['renewal']?.toDate();
  late final link = TextEditingController(text: old?['cancelUrl']);
  bool busy = false;

  @override
  void dispose() {
    name.dispose();
    price.dispose();
    link.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() action, String done) async {
    setState(() => busy = true);
    final nav = Navigator.of(context);
    final ok = await attempt(
        context, () => action().timeout(const Duration(seconds: 8)),
        success: done);
    if (!mounted) return;
    ok ? nav.pop() : setState(() => busy = false);
  }

  void save(String status, Timestamp? cancelledAt) {
    if (!form.currentState!.validate()) return;
    if (renewal == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Choose a renewal date.')));
      return;
    }
    final ref = subsOf(widget.uid).doc(widget.id);
    track('subscription_saved');
    run(
        () => ref.set({
              'name': name.text.trim(),
              'priceMinor': (double.parse(price.text) * 100).round(),
              'currency': currency,
              'cycle': cycle,
              'category': category,
              'usage': usage,
              'cancelUrl': link.text.trim(),
              'renewal': Timestamp.fromDate(renewal!),
              'status': status,
              'cancelledAt': cancelledAt,
            }),
        'Saved.');
  }

  Future<bool> confirm(String question) async =>
      await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(content: Text(question), actions: [
                TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('No')),
                TextButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: const Text('Yes')),
              ])) ??
      false;

  Widget choice(String label, String value, List<String> options,
          void Function(String) set) =>
      DropdownButtonFormField<String>(
        initialValue: value,
        decoration: InputDecoration(labelText: label),
        items: [
          for (final o in options) DropdownMenuItem(value: o, child: Text(o))
        ],
        onChanged: (v) => setState(() => set(v!)),
      );

  @override
  Widget build(BuildContext context) {
    final cancelled = old?['status'] == 'Cancelled';
    return Scaffold(
      appBar:
          AppBar(title: Text(old == null ? 'Add Subscription' : 'Details')),
      body: Form(
        key: form,
        child: ListView(padding: const EdgeInsets.all(24), children: [
          TextFormField(
              controller: name,
              maxLength: 60,
              decoration: const InputDecoration(labelText: 'Service name'),
              validator: (v) => v!.trim().isEmpty ? 'Enter a name' : null),
          TextFormField(
              controller: price,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount'),
              validator: (v) {
                final n = double.tryParse(v!);
                return n != null && n >= 0.01 && n <= 1000000
                    ? null
                    : 'Enter 0.01 to 1000000';
              }),
          choice('Currency', currency, ['USD', 'PKR'], (v) => currency = v),
          choice(
              'Billing cycle', cycle, ['Monthly', 'Yearly'], (v) => cycle = v),
          choice('Category', category, categories, (v) => category = v),
          choice('How often do you use it?', usage,
              ['Often', 'Sometimes', 'Rarely', 'Not sure'], (v) => usage = v),
          TextFormField(
              controller: link,
              maxLength: 300,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                  labelText: 'Cancellation page link (optional)'),
              validator: (v) =>
                  v!.trim().isEmpty || v.trim().startsWith('https://')
                      ? null
                      : 'Start the link with https://'),
          ListTile(
            title: Text(renewal == null
                ? 'Choose renewal date'
                : MaterialLocalizations.of(context)
                    .formatMediumDate(renewal!)),
            trailing: const Icon(Icons.calendar_today),
            onTap: () async {
              final picked = await showDatePicker(
                  context: context,
                  initialDate: renewal ?? DateTime.now(),
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100));
              if (picked != null && mounted) {
                setState(() => renewal = picked);
              }
            },
          ),
          FilledButton(
              onPressed: busy
                  ? null
                  : () =>
                      save(old?['status'] ?? 'Active', old?['cancelledAt']),
              child: const Text('Save')),
          if (old != null) ...[
            if (!cancelled)
              OutlinedButton(
                  onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => CancellationAssistant(name.text,
                              savedUrl: link.text.trim()))),
                  child: const Text('Cancellation Assistant')),
            TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        if (await confirm(cancelled
                            ? 'Mark this as active again?'
                            : 'Have you cancelled it with the provider? This only updates your record.')) {
                          save(cancelled ? 'Active' : 'Cancelled',
                              cancelled ? null : Timestamp.now());
                        }
                      },
                child: Text(cancelled ? 'Mark active' : "I've cancelled it")),
            TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        if (await confirm('Delete this record permanently?')) {
                          run(() => subsOf(widget.uid).doc(widget.id).delete(),
                              'Deleted.');
                        }
                      },
                child: const Text('Delete')),
          ],
        ]),
      ),
    );
  }
}
