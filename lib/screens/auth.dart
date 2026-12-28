import 'subscriptions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../auth_service.dart';
import '../widgets.dart';
import 'account.dart';
import 'intro.dart';
import 'legal.dart';

enum Mode { login, signup, forgot }

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});
  @override
  State<AuthGate> createState() => _GateState();
}

class _GateState extends State<AuthGate> {
  final users = FirebaseAuth.instance.userChanges();
  Mode? mode;
  void set(Mode m) => setState(() => mode = m);

  @override
  Widget build(BuildContext context) => StreamBuilder<User?>(
        stream: users,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Scaffold(
                body: Center(child: CircularProgressIndicator()));
          }
          final user = snap.data;
          if (user != null) {
            mode = Mode.login;
            return user.emailVerified
                ? HomeShell(user)
                : VerifyScreen(user);
          }
          if (mode == null) {
            return Onboarding(
                onStart: () => set(Mode.signup),
                onSignIn: () => set(Mode.login));
          }
          return AuthScreen(mode!, set, key: ValueKey(mode));
        },
      );
}

class AuthScreen extends StatefulWidget {
  const AuthScreen(this.mode, this.change, {super.key});
  final Mode mode;
  final void Function(Mode) change;
  @override
  State<AuthScreen> createState() => _AuthState();
}

class _AuthState extends State<AuthScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  bool busy = false, hidden = true, agreed = false;

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    if (widget.mode == Mode.signup && !agreed) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please accept the Terms and Privacy Policy.')));
      return;
    }
    setState(() => busy = true);
    final auth = FirebaseAuth.instance;
    final address = email.text.trim();
    final secret = password.text;
    final fullName = name.text.trim();
    await attempt(context, () async {
      switch (widget.mode) {
        case Mode.login:
          await auth.signInWithEmailAndPassword(
              email: address, password: secret);
        case Mode.signup:
          final result = await auth.createUserWithEmailAndPassword(
              email: address, password: secret);
          await result.user!.updateDisplayName(fullName);
          await result.user!.sendEmailVerification();
        case Mode.forgot:
          await auth.sendPasswordResetEmail(email: address);
      }
    },
        success: widget.mode == Mode.forgot
            ? 'If an account exists, a reset link has been sent.'
            : null);
    if (mounted) setState(() => busy = false);
  }

  Widget field(String label, String? Function(String) check,
          {TextEditingController? controller, bool secret = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: controller,
          obscureText: secret && hidden,
          validator: (v) => check(v ?? ''),
          decoration: InputDecoration(
            labelText: label,
            border: const OutlineInputBorder(),
            suffixIcon: secret
                ? IconButton(
                    tooltip: 'Show or hide password',
                    icon: Icon(
                        hidden ? Icons.visibility_off : Icons.visibility),
                    onPressed: () => setState(() => hidden = !hidden))
                : null,
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final mode = widget.mode;
    final signup = mode == Mode.signup;
    final title = switch (mode) {
      Mode.login => 'Sign In',
      Mode.signup => 'Sign Up',
      Mode.forgot => 'Send Reset Link',
    };
    return PopScope(
      canPop: mode == Mode.login,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) widget.change(Mode.login);
      },
      child: AppPage(children: [
        const Brand(),
        const SizedBox(height: 28),
        Form(
          key: form,
          child: Column(children: [
            if (signup)
              field('Full name',
                  (v) => v.trim().isEmpty ? 'Enter your name' : null,
                  controller: name),
            field('Email',
                (v) => v.contains('@') ? null : 'Enter a valid email',
                controller: email),
            if (mode != Mode.forgot)
              field(
                  'Password',
                  (v) => v.isEmpty || (signup && v.length < 8)
                      ? (signup
                          ? 'Use at least 8 characters'
                          : 'Enter your password')
                      : null,
                  controller: password,
                  secret: true),
            if (signup)
              field('Confirm password',
                  (v) => v == password.text ? null : 'Passwords do not match',
                  secret: true),
          ]),
        ),
        if (signup) ...[
          CheckboxListTile(
              value: agreed,
              onChanged: (v) => setState(() => agreed = v!),
              title: const Text('I agree to the Terms and Privacy Policy')),
          const LegalLinks(),
        ],
        FilledButton(
          onPressed: busy ? null : submit,
          child: busy ? const CircularProgressIndicator() : Text(title),
        ),
        if (mode == Mode.login) ...[
          TextButton(
              onPressed: busy ? null : () => widget.change(Mode.forgot),
              child: const Text('Forgot Password?')),
          TextButton(
              onPressed: busy ? null : () => widget.change(Mode.signup),
              child: const Text('Create an account')),
        ] else
          TextButton(
              onPressed: busy ? null : () => widget.change(Mode.login),
              child: const Text('Back to Sign In')),
      ]),
    );
  }
}