import 'package:flutter/material.dart';

const _privacy = '''
Effective 30 December 2026. Subscript AI is a university student project.

What we store: your name and email (Firebase Authentication, or Google if you use Google Sign-In); the subscriptions, cancellation links, reports and ratings you enter (Cloud Firestore, with a copy cached on your phone).

AI agent: only if you allow it, your messages and subscription records pass through Cloudflare to Google Gemini. On the free tier Google may use and review them. Do not enter sensitive information.

Gmail (optional): if you allow it, the app reads senders and subjects of billing emails on your phone to suggest subscriptions. It does not store them or send them to our servers or the AI. You can remove access in your Google Account.

Payments: if you pay for Pro, we store your email, plan, amount, transaction ID and status. You pay through your own bank or wallet; the app never asks for card or account details.

Usage and errors: Firebase collects usage events, crash reports and a notification identifier. You can turn usage analytics off in Settings.

Your choices: copy your data or delete your account in the app. Deletion removes your records, reports and sign-in account. Providers may keep logs or backups for a limited time.

Contact: use Report a Problem in the app.''';

const _terms = '''
Effective 30 December 2026.

You must be 18 or older. Keep your account secure.

Pro costs PKR 299 a month or PKR 2,999 a year, paid by Raast and activated after manual checking. It does not renew automatically. For a refund or problem use Report a Problem.

The app helps you track subscriptions. It does not pay your providers and does not cancel subscriptions. Cancel with the provider and check their confirmation.

Totals, reminders and AI answers can be wrong or delayed. Check important dates and amounts yourself.

The app is provided free, without guarantees, and may change or stop. Do not misuse it or try to access other people's data.

Contact: use Report a Problem in the app.''';

class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key});

  void open(BuildContext context, String title, String body) => Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => Scaffold(
                appBar: AppBar(title: Text(title)),
                body: SingleChildScrollView(
                    padding: const EdgeInsets.all(24), child: Text(body)),
              )));

  @override
  Widget build(BuildContext context) =>
      Wrap(alignment: WrapAlignment.center, children: [
        TextButton(
            onPressed: () => open(context, 'Privacy Policy', _privacy),
            child: const Text('Privacy Policy')),
        TextButton(
            onPressed: () => open(context, 'Terms', _terms),
            child: const Text('Terms')),
      ]);
}
