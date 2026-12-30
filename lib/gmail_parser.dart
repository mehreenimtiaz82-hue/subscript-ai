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
    r'receipt|invoice|subscription|renew|membership|payment',
    caseSensitive: false);

/// The service an email probably bills for, or null.
String? detectService(String from, String subject) {
  if (!_billing.hasMatch(subject)) return null;
  final domain =
      RegExp(r'@([A-Za-z0-9.-]+)>?\s*$').firstMatch(from)?.group(1)?.toLowerCase();
  if (domain == null) return null;
  for (final s in _services.entries) {
    if (domain == s.key || domain.endsWith('.${s.key}')) return s.value;
  }
  return null;
}
