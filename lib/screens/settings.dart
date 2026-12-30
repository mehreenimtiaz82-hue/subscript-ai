import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../auth_service.dart';
import '../reminders.dart';
import '../subscription.dart';
import '../theme.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsState();
}

class _SettingsState extends State<SettingsScreen> {
  bool analytics = true;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => analytics = p.getBool('analytics') ?? true);
    });
  }

  Future<void> setAnalytics(bool on) => attempt(context, () async {
        await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(on);
        await (await SharedPreferences.getInstance()).setBool('analytics', on);
        if (mounted) setState(() => analytics = on);
      });

  Future<void> export() => attempt(context, () async {
        final uid = FirebaseAuth.instance.currentUser!.uid;
        final records = await subsOf(uid).get();
        final data = [
          for (final d in records.docs)
            d.data().map((k, v) => MapEntry(
                k, v is Timestamp ? v.toDate().toIso8601String() : v))
        ];
        await Clipboard.setData(ClipboardData(text: jsonEncode(data)));
      }, success: 'Your subscription data was copied. Paste it into a file.');

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Settings and Permissions')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          SwitchListTile(
              title: const Text('Share usage analytics'),
              subtitle: const Text('Screens and features used'),
              value: analytics,
              onChanged: setAnalytics),
          ListTile(
              leading: const Icon(Icons.notifications_outlined, color: red),
              title: const Text('Notification permission'),
              subtitle: const Text('Needed for renewal reminders'),
              onTap: () {
                final messenger = ScaffoldMessenger.of(context);
                attempt(context, () async {
                  final ok = await askPermission();
                  messenger.showSnackBar(SnackBar(
                      content: Text(ok
                          ? 'Notifications are allowed.'
                          : 'Blocked. Allow them in Android settings.')));
                });
              }),
          ListTile(
              leading: const Icon(Icons.alarm, color: red),
              title: const Text('Test reminder in 1 minute'),
              onTap: () => attempt(context, testReminder,
                  success: 'Test scheduled. It may arrive slightly late.')),
          ListTile(
              leading: const Icon(Icons.copy, color: red),
              title: const Text('Copy my data'),
              subtitle: const Text('Subscription records as JSON'),
              onTap: export),
        ]),
      );
}

class RateScreen extends StatefulWidget {
  const RateScreen({super.key});
  @override
  State<RateScreen> createState() => _RateState();
}

class _RateState extends State<RateScreen> {
  int stars = 0;
  bool busy = false;
  final comment = TextEditingController();

  @override
  void dispose() {
    comment.dispose();
    super.dispose();
  }

  Future<void> send() async {
    setState(() => busy = true);
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final nav = Navigator.of(context);
    final ok = await attempt(
        context,
        () => FirebaseFirestore.instance
            .collection('users/$uid/reports')
            .add({
              'type': 'Rating',
              'message': '$stars/5 ${comment.text.trim()}',
              'aiReply': '',
              'createdAt': Timestamp.now(),
            })
            .timeout(const Duration(seconds: 8)),
        success: 'Thank you for rating.');
    if (!mounted) return;
    ok ? nav.pop() : setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Rate Subscript AI')),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                  tooltip: '$i stars',
                  iconSize: 40,
                  color: red,
                  icon: Icon(i <= stars ? Icons.star : Icons.star_border),
                  onPressed: () => setState(() => stars = i)),
          ]),
          TextField(
              controller: comment,
              maxLength: 500,
              maxLines: 4,
              decoration:
                  const InputDecoration(labelText: 'Comment (optional)')),
          FilledButton(
              onPressed: stars == 0 || busy ? null : send,
              child: const Text('Submit rating')),
        ]),
      );
}

const _faq = [
  ('Does the app cancel subscriptions for me?',
      'No. You cancel with the provider, then record it in the app.'),
  ('Does it find subscriptions automatically?',
      'No. You add them yourself.'),
  ('What does the AI receive?',
      'Your messages and subscription records, only after you allow it.'),
  ('Why is a reminder late or missing?',
      'Allow notifications and open the app now and then so reminders refresh.'),
  ('How do I contact the team?',
      'Use Report a Problem on the Profile screen.'),
];

class FaqScreen extends StatelessWidget {
  const FaqScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('FAQ and Contact')),
        body: ListView(padding: const EdgeInsets.all(16), children: [
          for (final (q, a) in _faq)
            Card(
                child: ExpansionTile(title: Text(q), children: [
              Padding(padding: const EdgeInsets.all(16), child: Text(a))
            ])),
        ]),
      );
}
