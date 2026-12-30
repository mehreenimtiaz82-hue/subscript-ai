import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import '../analytics.dart';
import '../gmail_parser.dart';
import '../theme.dart';
import 'subscription_form.dart';

const _scope = 'https://www.googleapis.com/auth/gmail.readonly';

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

  Future<Map<String, dynamic>> get(Uri url, String token) async {
    final res = await http.get(url, headers: {
      'Authorization': 'Bearer $token'
    }).timeout(const Duration(seconds: 20));
    if (res.statusCode != 200) throw Exception('Gmail ${res.statusCode}');
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<void> scan() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await GoogleSignIn.instance.initialize();
      final access = await GoogleSignIn.instance.authorizationClient
          .authorizeScopes([_scope]);
      final token = access.accessToken;
      const base = '/gmail/v1/users/me/messages';
      final list = await get(
          Uri.https('gmail.googleapis.com', base, {
            'q':
                'newer_than:1y subject:(receipt OR invoice OR subscription OR renewal OR membership OR payment)',
            'maxResults': '100',
          }),
          token);
      final ids = [
        for (final m in (list['messages'] as List? ?? [])) m['id'] as String
      ];
      final results = <String, String>{};
      for (var i = 0; i < ids.length; i += 10) {
        final batch = await Future.wait(ids.skip(i).take(10).map((id) => get(
            Uri.https('gmail.googleapis.com', '$base/$id', {
              'format': 'metadata',
              'metadataHeaders': ['From', 'Subject'],
            }),
            token)));
        for (final mail in batch) {
          final headers = {
            for (final h in mail['payload']['headers'] as List)
              (h['name'] as String).toLowerCase(): h['value'] as String
          };
          final subject = headers['subject'] ?? '';
          final service = detectService(headers['from'] ?? '', subject);
          if (service != null) results.putIfAbsent(service, () => subject);
        }
      }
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
              'Looks at senders and subjects of billing emails from the last year (up to 100). This happens on your phone; nothing from Gmail is sent to our servers or the AI. Only listed test accounts can use it.',
              style: TextStyle(color: grey)),
          const SizedBox(height: 16),
          FilledButton(
              onPressed: busy ? null : scan,
              child: const Text('Allow access and scan')),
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
