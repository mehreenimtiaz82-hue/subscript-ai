import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../subscription.dart';
import '../theme.dart';
import '../widgets.dart';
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

  Widget stat(String label, String value) => Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: grey)),
        FittedBox(
            child: Text(value,
                style: const TextStyle(
                    fontSize: 24, fontWeight: FontWeight.bold))),
      ]));

  @override
  Widget build(BuildContext context) {
    final totals = yearlyTotals(docs.map((d) => d.data));
    final rarely = yearlyTotals(
        docs.map((d) => d.data).where((s) => s['usage'] == 'Rarely'));
    final upcoming = docs.where((d) => d.data['status'] == 'Active').toList()
      ..sort((a, b) => _next(a.data).compareTo(_next(b.data)));
    return ListView(padding: const EdgeInsets.all(16), children: [
      Reveal(
          child: Heading(
              (user.displayName?.trim().isNotEmpty ?? false)
                  ? 'Hello, ${user.displayName!.trim().split(' ').first}'
                  : 'Hello',
              'Take control of your subscriptions.')),
      for (final currency in totals.isEmpty ? ['USD'] : totals.keys)
        Card(
            child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(children: [
                  stat('Monthly spending',
                      '$currency ${((totals[currency] ?? 0) / 12).toStringAsFixed(2)}'),
                  stat('Potential savings',
                      '$currency ${((rarely[currency] ?? 0) / 12).toStringAsFixed(2)}'),
                ]))),
      const Text('Savings count services you rated Rarely.',
          style: TextStyle(color: grey, fontSize: 12)),
      const SizedBox(height: 8),
      if (docs.isEmpty)
        OutlinedButton.icon(
            onPressed: () => openForm(context, user.uid),
            icon: const Icon(Icons.add),
            label: const Text('Add your first subscription')),
      const SizedBox(height: 16),
      const Text('Upcoming renewals', style: TextStyle(fontSize: 18)),
      if (upcoming.isEmpty)
        const Card(
            child: ListTile(
                leading: Icon(Icons.event_outlined, color: red),
                title: Text('No upcoming renewals'),
                subtitle: Text('Add a subscription to see it here.'))),
      for (final d in upcoming.take(3))
        SubscriptionTile(user.uid, d.id, d.data),
      for (final currency in totals.keys) SpendingOverview(docs, currency),
      const SizedBox(height: 16),
      OutlinedButton(
          onPressed: () => push(context, 'Spending Analytics',
              (c, docs) => AnalyticsView(docs)),
          child: const Text('Spending Analytics')),
      const SizedBox(height: 12),
      OutlinedButton(
          onPressed: () => push(context, 'Cancellation History',
              (c, docs) => HistoryView(user.uid, docs)),
          child: const Text('Cancellation History')),
      const SizedBox(height: 12),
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

class SpendingOverview extends StatefulWidget {
  const SpendingOverview(this.docs, this.currency, {super.key});
  final Docs docs;
  final String currency;
  @override
  State<SpendingOverview> createState() => _OverviewState();
}

class _OverviewState extends State<SpendingOverview> {
  bool yearly = false;

  @override
  Widget build(BuildContext context) {
    final parts = <String, double>{};
    for (final d in widget.docs) {
      final s = d.data;
      if (s['status'] != 'Active' || s['currency'] != widget.currency) continue;
      final value = yearlyTotals([s])[widget.currency]! / (yearly ? 1 : 12);
      parts.update(s['category'], (v) => v + value, ifAbsent: () => value);
    }
    final colors = [red, white, grey, red.withValues(alpha: 0.5), line];
    final total = parts.values.fold(0.0, (a, b) => a + b);
    final entries = parts.entries.toList();
    return Card(
        child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(children: [
              SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: false, label: Text('Monthly')),
                    ButtonSegment(value: true, label: Text('Yearly')),
                  ],
                  selected: {yearly},
                  onSelectionChanged: (v) => setState(() => yearly = v.first)),
              const SizedBox(height: 20),
              SizedBox(
                  height: 140,
                  width: 140,
                  child: CustomPaint(
                      painter: _Donut(parts.values.toList(), colors),
                      child: Center(
                          child: Text(
                              '${widget.currency}\n${total.toStringAsFixed(2)}',
                              textAlign: TextAlign.center)))),
              const SizedBox(height: 16),
              for (var i = 0; i < entries.length; i++)
                Row(children: [
                  Icon(Icons.circle,
                      size: 10, color: colors[i % colors.length]),
                  const SizedBox(width: 8),
                  Expanded(child: Text(entries[i].key)),
                  Text(entries[i].value.toStringAsFixed(2)),
                ]),
            ])));
  }
}

class _Donut extends CustomPainter {
  _Donut(this.values, this.colors);
  final List<double> values;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold(0.0, (a, b) => a + b);
    if (total == 0) return;
    var start = -pi / 2;
    for (var i = 0; i < values.length; i++) {
      final sweep = values[i] / total * 2 * pi;
      canvas.drawArc(
          (Offset.zero & size).deflate(8),
          start,
          sweep,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 16
            ..color = colors[i % colors.length]);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_Donut old) => true;
}
