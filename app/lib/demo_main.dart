// Web demo of the real app for showing people: sample data, no account,
// nothing is saved. Build: flutter build web -t lib/demo_main.dart
import 'dart:js_interop';
import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';
import 'package:web/web.dart' as web;

import 'app.dart';
import 'share_app.dart';
import 'data/models.dart';
import 'data/store.dart';
import 'services/auth.dart';
import 'services/link_meta.dart';
import 'services/reminders.dart';
import 'services/sync.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore.memory()..seedDemo();
  // ?onboarding=1 starts at the welcome screens (the preview page's button).
  if (Uri.base.queryParameters['onboarding'] == '1') {
    store.onboarded = false;
    store.userName = '';
  } else {
    store.finishOnboarding(asGuest: true, name: 'Harsh');
  }
  // ?dark=1 opens in the dark theme.
  if (Uri.base.queryParameters['dark'] == '1') store.darkTheme = true;
  // Show off the newer bits: a repeating to-do and a shared folder.
  final n = AppStore.now();
  store.addItem(Item(
    id: 'demo-repeat',
    kind: ItemKind.todoList,
    title: 'Morning routine',
    folder: '',
    dueAt: DateTime(n.year, n.month, n.day + 1, 7, 30).millisecondsSinceEpoch,
    tasks: [TodoTask(id: 'r1', text: 'Stretch for 10 minutes'), TodoTask(id: 'r2', text: 'Drink a glass of water'), TodoTask(id: 'r3', text: 'Plan the top 3 things for today')],
  )..repeatDays = [1, 2, 3, 4, 5]);
  // Sample cover pictures that ship with the preview page.
  for (final id in ['d1', 'd2', 'd3', 'd4', 'd6', 'd7', 'd8', 'd9', 'd11']) {
    store.byId(id)?.thumbnail = Uri.base.resolve('../covers/$id.jpg').toString();
  }
  final goa = store.folders.where((f) => f.name == 'Goa trip').firstOrNull;
  if (goa != null) {
    goa.collab = true;
    goa.extra.addAll({'collabId': 'cf_demo', 'ownerEmail': 'harsh@example.com', 'ownerName': 'Harsh', 'collaborators': ['riya@example.com', 'aman@example.com']});
  }
  final reminders = Reminders(store);
  // ?share=1: the card that opens when you share a reel from another app.
  if (Uri.base.queryParameters['share'] == '1') {
    metaOverride = (url) async {
      await Future<void>.delayed(const Duration(milliseconds: 700));
      return LinkMeta(title: 'Gift ideas he’ll love', image: Uri.base.resolve('../covers/d2.jpg').toString());
    };
    runApp(ShareApp(
      store: store,
      text: 'https://www.instagram.com/reel/C9cafesgoa/',
      auth: AuthService(false),
      sync: SyncService(store, enabled: false),
      reminders: reminders,
      demo: true,
      backdrop: _ReelBackdrop(Uri.base.resolve('../covers/d2.jpg').toString()),
    ));
    return;
  }
  // The preview page can ask for a reminder to "go off" (there are no real
  // notifications in a browser).
  web.window.addEventListener(
    'message',
    ((web.MessageEvent e) {
      final d = e.data;
      if (d == null || !d.isA<JSString>() || (d as JSString).toDart != 'll-ring') return;
      final it = store.items.where((i) => i.kind == ItemKind.reminder && !i.isDone).firstOrNull ?? store.items.where((i) => i.whenTs > 0 && !i.isDone).firstOrNull;
      if (it != null) reminders.showNow(it.id);
    }).toJS,
  );
  runApp(LittleLaterApp(
    store: store,
    services: Services(auth: AuthService(false), sync: SyncService(store, enabled: false), reminders: reminders, platform: false),
  ));
}

/// A dark, blurred stand-in for the app you're sharing from.
class _ReelBackdrop extends StatelessWidget {
  const _ReelBackdrop(this.src);
  final String src;
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        const ColoredBox(color: Color(0xFF0B0B0D)),
        ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24), child: Image.network(src, fit: BoxFit.cover, errorBuilder: (_, _, _) => const SizedBox())),
        const DecoratedBox(
          decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x99000000), Color(0x22000000), Color(0xCC000000)])),
        ),
      ]);
}
