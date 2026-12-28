import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
import '../auth_service.dart';
import '../subscription.dart';
import '../theme.dart';
import 'report.dart';

const aiUrl = 'https://subscript-ai.mehreenimtiaz82.workers.dev/chat';

class AgentScreen extends StatefulWidget {
  const AgentScreen({super.key});
  @override
  State<AgentScreen> createState() => _AgentState();
}

class _AgentState extends State<AgentScreen> {
  final input = TextEditingController();
  final history = <Map<String, String>>[];
  List<dynamic> actions = [];
  bool allowed = false, busy = false;
  String? error;

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final text = input.text.trim();
    if (text.isEmpty || busy) return;
    setState(() {
      busy = true;
      error = null;
      actions = [];
    });
    try {
      final token = await FirebaseAuth.instance.currentUser!.getIdToken();
      final res = await http
          .post(Uri.parse(aiUrl),
              headers: {
                'Authorization': 'Bearer $token',
                'Content-Type': 'application/json',
              },
              body: jsonEncode({
                'message': text,
                'history': history.length > 6
                    ? history.sublist(history.length - 6)
                    : history,
                'tzOffset': DateTime.now().timeZoneOffset.inMinutes,
              }))
          .timeout(const Duration(seconds: 60));
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (!mounted) return;
      if (res.statusCode == 200) {
        history.addAll([
          {'role': 'user', 'text': text},
          {'role': 'model', 'text': body['reply'] as String},
        ]);
        actions = body['actions'] as List<dynamic>;
        input.clear();
      } else {
        error = body['error'] as String? ?? 'Request failed.';
      }
    } catch (_) {
      error = 'No response. Check your connection and try again.';
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> run(Map<String, dynamic> action) async {
    if (action['type'] == 'open') {
      await attempt(context, () async {
        final ok = await launchUrl(Uri.parse(action['url'] as String),
            mode: LaunchMode.externalApplication);
        if (!ok) throw Exception('open failed');
      });
      return;
    }
    final yes = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                content: const Text(
                    'Have you finished cancelling with the provider? This only updates your record.'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('No')),
                  TextButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Yes')),
                ]));
    if (yes != true || !mounted) return;
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final ok = await attempt(
        context,
        () => subsOf(uid)
            .doc(action['id'] as String)
            .update({'status': 'Cancelled', 'cancelledAt': Timestamp.now()})
            .timeout(const Duration(seconds: 8)),
        success: 'Record updated.');
    if (ok && mounted) setState(() => actions.remove(action));
  }

  @override
  Widget build(BuildContext context) {
    if (!allowed) {
      return Center(
          child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text(
                    'To answer, the agent sends your messages and subscription records (names, categories, prices, dates, usage) through Cloudflare to Google Gemini. On the free tier Google may use and review them. Your name and email are not added.'),
                const SizedBox(height: 16),
                FilledButton(
                    onPressed: () => setState(() => allowed = true),
                    child: const Text('Allow and continue')),
              ])));
    }
    return Column(children: [
      Expanded(
        child: ListView(padding: const EdgeInsets.all(12), children: [
          if (history.isEmpty) const Text('Ask: What do I pay each month?'),
          for (final m in history)
            Align(
              alignment: m['role'] == 'user'
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: Card(
                  color: m['role'] == 'user' ? red : null,
                  child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: SelectableText(m['text']!))),
            ),
          for (final a in actions)
            OutlinedButton(
                onPressed: () => run(a as Map<String, dynamic>),
                child: Text(a['label'] as String)),
          if (history.isNotEmpty)
            TextButton(
                onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) =>
                            ReportScreen(aiReply: history.last['text']))),
                child: const Text('Report last AI response')),
        ]),
      ),
      if (busy) const LinearProgressIndicator(),
      if (error != null) Text(error!, style: const TextStyle(color: red)),
      Padding(
        padding: const EdgeInsets.all(12),
        child: TextField(
          controller: input,
          maxLength: 1000,
          onSubmitted: (_) => send(),
          decoration: InputDecoration(
            labelText: 'Ask about your subscriptions',
            suffixIcon: IconButton(
                tooltip: 'Send',
                icon: const Icon(Icons.send),
                onPressed: busy ? null : send),
          ),
        ),
      ),
    ]);
  }
}
