import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'google_auth.dart';
import 'subscription.dart';

String authMessage(String code) => switch (code) {
      'invalid-credential' || 'wrong-password' || 'user-not-found' =>
        'Email or password is incorrect.',
      'email-already-in-use' => 'This email already has an account.',
      'weak-password' => 'Choose a stronger password.',
      'invalid-email' => 'Enter a valid email.',
      'user-disabled' => 'This account is disabled.',
      'too-many-requests' => 'Too many attempts. Try again later.',
      'network-request-failed' || 'unavailable' =>
        'No connection. Check your internet.',
      'permission-denied' => 'Not allowed. Log in again and retry.',
      _ => 'Request failed ($code).',
    };

Future<bool> attempt(BuildContext context, Future<void> Function() action,
    {String? success}) async {
  final messenger = ScaffoldMessenger.of(context);
  void show(String text) =>
      messenger.showSnackBar(SnackBar(content: Text(text)));
  try {
    await action();
    if (success != null) show(success);
    return true;
  } on TimeoutException {
    show('Saved on this phone. It will sync when you are online.');
    return true;
  } on GoogleSignInException catch (_) {
    show('Google sign-in was cancelled or is not set up for this build.');
  } on FirebaseException catch (e) {
    show(authMessage(e.code));
  } catch (_) {
    show('Something went wrong. Please try again.');
  }
  return false;
}

Future<void> deleteAccount(BuildContext context) async {
  var password = '';
  final needsPassword = usesPassword(FirebaseAuth.instance.currentUser!);
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      title: const Text('Delete account and records?'),
      content: needsPassword
          ? TextField(
              obscureText: true,
              onChanged: (v) => password = v,
              decoration:
                  const InputDecoration(labelText: 'Enter your password'),
            )
          : const Text('Google will ask you to confirm your account.'),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('Cancel')),
        TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('Delete permanently')),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  await attempt(context, () async {
    final user = FirebaseAuth.instance.currentUser!;
    await user.reauthenticateWithCredential(needsPassword
        ? EmailAuthProvider.credential(email: user.email!, password: password)
        : await googleCredential());
    // Records first: after the account is gone, rules block access to them.
    for (final records in [
      subsOf(user.uid),
      FirebaseFirestore.instance.collection('users/${user.uid}/reports'),
    ]) {
      while (true) {
        final page = await records
            .limit(400)
            .get(const GetOptions(source: Source.server));
        if (page.docs.isEmpty) break;
        final batch = FirebaseFirestore.instance.batch();
        for (final doc in page.docs) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
    }
    final paid = await FirebaseFirestore.instance
        .collection('payments')
        .where('uid', isEqualTo: user.uid)
        .get(const GetOptions(source: Source.server));
    for (final doc in paid.docs) {
      await doc.reference.delete();
    }
    await FirebaseFirestore.instance.doc('plans/${user.uid}').delete();
    await user.delete();
  }, success: 'Your account and records were deleted.');
}
