import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../subscription.dart';
import '../theme.dart';
import 'subscriptions.dart';

/// Day of [month] on which a payment falls, or null if none.
int? dueDay(DateTime renewal, String cycle, DateTime month) {
  final diff =
      (month.year - renewal.year) * 12 + month.month - renewal.month;
  if (diff < 0 || (cycle == 'Yearly' && diff % 12 != 0)) return null;
  return min(renewal.day, DateTime(month.year, month.month + 1, 0).day);
}

DateTime _next(Map<String, dynamic> s) =>
    nextRenewal(s['renewal'].toDate(), s['cycle'], DateTime.now());

class HomeTab extends StatelessWidget {
  const HomeTab(this.user, this.docs, {super.key, required this.askAi});
  final User user;
  final Docs docs;
  final VoidCallback askAi;

  void push(BuildContext context, String title,
          Widget Function(BuildContext, Docs) body) =>
      Navigator.push(
          context,
          MaterialPageRoute(
              builder: (_) => Scaffold(
                  appBar: AppBar(title: Text(title)),
                  body: Records(user.uid, body))));

  @override
  Widget build(BuildContext context) {
    final totals = yearlyTotals(docs.map((d) => d.data));
    final rarely = yearlyTotals(
        docs.map((d) => d.data).where((s) => s['usage'] == 'Rarely'));
    final upcoming = docs.where((d) => d.data['status'] == 'Active').toList()
      ..sort((a, b) => _next(a.data).compareTo(_next(b.data)));
    return ListView(padding: const EdgeInsets.all(16), children: [
      Text('Hello, ${user.displayName ?? ''}',
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
      if (totals.isEmpty) const Text('No active subscriptions.'),
      for (final t in totals.entries)
        Card(
            child: ListTile(
          title: Text(
              '${t.key} ${(t.value / 12).toStringAsFixed(2)} per month'),
          subtitle: Text('${t.key} ${t.value.toStringAsFixed(2)} per year'),
        )),
      for (final r in rarely.entries)
        Card(
            child: ListTile(
          leading: const Icon(Icons.savings_outlined, color: red),
          title: Text(
              'Possible saving: ${r.key} ${(r.value / 12).toStringAsFixed(2)} per month'),
          subtitle: const Text('From services you rated Rarely'),
        )),
      const SizedBox(height: 16),
      const Text('Upcoming renewals', style: TextStyle(fontSize: 18)),
      for (final d in upcoming.take(3))
        SubscriptionTile(user.uid, d.id, d.data),
      const SizedBox(height: 16),
      OutlinedButton(
          onPressed: () => push(context, 'Spending Analytics',
              (c, docs) => AnalyticsView(docs)),
          child: const Text('Spending Analytics')),
      OutlinedButton(
          onPressed: () => push(context, 'Cancellation History',
              (c, docs) => HistoryView(user.uid, docs)),
          child: const Text('Cancellation History')),
      FilledButton(onPressed: askAi, child: const Text('Ask Subscript AI')),
    ]);
  }
}

class CalendarTab extends StatefulWidget {
  const CalendarTab(this.uid, this.docs, {super.key});
  final String uid;
  final Docs docs;
  @override
  State<CalendarTab> createState() => _CalendarState();
}

class _CalendarState extends State<CalendarTab> {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  int? selected;

  void move(int by) => setState(() {
        month = DateTime(month.year, month.month + by);
        selected = null;
      });

  @override
  Widget build(BuildContext context) {
    final due = [
      for (final d in widget.docs)
        if (d.data['status'] == 'Active')
          if (dueDay(d.data['renewal'].toDate(), d.data['cycle'], month)
              case final day?)
            (day: day, doc: d)
    ]..sort((a, b) => a.day.compareTo(b.day));
    final days = DateTime(month.year, month.month + 1, 0).day;
    final blanks = month.weekday % 7;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        IconButton(
            tooltip: 'Previous month',
            onPressed: () => move(-1),
            icon: const Icon(Icons.chevron_left)),
        Expanded(
            child: Text(
                MaterialLocalizations.of(context).formatMonthYear(month),
                textAlign: TextAlign.center)),
        IconButton(
            tooltip: 'Next month',
            onPressed: () => move(1),
            icon: const Icon(Icons.chevron_right)),
      ]),
      GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (final w in ['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'])
              Center(child: Text(w, style: const TextStyle(color: grey))),
            for (var i = 0; i < blanks; i++) const SizedBox(),
            for (var day = 1; day <= days; day++)
              InkWell(
                onTap: () => setState(
                    () => selected = selected == day ? null : day),
                child: Container(
                  margin: const EdgeInsets.all(3),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: due.any((e) => e.day == day) ? red : null,
                    border: selected == day ? Border.all(color: white) : null,
                  ),
                  child: Text('$day'),
                ),
              ),
          ]),
      if (!due.any((e) => selected == null || e.day == selected))
        const Text('No renewals for this selection.'),
      for (final e in due)
        if (selected == null || e.day == selected)
          SubscriptionTile(widget.uid, e.doc.id, e.doc.data),
    ]);
  }
}

class AnalyticsView extends StatelessWidget {
  const AnalyticsView(this.docs, {super.key});
  final Docs docs;

  Widget bar(String label, double value, double largest) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$label: ${value.toStringAsFixed(2)}'),
          LinearProgressIndicator(
              value: largest == 0 ? 0 : value / largest, minHeight: 8),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final active = docs
        .map((d) => d.data)
        .where((s) => s['status'] == 'Active')
        .toList();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sections = <Widget>[];
    for (final currency in {for (final s in active) s['currency'] as String}) {
      final mine = active.where((s) => s['currency'] == currency);
      final byCategory = <String, double>{
        for (final s in mine)
          s['category']: yearlyTotals(
                  mine.where((x) => x['category'] == s['category']))[currency] ??
              0
      };
      final months = <DateTime, double>{};
      for (var i = 0; i < 12; i++) {
        final month = DateTime(now.year, now.month + i);
        var sum = 0.0;
        for (final s in mine) {
          final day = dueDay(s['renewal'].toDate(), s['cycle'], month);
          if (day != null &&
              !DateTime(month.year, month.month, day).isBefore(today)) {
            sum += s['priceMinor'] / 100;
          }
        }
        months[month] = sum;
      }
      sections.addAll([
        Text('$currency: yearly cost by category',
            style: const TextStyle(fontSize: 18)),
        for (final e in byCategory.entries)
          bar(e.key, e.value, byCategory.values.reduce(max)),
        const SizedBox(height: 16),
        Text('$currency: expected payments, next 12 months',
            style: const TextStyle(fontSize: 18)),
        for (final e in months.entries)
          bar(MaterialLocalizations.of(context).formatMonthYear(e.key),
              e.value, months.values.reduce(max)),
        const SizedBox(height: 24),
      ]);
    }
    return ListView(
        padding: const EdgeInsets.all(16),
        children: sections.isEmpty
            ? [const Text('No active subscriptions to analyse.')]
            : sections);
  }
}

class HistoryView extends StatelessWidget {
  const HistoryView(this.uid, this.docs, {super.key});
  final String uid;
  final Docs docs;

  @override
  Widget build(BuildContext context) {
    final cancelled = docs
        .where((d) => d.data['status'] == 'Cancelled')
        .toList()
      ..sort((a, b) =>
          b.data['cancelledAt'].compareTo(a.data['cancelledAt']));
    return ListView(padding: const EdgeInsets.all(16), children: [
      if (cancelled.isEmpty) const Text('No cancellations recorded.'),
      for (final d in cancelled) SubscriptionTile(uid, d.id, d.data),
    ]);
  }
}
