import 'dart:async';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../analytics.dart';
import '../gmail_scan.dart';
import '../google_auth.dart';
import '../reminders.dart';
import '../subscription.dart';
import '../theme.dart';
import '../widgets.dart';
import 'account.dart';
import 'agent.dart';
import 'dashboard.dart';
import 'gmail.dart';
import 'subscription_form.dart';

typedef Docs = List<({String id, Map<String, dynamic> data})>;

void openForm(BuildContext context, String uid,
        [String? id, Map<String, dynamic>? data]) =>
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => SubscriptionForm(uid, id: id, data: data)));

String showDate(BuildContext context, DateTime d) =>
    MaterialLocalizations.of(context).formatMediumDate(d);

/// Live records with loading, error, offline and empty states.
class Records extends StatefulWidget {
  const Records(this.uid, this.builder, {super.key});
  final String uid;
  final Widget Function(BuildContext, Docs) builder;
  @override
  State<Records> createState() => _RecordsState();
}

class _RecordsState extends State<Records> {
  late final stream =
      subsOf(widget.uid).snapshots(includeMetadataChanges: true);

  @override
  Widget build(BuildContext context) => StreamBuilder(
        stream: stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(
                child: Text('Could not load. Restart the app to retry.'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final offline = snap.data!.metadata.isFromCache;
          final Docs docs = [
            for (final d in snap.data!.docs) (id: d.id, data: d.data())
          ];
          if (docs.isEmpty && offline) {
            return Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              const Text('Waiting for connection to load.'),
              const SizedBox(height: 16),
              OutlinedButton(
                  onPressed: () => openForm(context, widget.uid),
                  child: const Text('Add Subscription')),
            ]));
          }
          return Column(children: [
            if (offline) const Text('Offline or syncing: showing saved data.'),
            Expanded(child: widget.builder(context, docs)),
          ]);
        },
      );
}

class SubscriptionTile extends StatelessWidget {
  const SubscriptionTile(this.uid, this.id, this.data, {super.key});
  final String uid, id;
  final Map<String, dynamic> data;

  @override
  Widget build(BuildContext context) {
    final cancelled = data['status'] == 'Cancelled';
    final when = cancelled
        ? 'Cancelled ${showDate(context, data['cancelledAt'].toDate())}'
        : 'Renews ${showDate(context, nextRenewal(data['renewal'].toDate(), data['cycle'], DateTime.now()))}';
    return Card(
        child: ListTile(
      leading: CircleAvatar(
          backgroundColor: cancelled ? line : red,
          foregroundColor: white,
          child: Text((data['name'] as String).characters.first.toUpperCase())),
      title: Text(data['name']),
      subtitle: Text('${data['category']} | $when'),
      trailing: Text(
          '${data['currency']} ${(data['priceMinor'] / 100).toStringAsFixed(2)}\n${data['cycle']}',
          textAlign: TextAlign.right,
          style: TextStyle(color: cancelled ? grey : white)),
      onTap: () => openForm(context, uid, id, data),
    ));
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell(this.user, {super.key});
  final User user;
  @override
  State<HomeShell> createState() => _ShellState();
}

class _ShellState extends State<HomeShell> with WidgetsBindingObserver {
  int tab = 0;
  String search = '', filter = 'All';
  late final StreamSubscription<Object> reminders;
  ScaffoldMessengerState? messenger;
  bool checking = false;

  @override
  void initState() {
    super.initState();
    reminders = startReminders(widget.user.uid);
    WidgetsBinding.instance.addObserver(this);
    checkGmail();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    messenger = ScaffoldMessenger.of(context);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) checkGmail();
  }

  /// Silent check: never opens a Google popup.
  Future<void> checkGmail() async {
    if (checking) return;
    checking = true;
    try {
      final uid = widget.user.uid;
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(autoKey(uid)) != true) return;
      await initGoogle();
      final access = await GoogleSignIn.instance.authorizationClient
          .authorizationForScopes([gmailScope]);
      if (access == null) return;
      final found = await scanGmail(access.accessToken);
      final saved = {
        for (final d in (await subsOf(uid).get()).docs)
          (d.data()['name'] as String).toLowerCase()
      };
      final dismissedKey = 'gmailDismissed_$uid';
      final dismissed = prefs.getStringList(dismissedKey) ?? [];
      final fresh = found.keys
          .where((n) =>
              !saved.contains(n.toLowerCase()) && !dismissed.contains(n))
          .toList();
      if (!mounted || fresh.isEmpty) return;
      final name = fresh.first;
      messenger!
        ..clearMaterialBanners()
        ..showMaterialBanner(MaterialBanner(
          content: Text('New subscription found in Gmail: $name'),
          actions: [
            TextButton(
                onPressed: () {
                  messenger!.hideCurrentMaterialBanner();
                  prefs.setStringList(dismissedKey, [...dismissed, name]);
                },
                child: const Text('Dismiss')),
            TextButton(
                onPressed: () {
                  messenger!.hideCurrentMaterialBanner();
                  Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) =>
                              SubscriptionForm(uid, prefillName: name)));
                },
                child: const Text('Review')),
          ],
        ));
    } catch (_) {
      // Offline or access removed: the manual scan reports errors.
    } finally {
      checking = false;
    }
  }

  @override
  void dispose() {
    stopReminders(reminders);
    WidgetsBinding.instance.removeObserver(this);
    messenger?.clearMaterialBanners();
    super.dispose();
  }

  Widget list(BuildContext context, Docs docs) {
    final shown = docs.where((d) {
      final s = d.data;
      return (filter == 'All' || s['status'] == filter) &&
          '${s['name']} ${s['category']}'
              .toLowerCase()
              .contains(search.toLowerCase());
    }).toList();
    return ListView(padding: const EdgeInsets.all(16), children: [
      const Heading('My Subscriptions',
          'Manage all your recurring subscriptions in one place.'),
      TextFormField(
        initialValue: search,
        onChanged: (v) => setState(() => search = v),
        decoration: const InputDecoration(
            prefixIcon: Icon(Icons.search),
            labelText: 'Search name or category'),
      ),
      const SizedBox(height: 12),
      Wrap(spacing: 8, children: [
        for (final f in ['All', 'Active', 'Cancelled'])
          ChoiceChip(
              label: Text(
                  '$f ${docs.where((d) => f == 'All' || d.data['status'] == f).length}'),
              selected: filter == f,
              onSelected: (_) => setState(() => filter = f)),
      ]),
      if (shown.isEmpty)
        Padding(
            padding: const EdgeInsets.all(24),
            child: Text(docs.isEmpty ? 'No subscriptions yet.' : 'No matches.',
                textAlign: TextAlign.center)),
      for (final d in shown) SubscriptionTile(widget.user.uid, d.id, d.data),
      const SizedBox(height: 8),
      OutlinedButton.icon(
          onPressed: () => openForm(context, widget.user.uid),
          icon: const Icon(Icons.add),
          label: const Text('Add Subscription')),
      const SizedBox(height: 12),
      OutlinedButton.icon(
          onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (_) => GmailScreen(widget.user.uid, {
                        for (final d in docs)
                          (d.data['name'] as String).toLowerCase()
                      }))),
          icon: const Icon(Icons.mail_outline),
          label: const Text('Find in Gmail (test users)')),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final uid = widget.user.uid;
    return Scaffold(
      appBar: AppBar(title: const BrandBar()),
      body: IndexedStack(index: tab, children: [
        Records(
            uid,
            (c, docs) => HomeTab(widget.user, docs,
                askAi: () => setState(() => tab = 3))),
        Records(uid, list),
        Records(uid, (c, docs) => CalendarTab(uid, docs)),
        const AgentScreen(),
        AccountScreen(widget.user),
      ]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) {
          const names = ['home', 'subs', 'calendar', 'agent', 'profile'];
          track('tab_open', {'tab': names[i]});
          setState(() => tab = i);
        },
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
              icon: Icon(Icons.layers_outlined), label: 'Subs'),
          NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined), label: 'Calendar'),
          NavigationDestination(
              icon: Icon(Icons.smart_toy_outlined), label: 'AI Agent'),
          NavigationDestination(
              icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }
}
