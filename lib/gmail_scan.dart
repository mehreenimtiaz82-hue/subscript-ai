import 'dart:convert';
import 'package:http/http.dart' as http;
import 'gmail_parser.dart';

const gmailScope = 'https://www.googleapis.com/auth/gmail.readonly';

String autoKey(String uid) => 'gmailAuto_$uid';

Future<Map<String, dynamic>> _getJson(Uri url, String token) async {
  final res = await http.get(url, headers: {
    'Authorization': 'Bearer $token'
  }).timeout(const Duration(seconds: 20));
  if (res.statusCode != 200) throw Exception('Gmail ${res.statusCode}');
  return jsonDecode(res.body) as Map<String, dynamic>;
}

/// Services found in billing emails, with one subject line for each.
Future<Map<String, String>> scanGmail(String token) async {
  const base = '/gmail/v1/users/me/messages';
  final list = await _getJson(
      Uri.https('gmail.googleapis.com', base, {
        'q':
            'newer_than:1y subject:(receipt OR invoice OR subscription OR renewal OR membership OR payment OR trial)',
        'maxResults': '100',
      }),
      token);
  final ids = [
    for (final m in (list['messages'] as List? ?? [])) m['id'] as String
  ];
  final results = <String, String>{};
  for (var i = 0; i < ids.length; i += 10) {
    final batch = await Future.wait(ids.skip(i).take(10).map((id) => _getJson(
        Uri.https('gmail.googleapis.com', '$base/$id', {
          'format': 'metadata',
          'metadataHeaders': ['From', 'Subject'],
        }),
        token)));
    for (final mail in batch) {
      final headers = {
        for (final h in mail['payload']['headers'] as List)
          (h['name'] as String).toLowerCase(): h['value'] as String
      };
      final subject = headers['subject'] ?? '';
      final service = detectService(headers['from'] ?? '', subject,
          mail['snippet'] as String? ?? '');
      if (service != null) results.putIfAbsent(service, () => subject);
    }
  }
  return results;
}
