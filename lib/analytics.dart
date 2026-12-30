import 'package:firebase_analytics/firebase_analytics.dart';

/// Records a usage event. Never include names, emails or amounts.
void track(String event, [Map<String, Object>? details]) {
  try {
    FirebaseAnalytics.instance
        .logEvent(name: event, parameters: details)
        .ignore();
  } catch (_) {
    // Firebase is not running in widget tests.
  }
}
