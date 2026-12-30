import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../analytics.dart';
import '../auth_service.dart';
import '../google_auth.dart';
import '../theme.dart';
import '../widgets.dart';
import 'account.dart';
import 'intro.dart';
import 'legal.dart';
import 'subscriptions.dart';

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
            return user.emailVerified ? HomeShell(user) : VerifyScreen(user);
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
  void initState() {
    super.initState();
    track('auth_screen', {'mode': widget.mode.name});
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() action, {String? success}) async {
    setState(() => busy = true);
    await attempt(context, action, success: success);
    if (mounted) setState(() => busy = false);
  }

  Future<void> google() => run(() async {
        await FirebaseAuth.instance
            .signInWithCredential(await googleCredential());
        track('login', {'method': 'google'});
      });

  Future<void> submit() async {
    if (!form.currentState!.validate()) return;
    if (widget.mode == Mode.signup && !agreed) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Please accept the Terms and Privacy Policy.')));
      return;
    }
    final auth = FirebaseAuth.instance;
    final address = email.text.trim();
    final secret = password.text;
    final fullName = name.text.trim();
    await run(() async {
      switch (widget.mode) {
        case Mode.login:
          await auth.signInWithEmailAndPassword(
              email: address, password: secret);
          track('login', {'method': 'password'});
        case Mode.signup:
          final result = await auth.createUserWithEmailAndPassword(
              email: address, password: secret);
          await result.user!.updateDisplayName(fullName);
          await result.user!.sendEmailVerification();
          track('sign_up', {'method': 'password'});
        case Mode.forgot:
          await auth.sendPasswordResetEmail(email: address);
      }
    },
        success: widget.mode == Mode.forgot
            ? 'If an account exists, a reset link has been sent.'
            : null);
  }

  Widget field(String label, IconData icon, String? Function(String) check,
          {TextEditingController? controller, bool secret = false}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: TextFormField(
          controller: controller,
          obscureText: secret && hidden,
          validator: (v) => check(v ?? ''),
          decoration: InputDecoration(
            labelText: label,
            prefixIcon: Icon(icon),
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
    final (heading, button) = switch (mode) {
      Mode.login => ('Welcome Back!', 'Sign In'),
      Mode.signup => ('Create Account', 'Sign Up'),
      Mode.forgot => ('Forgot Password?', 'Send Reset Link'),
    };
    return PopScope(
      canPop: mode == Mode.login,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) widget.change(Mode.login);
      },
      child: AppPage(children: [
        const Brand(),
        const SizedBox(height: 24),
        Text(heading,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        Form(
          key: form,
          child: Column(children: [
            if (signup)
              field('Full name', Icons.person_outline,
                  (v) => v.trim().isEmpty ? 'Enter your name' : null,
                  controller: name),
            field('Email', Icons.mail_outline,
                (v) => v.contains('@') ? null : 'Enter a valid email',
                controller: email),
            if (mode != Mode.forgot)
              field(
                  'Password',
                  Icons.lock_outline,
                  (v) => v.isEmpty || (signup && v.length < 8)
                      ? (signup
                          ? 'Use at least 8 characters'
                          : 'Enter your password')
                      : null,
                  controller: password,
                  secret: true),
            if (signup)
              field('Confirm password', Icons.lock_outline,
                  (v) => v == password.text ? null : 'Passwords do not match',
                  secret: true),
          ]),
        ),
        if (signup)
          CheckboxListTile(
              value: agreed,
              onChanged: (v) => setState(() => agreed = v!),
              title: const Text('I agree to the Terms and Privacy Policy')),
        FilledButton(
          onPressed: busy ? null : submit,
          child: busy ? const CircularProgressIndicator() : Text(button),
        ),
        if (mode != Mode.forgot) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
              onPressed: busy ? null : google,
              icon: Image.asset('assets/google_g.png',
                  height: 24,
                  errorBuilder: (_, _, _) =>
                      const Icon(Icons.account_circle_outlined)),
              label: const Text('Continue with Google')),
          const Text(
              'Continuing with Google means you are 18 or older and accept the Terms and Privacy Policy.',
              textAlign: TextAlign.center,
              style: TextStyle(color: grey, fontSize: 12)),
          const LegalLinks(),
        ],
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
