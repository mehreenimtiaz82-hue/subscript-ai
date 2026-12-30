import 'dart:async';
import 'package:flutter/material.dart';
import '../analytics.dart';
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
  Widget build(BuildContext context) =>
      AppPage(children: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 1400),
          curve: Curves.easeOutBack,
          builder: (_, t, child) => Opacity(
              opacity: t.clamp(0, 1),
              child: Transform.scale(scale: 0.6 + 0.4 * t, child: child)),
          child: const Brand(),
        ),
      ]);
}

class Onboarding extends StatefulWidget {
  const Onboarding({super.key, required this.onStart, required this.onSignIn});
  final VoidCallback onStart, onSignIn;
  @override
  State<Onboarding> createState() => _OnboardingState();
}

class _OnboardingState extends State<Onboarding> {
  int page = 0;

  static const slides = [
    (
      Icons.subscriptions_outlined,
      "Stop Paying for Subscriptions You Don't Use",
      'Keep every recurring payment in one list.'
    ),
    (
      Icons.event_available_outlined,
      'Never Miss a Renewal',
      'See upcoming payments and get reminders.'
    ),
    (
      Icons.insights_outlined,
      'Your Personal Subscription Manager',
      'Ask the AI agent about your spending and review unused services.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final (icon, title, body) = slides[page];
    final last = page == slides.length - 1;
    return AppPage(children: [
      const Brand(),
      const SizedBox(height: 24),
      Reveal(
        key: ValueKey(page),
        child: Column(children: [
          Card(
              child: Padding(
                  padding: const EdgeInsets.all(40),
                  child: Icon(icon, size: 88, color: red))),
          const SizedBox(height: 24),
          Text(title,
              textAlign: TextAlign.center,
              style:
                  const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(body,
              textAlign: TextAlign.center,
              style: const TextStyle(color: grey)),
        ]),
      ),
      const SizedBox(height: 16),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < slides.length; i++)
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: i == page ? 24 : 8,
            height: 8,
            margin: const EdgeInsets.all(4),
            decoration: BoxDecoration(
                color: i == page ? red : grey,
                borderRadius: BorderRadius.circular(4)),
          ),
      ]),
      const SizedBox(height: 16),
      FilledButton(
        onPressed: () {
          track('onboarding_next', {'step': page + 1});
          last ? widget.onStart() : setState(() => page++);
        },
        child: Text(last ? 'Get Started' : 'Next'),
      ),
      TextButton(onPressed: widget.onSignIn, child: const Text('Sign In')),
    ]);
  }
}
