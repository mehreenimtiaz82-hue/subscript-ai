import 'dart:async';
import 'package:flutter/material.dart';
import '../theme.dart';
import '../widgets.dart';
import 'auth.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashState();
}

class _SplashState extends State<SplashScreen> {
  Timer? timer;

  @override
  void initState() {
    super.initState();
    timer = Timer(const Duration(seconds: 2), () {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const AuthGate()));
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const AppPage(children: [Brand()]);
}

class Onboarding extends StatefulWidget {
  const Onboarding(
      {super.key, required this.onStart, required this.onSignIn});
  final VoidCallback onStart, onSignIn;
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  int page = 0;

  @override
  Widget build(BuildContext context) {
    final first = page == 0;
    return AppPage(children: [
      const Brand(),
      const SizedBox(height: 40),
      Icon(
          first
              ? Icons.subscriptions_outlined
              : Icons.event_available_outlined,
          size: 104,
          color: red),
      const SizedBox(height: 32),
      Text(
          first
              ? "Stop Paying for Subscriptions You Don't Use"
              : 'Your Personal Subscription Manager',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
      const SizedBox(height: 32),
      FilledButton(
        onPressed: first ? () => setState(() => page = 1) : widget.onStart,
        child: Text(first ? 'Next' : 'Get Started'),
      ),
      TextButton(onPressed: widget.onSignIn, child: const Text('Sign In')),
      if (!first)
        TextButton(
            onPressed: () => setState(() => page = 0),
            child: const Text('Back')),
    ]);
  }
}