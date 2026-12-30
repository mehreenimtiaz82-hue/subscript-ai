import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../auth_service.dart';
import '../google_auth.dart';
import '../reminders.dart';
import '../theme.dart';
import '../widgets.dart';
import 'legal.dart';
import 'report.dart';

class VerifyScreen extends StatelessWidget {
  const VerifyScreen(this.user, {super.key});
  final User user;

  @override
  Widget build(BuildContext context) => AppPage(children: [
        const Brand(),
        const SizedBox(height: 32),
        Text(
            'Verify ${user.email}. Check your inbox and spam folder. If there is no email, tap Resend.',
            textAlign: TextAlign.center),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: () => attempt(context, () async {
            final messenger = ScaffoldMessenger.of(context);
            await user.reload();
            final current = FirebaseAuth.instance.currentUser!;
            if (current.emailVerified) {
              await current.getIdToken(true);
            } else {
              messenger.showSnackBar(
                  const SnackBar(content: Text('Not verified yet.')));
            }
          }),
          child: const Text("I've verified my email"),
        ),
        TextButton(
            onPressed: () => attempt(context, user.sendEmailVerification,
                success: 'Verification email sent.'),
            child: const Text('Resend email')),
        TextButton(
            onPressed: () => attempt(context, signOut),
            child: const Text('Log out')),
        TextButton(
            onPressed: () => deleteAccount(context),
            child: const Text('Delete account')),
      ]);
}

class AccountScreen extends StatelessWidget {
  const AccountScreen(this.user, {super.key});
  final User user;

  Future<void> editName(BuildContext context) async {
    var name = user.displayName ?? '';
    final save = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
                content: TextFormField(
                    initialValue: name,
                    maxLength: 50,
                    onChanged: (v) => name = v,
                    decoration: const InputDecoration(labelText: 'Full name')),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, false),
                      child: const Text('Cancel')),
                  TextButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: const Text('Save')),
                ]));
    if (save != true || name.trim().isEmpty || !context.mounted) return;
    await attempt(context, () => user.updateDisplayName(name.trim()),
        success: 'Name updated.');
  }

  Widget item(IconData icon, String title, VoidCallback onTap) =>
      Card(
          child: ListTile(
              leading: Icon(icon, color: red),
              title: Text(title),
              trailing: const Icon(Icons.chevron_right),
              onTap: onTap));

  void push(BuildContext context, Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) => AppPage(children: [
        Card(
            child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          leading: CircleAvatar(
              radius: 30,
              backgroundColor: red,
              foregroundColor: white,
              child: Text((user.displayName?.trim().isNotEmpty ?? false)
                  ? user.displayName!.trim().characters.first.toUpperCase()
                  : '?')),
          title: Text(user.displayName ?? '',
              style: const TextStyle(fontSize: 20)),
          subtitle: Text(user.email ?? ''),
        )),
        item(Icons.edit_outlined, 'Edit name', () => editName(context)),
        if (usesPassword(user))
        item(
            Icons.lock_reset,
            'Change password by email',
            () => attempt(
                context,
                () => FirebaseAuth.instance
                    .sendPasswordResetEmail(email: user.email!),
                success: 'Password reset email sent.')),
        item(Icons.notifications_outlined, 'Allow renewal reminders', () {
          final messenger = ScaffoldMessenger.of(context);
          attempt(context, () async {
            final ok = await askPermission();
            messenger.showSnackBar(SnackBar(
                content: Text(ok
                    ? 'Reminders are allowed.'
                    : 'Blocked. Allow notifications in Android settings.')));
          });
        }),
        item(
            Icons.alarm,
            'Test reminder in 1 minute',
            () => attempt(context, testReminder,
                success: 'Test scheduled. It may arrive slightly late.')),
        item(
            Icons.help_outline,
            'Help and Support',
            () => push(
                context,
                Scaffold(
                    appBar: AppBar(title: const Text('Help and Support')),
                    body: ListView(
                        padding: const EdgeInsets.all(24),
                        children: const [
                          Text(
                              'Add a subscription from the Subs tab.\n\n'
                              'The app does not cancel services for you. Use the Cancellation Assistant, then record it.\n\n'
                              'Reminders need notification permission. They are refreshed while the app is open.\n\n'
                              'For anything else, use Report a Problem.'),
                        ])))),
        item(Icons.flag_outlined, 'Report a Problem',
            () => push(context, const ReportScreen())),
        const LegalLinks(),
        FilledButton(
            onPressed: () => attempt(context, signOut),
            child: const Text('Log out')),
        TextButton(
            onPressed: () => deleteAccount(context),
            child: const Text('Delete account')),
      ]);
}
