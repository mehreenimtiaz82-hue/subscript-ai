import 'package:flutter/material.dart';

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
            onPressed: () => open(context, 'Privacy Policy (draft)',
                'Firebase Authentication (Google) processes your name, email and password. Subscription records and reports, including any AI reply you report, are stored in Cloud Firestore, with a copy cached on this phone. If you allow it, AI messages and your subscription records pass through Cloudflare to Google Gemini, which on the free tier may use and review them. Google Firebase also collects usage events (such as screens opened), crash reports and a notification identifier. If you use Google Sign-In, Google shares your name and email. Deleting your account removes your records, reports and sign-in account; providers may keep logs or backups for a limited time.'),
            child: const Text('Privacy Policy')),
        TextButton(
            onPressed: () => open(context, 'Terms (draft)',
                'Subscript AI is a student project provided without guarantees. You must be 18 or older. The app does not cancel any subscription by itself. Check amounts, dates and AI answers yourself.'),
            child: const Text('Terms')),
      ]);
}
