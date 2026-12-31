const _services = {
  'netflix.com': 'Netflix',
  'spotify.com': 'Spotify',
  'youtube.com': 'YouTube Premium',
  'canva.com': 'Canva',
  'adobe.com': 'Adobe',
  'microsoft.com': 'Microsoft',
  'openai.com': 'ChatGPT',
  'disneyplus.com': 'Disney+',
  'dropbox.com': 'Dropbox',
  'notion.so': 'Notion',
  'coursera.org': 'Coursera',
  'linkedin.com': 'LinkedIn Premium',
};

final _billing = RegExp(
    r'receipt|invoice|subscription|renew|membership|payment|trial',
    caseSensitive: false);

/// The service an email probably bills for, or null.
String? detectService(String from, String subject, [String snippet = '']) {
  final text = '$subject $snippet';
  final google = RegExp(r'[@.]google\.com>?\s*$').hasMatch(from);
  if (google &&
      _billing.hasMatch(text) &&
      RegExp(r'gemini|google one|google ai', caseSensitive: false)
          .hasMatch(text)) {
    return 'Gemini';
  }
  if (!_billing.hasMatch(subject)) return null;
  // Demo only: set with --dart-define=DEMO_SENDER=you@example.com
  const demo = String.fromEnvironment('DEMO_SENDER');
  if (demo.isNotEmpty && from.contains(demo)) {
    for (final name in _services.values) {
      if (subject.contains(name)) return name;
    }
  }
  final domain =
      RegExp(r'@([A-Za-z0-9.-]+)>?\s*$').firstMatch(from)?.group(1)?.toLowerCase();
  if (domain == null) return null;
  for (final s in _services.entries) {
    if (domain == s.key || domain.endsWith('.${s.key}')) return s.value;
  }
  return null;
}
