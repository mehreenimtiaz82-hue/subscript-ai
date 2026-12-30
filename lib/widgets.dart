import 'package:flutter/material.dart';
import 'theme.dart';

class AppPage extends StatelessWidget {
  const AppPage({super.key, required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(children: children),
            ),
          ),
        ),
      );
}

class Brand extends StatelessWidget {
  const Brand({super.key});

  @override
  Widget build(BuildContext context) => Column(children: [
        Image.asset('assets/logo.png', height: 88, semanticLabel: 'Logo'),
        const SizedBox(height: 12),
        const Text.rich(TextSpan(
          text: 'Subscript ',
          style: TextStyle(fontSize: 34, fontWeight: FontWeight.bold),
          children: [TextSpan(text: 'AI', style: TextStyle(color: red))],
        )),
        const Text('Track. Manage. Save.', style: TextStyle(color: grey)),
      ]);
}

/// Small logo and name for the top bar.
class BrandBar extends StatelessWidget {
  const BrandBar({super.key});

  @override
  Widget build(BuildContext context) =>
      Row(mainAxisSize: MainAxisSize.min, children: [
        Image.asset('assets/logo.png', height: 30),
        const SizedBox(width: 8),
        const Text.rich(TextSpan(
          text: 'Subscript ',
          style: TextStyle(fontWeight: FontWeight.bold),
          children: [TextSpan(text: 'AI', style: TextStyle(color: red))],
        )),
      ]);
}

class Heading extends StatelessWidget {
  const Heading(this.title, this.subtitle, {super.key});
  final String title, subtitle;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style:
                  const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          Text(subtitle, style: const TextStyle(color: grey)),
        ]),
      );
}

/// Fades and slides its child in once.
class Reveal extends StatelessWidget {
  const Reveal({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeOutCubic,
        child: child,
        builder: (_, t, c) => Opacity(
            opacity: t,
            child: Transform.translate(
                offset: Offset(0, 24 * (1 - t)), child: c)),
      );
}
