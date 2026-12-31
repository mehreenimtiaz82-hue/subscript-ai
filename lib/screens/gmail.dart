import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../analytics.dart';
import '../gmail_scan.dart';
import '../google_auth.dart';
import '../theme.dart';
import 'subscription_form.dart';

class GmailScreen extends StatefulWidget {
  const GmailScreen(this.uid, this.saved, {super.key});
  final String uid;
  final Set<String> saved;
  @override
  State<GmailScreen> createState() => _GmailState();
}

class _GmailState extends State<GmailScreen> {
  bool busy = false;
  String? error;
  Map<String, String>? found;
  bool auto = false;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) {
        setState(() => auto = p.getBool(autoKey(widget.uid)) ?? false);
      }
    });
  }

  Future<void> scan() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await initGoogle();
      final access = await GoogleSignIn.instance.authorizationClient
          .authorizeScopes([gmailScope]);
      final token = access.accessToken;
      final results = await scanGmail(token);
      track('gmail_scan');
      found = results;
    } catch (_) {
      error =
          'Could not scan. Check your connection and that this Google account is a registered test user.';
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Find in Gmail')),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          const Text(
              'Looks at senders, subjects and previews of billing emails from the last year (up to 100). This happens on your phone; nothing from Gmail is sent to our servers or the AI. Only listed test accounts can use it.',
              style: TextStyle(color: grey)),
          const SizedBox(height: 16),
          FilledButton(
              onPressed: busy ? null : scan,
              child: const Text('Allow access and scan')),
          SwitchListTile(
              title: const Text('Check automatically'),
              subtitle: const Text('Each time you open the app'),
              value: auto,
              // Needs one successful scan first, which grants access.
              onChanged: found == null && !auto
                  ? null
                  : (v) async {
                      final p = await SharedPreferences.getInstance();
                      await p.setBool(autoKey(widget.uid), v);
                      if (mounted) setState(() => auto = v);
                    }),
          if (busy) const LinearProgressIndicator(),
          if (error != null) Text(error!, style: const TextStyle(color: red)),
          if (found != null && found!.isEmpty)
            const Text(
                'No known services found. You can still add them manually.'),
          for (final e in (found ?? <String, String>{}).entries)
            Card(
                child: ListTile(
              title: Text(e.key),
              subtitle: Text(e.value, maxLines: 2),
              trailing: widget.saved.contains(e.key.toLowerCase())
                  ? const Text('Already saved')
                  : TextButton(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => SubscriptionForm(widget.uid,
                                  prefillName: e.key))),
                      child: const Text('Review')),
            )),
          if (found != null)
            const Text(
                'An email does not prove a subscription is still active. Check before saving.',
                style: TextStyle(color: grey)),
        ]),
      );
}
