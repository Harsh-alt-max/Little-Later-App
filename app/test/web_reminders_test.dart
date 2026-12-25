import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:little_later/data/models.dart';
import 'package:little_later/data/store.dart';
import 'package:little_later/services/plat.dart';
import 'package:little_later/services/web_reminders.dart';

void main() {
  test('iPhone web app: what gets scheduled', () async {
    final now = DateTime.now();
    final st = AppStore.memory()..finishOnboarding(asGuest: true, name: 'A');
    int at(Duration d) => now.add(d).millisecondsSinceEpoch;
    Item add(String id, int when, {List<int> days = const []}) {
      final it = Item(id: id, kind: ItemKind.reminder, title: id, folder: '', dueAt: when)..repeatDays = days;
      st.addItem(it);
      return it;
    }

    st.setQuiet(on: false);
    add('soon', at(const Duration(hours: 1)));
    add('justNow', at(const Duration(minutes: -1)));
    add('old', at(const Duration(days: -3)));
    add('daily', at(const Duration(days: -10)), days: [1, 2, 3, 4, 5, 6, 7]);
    add('done', at(const Duration(hours: 2))).completedAt = 1;
    var json = '';
    Plat.notifications = () => 'granted';
    final r = WebReminders(st, schedule: (j) async {
      json = j;
      return true;
    }, show: (_, _, _) {});
    await r.reschedule();
    final got = {for (final e in jsonDecode(json) as List) e['id'] as String: (e['times'] as List).cast<int>()};
    expect(got['soon']!.length, 1);
    expect(got.containsKey('justNow'), true); // a late push still finds its title
    expect(got.containsKey('old'), false);
    expect(got['daily']!.length, inInclusiveRange(59, 62));
    expect(got['daily']!.toSet().length, got['daily']!.length);
    expect((jsonDecode(json) as List).first['title'], contains('says: Time for this'));

    // Quiet hours all day but one minute: everything waits until they end.
    st.setQuiet(on: true, fromMin: 1, toMin: 0);
    await r.reschedule();
    final quiet = (jsonDecode(json) as List).firstWhere((e) => e['id'] == 'soon')['times'].first as int;
    expect(DateTime.fromMillisecondsSinceEpoch(quiet).minute, 0);
    Plat.notifications = () => 'none';
  });
}
