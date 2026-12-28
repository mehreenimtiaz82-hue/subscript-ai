import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../auth_service.dart';

const _guides = {
  'netflix': 'https://help.netflix.com/en/node/407',
  'spotify': 'https://support.spotify.com/article/cancel-premium/',
  'youtube premium': 'https://support.google.com/youtube/answer/6308278',
  'youtube music': 'https://support.google.com/youtube/answer/6308278',
};

class CancellationAssistant extends StatelessWidget {
  const CancellationAssistant(this.name, {super.key});
  final String name;

  @override
  Widget build(BuildContext context) {
    final lower = name.toLowerCase();
    String? url;
    for (final g in _guides.entries) {
      if (lower.contains(g.key)) url = g.value;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Cancellation Assistant')),
      body: ListView(padding: const EdgeInsets.all(24), children: [
        Text(name, style: const TextStyle(fontSize: 24)),
        const SizedBox(height: 16),
        const Text(
            '1. Check who bills you: the provider, an app store or a partner.\n\n'
            '2. Sign in there and open the subscription or billing settings.\n\n'
            '3. Cancel and keep the confirmation email or screenshot.\n\n'
            '4. Return to Details and tap "I\'ve cancelled it".'),
        const SizedBox(height: 16),
        if (url == null)
          const Text(
              'No verified link is stored for this service. Use its official website or app.')
        else
          FilledButton(
              onPressed: () => attempt(context, () async {
                    if (!await launchUrl(Uri.parse(url!),
                        mode: LaunchMode.externalApplication)) {
                      throw Exception('open failed');
                    }
                  }),
              child: const Text('Open official help page')),
      ]),
    );
  }
}
