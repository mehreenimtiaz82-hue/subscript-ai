
import 'package:flutter/material.dart';

class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key});

  void open(BuildContext context, String title, String body) =>
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => Scaffold(
                    appBar: AppBar(title: Text(title)),
                    body: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Text(body)),
                  )));

  @override
  Widget build(BuildContext context) =>
      Wrap(alignment: WrapAlignment.center, children: [
        TextButton(
            onPressed: () => open(
                context,
                'Privacy Policy (draft)',
                'Firebase Authentication (Google) processes your name, email and password to run your account. Your subscription records are stored in Cloud Firestore under your account, with a copy cached on this phone. If you allow it, AI Agent messages and your subscription records pass through Cloudflare to Google Gemini, which on the free tier may use and review them. Deleting your account removes your records and sign-in account; Google may keep logs or backups for a limited time.Reports you submit, including any AI reply you report, are stored in Firestore for the project team to review.'),
            child: const Text('Privacy Policy')),
        TextButton(
            onPressed: () => open(
                context,
                'Terms (draft)',
                'Subscript AI is a student project provided without guarantees. Keep your password private. The app does not cancel any subscription by itself. You must be 18 or older to use this app.'),
            child: const Text('Terms')),
      ]);
}
