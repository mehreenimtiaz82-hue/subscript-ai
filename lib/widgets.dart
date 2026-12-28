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