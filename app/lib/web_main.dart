// Little Later on iPhone: the same app as Android, opened in Safari and added
// to the Home Screen. Build: tool/build_iphone.sh
import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import 'app.dart';
import 'config.dart';
import 'data/store.dart';
import 'screens/save_sheet.dart' show shareText;
import 'data/titles.dart';
import 'services/auth.dart';
import 'services/link_meta.dart';
import 'services/plat.dart';
import 'services/sync.dart';
import 'services/web_reminders.dart';
import 'theme/tokens.dart';

/// iphone/ll-web.js
@JS('LL')
external _LL get _ll;

extension type _LL(JSObject _) implements JSObject {
  external bool get standalone;
  external String get helper;
  external String get home;
  external String permission();
  external JSPromise<JSString> enable();
  external JSPromise<JSBoolean> schedule(String json);
  external void show(String title, String body, String id);
  external JSPromise<JSString> keepPhoto(String src);
  external void google();
  external String takeToken();
  external String takeOpen();
  external void listenOpen(JSFunction f);
  external void theme(String color);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Plat.web = true;
  Plat.installed = _ll.standalone;
  Plat.keepPhoto = (path) async => (await _ll.keepPhoto(path).toDart).toDart;
  Plat.image = _image;
  Plat.notifications = () => _ll.permission();
  metaOverride = _meta;
  shareText = (text) => SharePlus.instance.share(ShareParams(text: text));

  var firebase = false;
  try {
    await Firebase.initializeApp(options: firebaseOptions.copyWith(authDomain: 'littlelater-61969.firebaseapp.com')).timeout(const Duration(seconds: 12));
    firebase = true;
  } catch (_) {}
  final store = await AppStore.load();
  final auth = _WebAuth(firebase);
  final failed = await auth.finishGoogle(_ll.takeToken(), store);

  final reminders = WebReminders(
    store,
    schedule: (json) async => (await _ll.schedule(json).toDart).toDart,
    show: (title, body, id) => _ll.show(title, body, id),
  );
  Plat.askNotifications = () async {
    final r = (await _ll.enable().toDart).toDart;
    unawaited(reminders.reschedule());
    return r;
  };
  final open = _ll.takeOpen();
  if (open.isNotEmpty) reminders.launchItemId = open;
  _ll.listenOpen(((JSString id) => reminders.showNow(id.toDart)).toJS);

  void theme() {
    final c = (store.darkTheme ? LL.darkTheme : LL.light).bg;
    _ll.theme('#${(c.toARGB32() & 0xffffff).toRadixString(16).padLeft(6, '0')}');
  }

  var dark = store.darkTheme;
  store.addListener(() {
    if (dark != store.darkTheme) {
      dark = store.darkTheme;
      Timer(const Duration(milliseconds: 50), theme);
    }
  });
  await reminders.init();
  runApp(LittleLaterApp(
    store: store,
    services: Services(auth: auth, sync: SyncService(store, enabled: firebase), reminders: reminders, notice: failed),
  ));
  WidgetsBinding.instance.addPostFrameCallback((_) => theme());
  _showLastFrame();
}

/// Safari can miss the last frame when everything stops moving (a picture that
/// just loaded stays blank, a fade stops halfway). Draw a few more times then.
void _showLastFrame() {
  const waits = [90, 250, 600];
  final b = WidgetsBinding.instance;
  Timer? idle;
  var step = 0, ours = false;
  b.addPersistentFrameCallback((_) {
    step = ours ? step + 1 : 0;
    ours = false;
    idle?.cancel();
    if (step >= waits.length) return;
    idle = Timer(Duration(milliseconds: waits[step]), () {
      ours = true;
      b.scheduleFrame();
    });
  });
}

String _image(String url) {
  if (_ll.helper.isEmpty || url.startsWith(_ll.home) || Uri.tryParse(url)?.host == 'i.ytimg.com') return url;
  return '${_ll.helper}/img?url=${Uri.encodeComponent(url)}';
}

Future<LinkMeta> _meta(String url) async {
  final yt = await youtubeMeta(url);
  if (yt != null) return yt;
  const later = LinkMeta(tried: false);
  if (_ll.helper.isEmpty) return later;
  try {
    final r = await http.get(Uri.parse('${_ll.helper}/meta?url=${Uri.encodeComponent(url)}')).timeout(const Duration(seconds: 9));
    if (r.statusCode != 200) return later;
    final m = jsonDecode(utf8.decode(r.bodyBytes)) as Map;
    final title = '${m['title'] ?? ''}', image = '${m['image'] ?? ''}';
    return LinkMeta(title: title.isEmpty ? null : cleanTitle(title), image: image.isEmpty ? null : image);
  } catch (_) {
    return later;
  }
}

class _WebAuth extends AuthService {
  _WebAuth(super.ready);

  @override
  Future<String?> google() async {
    if (!ready) return super.google();
    if (_ll.standalone) {
      // Leaves for Google's page and comes back to finishGoogle.
      _ll.google();
      await Future<void>.delayed(const Duration(seconds: 8));
      return 'cancelled';
    }
    try {
      await FirebaseAuth.instance.signInWithPopup(GoogleAuthProvider()..setCustomParameters({'prompt': 'select_account'}));
      return null;
    } on FirebaseAuthException catch (e) {
      if (e.code.contains('popup-closed') || e.code.contains('cancelled')) return 'cancelled';
      return 'Google sign-in failed. Try again.';
    } catch (_) {
      return 'Google sign-in failed. Try again.';
    }
  }

  /// Signs in with what Google sent back. Returns what to tell the person if it failed.
  Future<String?> finishGoogle(String token, AppStore store) async {
    if (token.isEmpty) return null;
    const sorry = 'Google sign-in failed. Try again.';
    if (token == 'error' || !ready) return sorry;
    try {
      final u = (await FirebaseAuth.instance.signInWithCredential(GoogleAuthProvider.credential(accessToken: token))).user;
      if (u == null) return sorry;
      final email = (u.email ?? '').toLowerCase();
      store.finishOnboarding(asGuest: false, email: email, name: store.userName.isNotEmpty ? store.userName : (u.displayName ?? email.split('@').first));
      return null;
    } catch (_) {
      return sorry;
    }
  }
}
