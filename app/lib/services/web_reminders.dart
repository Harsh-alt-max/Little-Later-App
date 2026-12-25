import 'dart:async';
import 'dart:convert';
import 'dart:math';

import '../data/models.dart';
import 'plat.dart';
import 'reminders.dart';

/// Reminders for the iPhone web app. The phone wakes up when the helper sends
/// a push at the right time (helper/); while the app is open without
/// notifications, the reminder screen opens by itself.
class WebReminders extends Reminders {
  WebReminders(super.store, {required this.schedule, required this.show});

  /// Hands over everything that's due, with its times.
  final Future<bool> Function(String json) schedule;
  final void Function(String title, String body, String id) show;

  static const _days = 60, _max = 400;
  Timer? _wait, _next;
  String _sent = '';
  final _rang = <String>{};

  @override
  bool get ready => true;

  @override
  Future<void> init() async {
    store.changes.listen((_) => _soon());
    store.addListener(_soon);
    await reschedule();
  }

  void _soon() {
    _wait?.cancel();
    _wait = Timer(const Duration(milliseconds: 900), reschedule);
  }

  @override
  Future<bool> enabled() async => Plat.notifications() == 'granted';

  /// Never asks by itself: that only works from a tap (see notifySheet).
  @override
  Future<bool> askPermission() => enabled();

  @override
  Future<bool> sendTest() async => false;

  @override
  Future<void> preview({int? tone, bool? vibe}) async {}

  @override
  Future<void> sharedAdded(Folder f, Item it) async {
    if (!store.notifOn || store.isMuted(f) || it.extra['msg'] == true) return;
    final (title, body) = sharedText(f, it);
    show(title, body, it.id);
  }

  /// Every moment something is due, soonest first. The last day is included
  /// too: a push can arrive late and still needs to know what it was for.
  List<(Item, int)> dueTimes(DateTime now) {
    final out = <(Item, int)>[];
    if (!store.notifOn) return out;
    final start = now.subtract(const Duration(days: 1)), end = now.add(const Duration(days: _days));
    for (final it in store.items) {
      if (!alerts(it)) continue;
      final base = DateTime.fromMillisecondsSinceEpoch(it.whenTs);
      if (!it.repeats) {
        if (base.isAfter(start)) out.add((it, quiet(base).millisecondsSinceEpoch));
        continue;
      }
      var from = base.isAfter(start) ? base : start;
      while (true) {
        final d = nextRepeat(base, it.repeatDays, from);
        if (d.isBefore(from) || d.isAfter(end)) break;
        out.add((it, quiet(d).millisecondsSinceEpoch));
        from = DateTime(d.year, d.month, d.day + 1);
      }
    }
    out.sort((a, b) => a.$2.compareTo(b.$2));
    return out.take(_max).toList();
  }

  @override
  Future<void> reschedule() async {
    final now = DateTime.now();
    final all = dueTimes(now);
    final up = all.where((e) => e.$2 > now.millisecondsSinceEpoch).toList();
    _ringWhileOpen(up, now);
    if (up.isNotEmpty && Plat.notifications() == 'default') Plat.onNeedNotifications?.call();
    final byItem = <String, ({Item it, List<int> times})>{};
    for (final (it, at) in all) {
      byItem.putIfAbsent(it.id, () => (it: it, times: [])).times.add(at);
    }
    final json = jsonEncode([
      for (final e in byItem.values) {'id': e.it.id, 'title': alertTitle(e.it), 'body': e.it.title, 'times': e.times},
    ]);
    final key = '${Plat.notifications()}$json';
    if (key == _sent) return;
    if (await schedule(json) || Plat.notifications() != 'granted') _sent = key;
  }

  void _ringWhileOpen(List<(Item, int)> up, DateTime now) {
    _next?.cancel();
    if (up.isEmpty || Plat.notifications() == 'granted') return;
    final (it, at) = up.first;
    // Long timers aren't reliable in browsers: look again every hour.
    final left = Duration(milliseconds: min(at - now.millisecondsSinceEpoch + 200, 3600000));
    _next = Timer(left, () {
      if (Plat.notifications() != 'granted' && DateTime.now().millisecondsSinceEpoch >= at && _rang.add('${it.id}$at')) showNow(it.id);
      reschedule();
    });
  }
}
