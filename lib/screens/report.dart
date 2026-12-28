import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../auth_service.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key, this.aiReply});
  final String? aiReply;
  @override
  State<ReportScreen> createState() => _ReportState();
}

class _ReportState extends State<ReportScreen> {
  final input = TextEditingController();
  bool busy = false;

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<void> send() async {
    final text = input.text.trim();
    if (text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Describe the problem first.')));
      return;
    }
    setState(() => busy = true);
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final reply = widget.aiReply;
    final nav = Navigator.of(context);
    final ok = await attempt(
        context,
        () => FirebaseFirestore.instance
            .collection('users/$uid/reports')
            .add({
              'type': reply == null ? 'Problem' : 'AI response',
              'message': text,
              'aiReply': reply == null
                  ? ''
                  : reply.substring(
                      0, reply.length > 2000 ? 2000 : reply.length),
              'createdAt': Timestamp.now(),
            })
            .timeout(const Duration(seconds: 8)),
        success: 'Report submitted.');
    if (!mounted) return;
    ok ? nav.pop() : setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(widget.aiReply == null
                ? 'Report a Problem'
                : 'Report AI Response')),
        body: ListView(padding: const EdgeInsets.all(24), children: [
          if (widget.aiReply != null) ...[
            const Text('This reply will be included:'),
            Text(widget.aiReply!, maxLines: 5, overflow: TextOverflow.ellipsis),
          ],
          TextField(
              controller: input,
              maxLength: 1000,
              maxLines: 5,
              decoration:
                  const InputDecoration(labelText: 'What went wrong?')),
          FilledButton(
              onPressed: busy ? null : send, child: const Text('Submit')),
        ]),
      );
}
