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
  const CancellationAssistant(this.name, {super.key, this.savedUrl = ''});
  final String name, savedUrl;

  Widget open(BuildContext context, String label, String url) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: FilledButton(
            onPressed: () => attempt(context, () async {
                  if (!await launchUrl(Uri.parse(url),
                      mode: LaunchMode.externalApplication)) {
                    throw Exception('open failed');
                  }
                }),
            child: Text(label)),
      );

  @override
  Widget build(BuildContext context) {
    final lower = name.toLowerCase();
    String? official;
    for (final g in _guides.entries) {
      if (lower.contains(g.key)) official = g.value;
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
        if (official != null)
          open(context, 'Open official help page', official),
        if (savedUrl.startsWith('https://'))
          open(context, 'Open my saved link', savedUrl),
        if (official == null && savedUrl.isEmpty)
          const Text(
              'No link yet. Add the provider\'s cancellation link on the Details screen.'),
      ]),
    );
  }
}
