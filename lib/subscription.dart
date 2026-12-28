import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

const categories = ['Streaming', 'Music', 'Education', 'Software',
  'Cloud Storage', 'Fitness', 'Shopping', 'Other'];

CollectionReference<Map<String, dynamic>> subsOf(String uid) =>
    FirebaseFirestore.instance.collection('users/$uid/subscriptions');

DateTime nextRenewal(DateTime first, String cycle, DateTime today) {
  final day = DateTime(today.year, today.month, today.day);
  var date = first;
  for (var n = 1; date.isBefore(day); n++) {
    final month = first.month + n * (cycle == 'Monthly' ? 1 : 12);
    final last = DateTime(first.year, month + 1, 0).day;
    date = DateTime(first.year, month, min(first.day, last));
  }
  return date;
}

Map<String, double> yearlyTotals(Iterable<Map<String, dynamic>> items) {
  final totals = <String, double>{};
  for (final s in items.where((s) => s['status'] == 'Active')) {
    final year = (s['priceMinor'] as int) / 100 *
        (s['cycle'] == 'Monthly' ? 12 : 1);
    totals.update(s['currency'], (v) => v + year, ifAbsent: () => year);
  }
  return totals;
}