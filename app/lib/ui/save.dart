// The save sheet: Link / Reminder / To-do. Opens from +, or grows out of the
// "Paste a link or type a reminder" bar on Today and shrinks back into it.
import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../data/models.dart';
import '../data/nl.dart';
import '../data/store.dart';
import '../screens/save_sheet.dart' show parseLink, fetchTitle, LinkInfo, suggestFolder, extractUrl, newFolderSheet;
import '../services/haptics.dart';
import '../services/plat.dart';
import '../theme/tokens.dart';
import 'actions.dart';
import 'kit.dart';

// =============================================================================
// Text field that lights up the time words as you type.

class NLController extends TextEditingController {
  NLController({super.text});
  bool enabled = true;
  @override
  TextSpan buildTextSpan({required BuildContext context, TextStyle? style, required bool withComposing}) {
    final ll = LL.of(context);
    final v = text;
    if (!enabled || v.isEmpty || RegExp(r'https?://|www\.').hasMatch(v)) return TextSpan(text: v, style: style);
    final r = parseNL(v);
    if (!r.found) return TextSpan(text: v, style: style);
    final kids = <InlineSpan>[];
    var last = 0;
    for (final (a, b) in r.ranges) {
      if (a < last) continue;
      if (a > last) kids.add(TextSpan(text: v.substring(last, a)));
      kids.add(TextSpan(text: v.substring(a, b), style: TextStyle(color: ll.blueInk, backgroundColor: ll.blueSoft)));
      last = b;
    }
    if (last < v.length) kids.add(TextSpan(text: v.substring(last)));
    return TextSpan(style: style, children: kids);
  }
}

/// What a sentence will become: a link's new time, several reminders / a
/// list (with a switch), or the detected time chips.
class PlanPreview extends StatelessWidget {
  const PlanPreview({super.key, required this.plan, required this.mode, required this.onMode, this.center = false});
  final Plan plan;
  final String? mode;
  final ValueChanged<String> onMode;
  final bool center;
  @override
  Widget build(BuildContext context) {
    final ll = LL.of(context);
    final r = plan.nl;
    if (plan.link != null) {
      final when = r.date ?? defaultReminderTime();
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: ll.chip, borderRadius: BorderRadius.circular(18)),
        child: Row(children: [
          Cover2(item: plan.link!, width: 52, height: 52, radius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(plan.link!.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: t(15, FontWeight.w600, ll.ink)),
              const SizedBox(height: 3),
              Row(children: [LLIcon('clock', size: 13, color: ll.blueInk), const SizedBox(width: 5), Flexible(child: Text('comes back ${fmtDay(when)}, ${fmtT(when)}', style: t(13, FontWeight.w500, ll.blueInk)))]),
            ]),
          ),
        ]),
      );
    }
    if (plan.split != null) {
      final sp = plan.split!;
      final m = mode ?? sp.def;
      Widget row(String icon, String title, String right, {bool step = false, bool head = false}) => Container(
            margin: EdgeInsets.only(left: step ? 18 : 0, top: 2),
            height: 38,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: ll.chip, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              step
                  ? Container(width: 16, height: 16, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ll.ink3, width: 1.5)))
                  : Opacity(opacity: .7, child: LLIcon(icon, size: 16, color: ll.ink)),
              const SizedBox(width: 10),
              Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: t(15, head ? FontWeight.w600 : FontWeight.w500, ll.ink))),
              Text(right, style: t(13, FontWeight.w500, ll.blueInk)),
            ]),
          );
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SegTabs(options: [('reminders', '${sp.parts.length} reminders'), ('list', '1 to-do list')], value: m, onChanged: onMode, height: 38),
        const SizedBox(height: 6),
        if (m == 'reminders')
          for (final p in sp.parts) row('bell', p.title, p.nl.date == null ? '' : '${fmtDay(p.nl.date!)}, ${fmtT(p.nl.date!)}')
        else ...[
          row('todo', sp.listTitle, '${sp.parts.length} steps', head: true),
          for (final p in sp.parts) row('', p.title, p.timed && p.nl.date != null ? fmtT(p.nl.date!) : '', step: true),
        ],
      ]);
    }
    if (!r.found) return const SizedBox.shrink();
    Widget chip(String? icon, String text, {bool accent = false}) => Container(
          height: 30,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(color: ll.chip, borderRadius: BorderRadius.circular(99)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (icon != null) ...[LLIcon(icon, size: 14, color: accent ? ll.blueInk : ll.ink), const SizedBox(width: 6)],
            Text(text, style: t(13, FontWeight.w500, accent ? ll.blueInk : ll.ink)),
          ]),
        );
    final title = cleanTitle(r.title);
    return Wrap(alignment: center ? WrapAlignment.center : WrapAlignment.start, spacing: 6, runSpacing: 6, children: [
      if (r.date != null) chip('clock', r.timeSet ? '${fmtDay(r.date!)}, ${fmtT(r.date!)}' : '${fmtDay(r.date!)}, pick a time', accent: true),
      if (r.repeat.isNotEmpty) chip('repeat', r.repeatText),
      if (title.isNotEmpty) chip(null, '“${shortText(title, 26)}”'),
    ]);
  }
}

// =============================================================================

enum Mode { link, reminder, todo }

/// Open the save sheet. With [from] (the Today bar's rect) it grows out of the
/// bar and shrinks back into it.
Future<void> openSave(BuildContext context, {String text = '', String folder = '', Mode mode = Mode.link, Rect? from, VoidCallback? onClosed}) async {
  final scope = AppScope.of(context);
  final ll = LL.of(context);
  scope.buzz(0);
  await Navigator.of(context).push(PageRouteBuilder(
    opaque: false,
    barrierDismissible: false,
    transitionDuration: Duration(milliseconds: from != null ? 1 : 460),
    reverseTransitionDuration: Duration(milliseconds: from != null ? 1 : 340),
    pageBuilder: (ctx, a, _) => scope.wrap(Theme(data: Theme.of(context), child: _SaveRoute(text: text, folder: folder, mode: mode, from: from, ll: ll, anim: a))),
  ));
  onClosed?.call();
}

class _SaveRoute extends StatefulWidget {
  const _SaveRoute({required this.text, required this.folder, required this.mode, this.from, required this.ll, required this.anim});
  final String text, folder;
  final Mode mode;
  final Rect? from;
  final LL ll;
  final Animation<double> anim;
  @override
  State<_SaveRoute> createState() => _SaveRouteState();
}

class _SaveRouteState extends State<_SaveRoute> with SingleTickerProviderStateMixin {
  late final AnimationController _m = AnimationController(vsync: this, duration: const Duration(milliseconds: 420), reverseDuration: const Duration(milliseconds: 340));
  final _sheetKey = GlobalKey(), _fieldKey = GlobalKey();
  Rect? _sheet, _field;
  bool _closing = false;

  bool get _morph => widget.from != null;

  @override
  void initState() {
    super.initState();
    if (_morph) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _measure(start: true));
    } else {
      _m.value = 1;
    }
  }

  void _measure({bool start = false}) {
    final sb = _sheetKey.currentContext?.findRenderObject() as RenderBox?;
    final fb = _fieldKey.currentContext?.findRenderObject() as RenderBox?;
    if (sb == null || !sb.attached) return;
    _sheet = sb.localToGlobal(Offset.zero) & sb.size;
    _field = fb != null && fb.attached ? fb.localToGlobal(Offset.zero) & fb.size : null;
    if (start) {
      setState(() {});
      _m.forward(from: 0);
    }
  }

  Future<void> close() async {
    if (_closing) return;
    _closing = true;
    FocusManager.instance.primaryFocus?.unfocus();
    if (_morph) {
      _measure();
      if (_field != null) {
        await _m.reverse();
      } else {
        await _m.animateBack(0, duration: const Duration(milliseconds: 220));
      }
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _m.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ll = LL.of(context);
    final inset = MediaQuery.viewInsetsOf(context).bottom;
    final sheet = SaveBody(
      key: _sheetKey,
      fieldKey: _fieldKey,
      text: widget.text,
      folder: widget.folder,
      mode: widget.mode,
      fromBar: _morph,
      onClose: close,
      fade: _morph ? CurvedAnimation(parent: _m, curve: const Interval(.35, 1, curve: Curves.easeOut)) : null,
    );
    final barrier = _morph ? _m : CurvedAnimation(parent: widget.anim, curve: Curves.easeOut, reverseCurve: Curves.easeIn);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (!did) close();
      },
      child: Stack(children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: close,
            child: FadeTransition(opacity: barrier, child: Container(color: ll.dark ? const Color(0x99000000) : const Color(0x4714203A))),
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: inset,
          child: AnimatedBuilder(
              animation: _m,
              child: sheet,
              builder: (context, child) {
                if (!_morph) {
                  final a = CurvedAnimation(parent: widget.anim, curve: const Cubic(.2, .9, .25, 1), reverseCurve: Curves.easeInCubic);
                  return SlideTransition(position: Tween(begin: const Offset(0, 1), end: Offset.zero).animate(a), child: child);
                }
                if (_sheet == null || _field == null) return Opacity(opacity: 0, child: child);
                if (_m.value >= 1 && !_closing) return child!;
                final tt = Curves.easeOutCubic.transform(_m.value);
                final b = widget.from!, f = _field!, s = _sheet!;
                // Move/scale so the sheet's text field sits exactly on the bar, then grow to the full sheet.
                final dx = (b.left - f.left) * (1 - tt), dy = (b.top - f.top) * (1 - tt);
                final sx = 1 + (b.width / f.width - 1) * (1 - tt), sy = 1 + (b.height / f.height - 1) * (1 - tt);
                final local = f.shift(-s.topLeft);
                final clip = Rect.lerp(local, Offset.zero & s.size, tt)!;
                final r = 20 + (36 - 20) * tt;
                return Transform(
                  transform: Matrix4.identity()
                    ..translateByDouble(dx, dy, 0, 1)
                    ..translateByDouble(local.center.dx, local.center.dy, 0, 1)
                    ..scaleByDouble(sx, sy, 1, 1)
                    ..translateByDouble(-local.center.dx, -local.center.dy, 0, 1),
                  child: ClipPath(clipper: _RRectClip(clip, r), child: child),
                );
              },
            ),
        ),
      ]),
    );
  }
}

class _RRectClip extends CustomClipper<Path> {
  _RRectClip(this.r, this.radius);
  final Rect r;
  final double radius;
  @override
  Path getClip(Size size) => Path()..addRRect(RRect.fromRectAndRadius(r, Radius.circular(radius)));
  @override
  bool shouldReclip(_RRectClip o) => o.r != r || o.radius != radius;
}

// =============================================================================

class SaveBody extends StatefulWidget {
  const SaveBody({super.key, this.fieldKey, this.text = '', this.folder = '', this.mode = Mode.link, this.fromBar = false, required this.onClose, this.fade, this.shared = false, this.onSaved});
  final Key? fieldKey;
  final String text, folder;
  final Mode mode;
  final bool fromBar;
  final Future<void> Function() onClose;
  final Animation<double>? fade;

  /// Opened from another app's Share menu: no mode tabs, quick close.
  final bool shared;
  final Future<void> Function()? onSaved;
  @override
  State<SaveBody> createState() => SaveBodyState();
}

class _Tile {
  const _Tile(this.label, this.sub, this.at);
  final String label, sub;
  final DateTime? Function() at;
}

class SaveBodyState extends State<SaveBody> {
  late Mode _mode = widget.mode;
  final _url = TextEditingController();
  final _title = NLController();
  final _note = TextEditingController();
  final _step = TextEditingController();
  final _urlFocus = FocusNode(), _titleFocus = FocusNode();
  LinkInfo? _info;
  bool _loading = false;
  // Every save lives in a folder; Random when nothing else fits.
  late String _folder = widget.folder.isNotEmpty ? widget.folder : _defaultFolder();
  String _defaultFolder() {
    final fs = AppScope.of(context).store.folders.where((f) => !f.collab).toList();
    if (fs.isEmpty) return 'Random'; // saving into it makes it again
    return fs.firstWhere((f) => f.name.toLowerCase() == 'random', orElse: () => fs.first).name;
  }
  int _tile = 1; // Tonight
  DateTime? _override; // a time the person picked for the chosen tile
  NL? _sayWhen; // a time typed after a pasted link
  List<int> _repeat = [];
  // A time picked for a day that was typed ("15 aug school task"), kept only
  // while the text stays the same.
  TimeOfDay? _nlPick;
  String _nlPickFor = '';

  DateTime? _typedWhen(NL nl, String text) {
    final d = nl.date;
    if (d == null) return null;
    if (_nlPick != null && _nlPickFor == text) return DateTime(d.year, d.month, d.day, _nlPick!.hour, _nlPick!.minute);
    return d;
  }

  Future<bool> _pickTypedTime(NL nl, String text) async {
    final cur = _typedWhen(nl, text) ?? AppStore.now();
    final tm = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(cur));
    if (tm == null || !mounted) return false;
    setState(() {
      _nlPick = tm;
      _nlPickFor = text;
    });
    return true;
  }
  bool _pickDays = false;
  final List<String> _steps = [];
  String? _photo;
  String? _splitMode;
  bool _saving = false;
  /// Share window: Save was tapped and it's stored; the button shows a tick.
  bool _done = false;

  @override
  void initState() {
    super.initState();
    final t = widget.text.trim();
    final u = extractUrl(t);
    if (u != null) {
      _mode = Mode.link;
      _setLink(u);
      final rest = t.replaceAll(u, '').trim();
      if (rest.isNotEmpty) {
        final r = parseNL(rest);
        if (r.found) _sayWhen = r;
        if (!r.found || r.title.isNotEmpty) _note.text = r.found ? r.title : rest;
      }
    } else if (t.isNotEmpty) {
      _mode = Mode.reminder;
      _title.text = t;
    }
    _url.addListener(_onUrl);
    _title.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || widget.shared) return;
      if (_mode == Mode.link && _info == null) _urlFocus.requestFocus();
      if (_mode != Mode.link && _title.text.isEmpty) _titleFocus.requestFocus();
    });
  }

  void _onUrl() {
    final v = _url.text;
    if (_info != null) return;
    final u = extractUrl(v) ?? (RegExp(r'^\s*(www\.)?[\w-]+\.(com|in|be|ly|io|co|org|net|app)\b\S*\s*$').hasMatch(v) ? v.trim() : null);
    if (u != null && (v.endsWith(' ') || v.length - u.length < 2)) {
      _setLink(u);
      return;
    }
    // Typed words, not a link: switch to Reminder and keep typing there.
    if (v.trim().isNotEmpty && v.contains(' ') && extractUrl(v) == null) {
      setState(() {
        _mode = Mode.reminder;
        _title.text = v;
        _title.selection = TextSelection.collapsed(offset: v.length);
        _url.clear();
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _titleFocus.requestFocus());
    }
  }

  void _setLink(String u) {
    final info = parseLink(u);
    if (info == null) return;
    setState(() {
      _info = info;
      _loading = true;
    });
    final st = AppScope.of(context).store;
    if (_folder.isEmpty) _folder = suggestFolder(st, info.folderKind)?.name ?? '';
    fetchTitle(info).then((tt) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        if (tt != null && tt.trim().isNotEmpty) info.title = tt.trim();
      });
    });
  }

  @override
  void dispose() {
    _url.dispose();
    _title.dispose();
    _note.dispose();
    _step.dispose();
    _urlFocus.dispose();
    _titleFocus.dispose();
    super.dispose();
  }

  List<_Tile> _tiles() {
    final n = AppStore.now();
    DateTime at(int dd, int h, [int m = 0]) => DateTime(n.year, n.month, n.day + dd, h, m);
    DateTime tonight(int h, int m) => at(0, h, m).isAfter(n) ? at(0, h, m) : at(1, h, m);
    DateTime weekend() {
      final add = (6 - n.weekday) % 7;
      return DateTime(n.year, n.month, n.day + (add == 0 && n.hour >= 10 ? 7 : add), 10);
    }

    return [
      _Tile('In 1 hour', fmtT(n.add(const Duration(hours: 1))), () => n.add(const Duration(hours: 1))),
      _Tile('Tonight', '9:00 pm', () => tonight(21, 0)),
      _Tile('Tomorrow', '9:00 am', () => at(1, 9)),
      _Tile('Weekend', 'Sat 10 am', weekend),
      const _Tile('Pick', 'Date & time', _none),
      const _Tile('None', 'No reminder', _none),
    ];
  }

  static DateTime? _none() => null;

  /// The time that will be saved, from the tile (or a time the person picked).
  DateTime? _chosen() {
    final tl = _tiles();
    if (_tile >= tl.length) _tile = 0;
    if (tl[_tile].label == 'Pick') return _override;
    final base = tl[_tile].at();
    return _override ?? base;
  }

  Future<void> _pickDate() async {
    final n = AppStore.now();
    final init = _chosen() ?? n.add(const Duration(hours: 1));
    final d = await showDatePicker(context: context, initialDate: init.isBefore(n) ? n : init, firstDate: DateTime(n.year, n.month, n.day), lastDate: DateTime(n.year + 3));
    if (d == null || !mounted) return;
    final tm = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(init));
    if (tm == null || !mounted) return;
    setState(() => _override = DateTime(d.year, d.month, d.day, tm.hour, tm.minute));
  }

  Future<void> _pickTimeOnly() async {
    final cur = _chosen();
    if (cur == null) return _pickDate();
    final tm = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(cur));
    if (tm == null || !mounted) return;
    var d = DateTime(cur.year, cur.month, cur.day, tm.hour, tm.minute);
    if (!d.isAfter(AppStore.now())) d = d.add(const Duration(days: 1));
    setState(() => _override = d);
  }

  Future<void> _pickPhoto() async {
    try {
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1200, imageQuality: 78);
      if (x == null) return;
      if (Plat.keepPhoto != null) {
        final kept = await Plat.keepPhoto!(x.path);
        if (mounted) setState(() => _photo = kept);
        return;
      }
      final dir = await getApplicationDocumentsDirectory();
      final f = await File(x.path).copy('${dir.path}/ll_${DateTime.now().millisecondsSinceEpoch}.jpg');
      if (mounted) setState(() => _photo = f.path);
    } catch (_) {}
  }

  Future<void> _save() async {
    if (_saving) return;
    final s = AppScope.of(context);
    final st = s.store;
    final text = _title.text.trim();
    // Several things, or a time for a saved link: hand over to addFromText.
    if (_mode != Mode.link && _photo == null && text.isNotEmpty) {
      final p = planFor(st, text);
      if (p.link != null || p.split != null) {
        _saving = true;
        await widget.onClose();
        addFromText(s, text, mode: _splitMode, folder: _folder);
        return;
      }
    }
    DateTime? when;
    var repeat = _repeat;
    String title;
    Item it;
    if (_mode == Mode.link) {
      if (_info == null) return;
      when = _sayWhen?.date ?? _chosen();
      if (_sayWhen != null && _sayWhen!.repeat.isNotEmpty) repeat = _sayWhen!.repeat;
      it = newItem(ItemKind.link, _info!.title, folder: _folder, when: when, url: _info!.url, thumb: _info!.image, note: _note.text.trim());
      if (repeat.isNotEmpty) it.repeatDays = repeat;
      title = _info!.title;
    } else {
      if (text.isEmpty) return;
      final r = parseNL(text);
      title = cleanTitle(r.found ? r.title : text);
      if (title.isEmpty) title = text;
      if (r.date != null) {
        // A day with no time: the person picks the time.
        if (!r.timeSet && !(_nlPick != null && _nlPickFor == text)) await _pickTypedTime(r, text);
        if (!mounted) return;
        when = _typedWhen(r, text);
      } else {
        when = _chosen();
      }
      if (_mode == Mode.reminder && when == null) {
        await _pickDate();
        when = _override;
        if (when == null) return;
      }
      if (r.repeat.isNotEmpty) repeat = r.repeat;
      it = newItem(_mode == Mode.todo ? ItemKind.todoList : ItemKind.reminder, title, folder: _folder, when: when, repeat: repeat, note: _note.text.trim());
      if (_mode == Mode.todo) {
        it.tasks = [for (final x in _steps) TodoTask(id: newId(), text: x)];
        if (_step.text.trim().isNotEmpty) it.tasks.add(TodoTask(id: newId(), text: _step.text.trim()));
      }
      if (_photo != null) {
        it.thumbnail = _photo!.startsWith('http') ? _photo! : Uri.file(_photo!).toString();
        it.extra['photo'] = true;
      }
    }
    if (st.folderNamed(_folder) == null) _folder = st.folders.isNotEmpty ? st.folders.first.name : '';
    _saving = true;
    st.addItem(it);
    if (it.kind == ItemKind.link) st.markLinkSaved(it);
    Haptics.medium();
    if (widget.onSaved != null) {
      // Share window: it's saved on the phone already. Show the tick, give
      // the cloud a moment to catch up, then close, never more than ~1.5 s.
      setState(() => _done = true);
      await Future.wait([
        Future<void>.delayed(const Duration(milliseconds: 650)),
        widget.onSaved!().timeout(const Duration(milliseconds: 1500), onTimeout: () {}).catchError((_) {}),
      ]);
    }
    await widget.onClose();
    s.app.gain(5);
    final g = _folder.isEmpty ? null : st.folderNamed(_folder);
    final where = _folder.isEmpty ? 'Saved' : _folder;
    final whenTxt = when == null ? '' : ' · ${fmtDay(when).toLowerCase()} ${fmtT(when)}${it.extra['noAlert'] == true ? ' · no reminder' : ''}';
    s.toast.show(
      it.kind == ItemKind.link ? 'Saved to $where$whenTxt' : '${it.kind == ItemKind.todoList ? 'To-do added' : 'Reminder set'}$whenTxt${g != null && g.collab ? ' · ${g.name} gets it too' : ''}',
      undo: () => st.deleteItem(it.id),
    );
  }

  Widget _stepsWidget(LL ll) => Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < _steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(children: [
                Container(width: 18, height: 18, decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: ll.ink3, width: 1.5))),
                const SizedBox(width: 10),
                Expanded(child: Text(_steps[i], style: t(15, FontWeight.w400, ll.ink))),
                Tap(onTap: () => setState(() => _steps.removeAt(i)), child: Padding(padding: const EdgeInsets.all(4), child: LLIcon('x', size: 14, color: ll.ink3))),
              ]),
            ),
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(color: ll.dark ? ll.surface : Colors.white, borderRadius: BorderRadius.circular(16)),
            child: Row(children: [
              Opacity(opacity: .5, child: LLIcon('plus', size: 16, color: ll.ink)),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _step,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (v) {
                    if (v.trim().isEmpty) return;
                    setState(() => _steps.add(v.trim()));
                    _step.clear();
                  },
                  style: t(15, FontWeight.w400, ll.ink),
                  decoration: InputDecoration.collapsed(hintText: 'Add a step, press enter', hintStyle: t(15, FontWeight.w400, ll.ink3)),
                ),
              ),
            ]),
          ),
        ]),
      );


  @override
  Widget build(BuildContext context) {
    final ll = LL.of(context);
    final st = AppScope.of(context).store;
    final text = _title.text;
    final plan = _mode != Mode.link && text.trim().isNotEmpty ? planFor(st, text) : null;
    final nlFound = plan != null && plan.link == null && plan.split == null && plan.nl.date != null;
    final tiles = _tiles();
    final canSave = _mode == Mode.link ? _info != null : text.trim().isNotEmpty;
    final saveLabel = plan?.link != null
        ? 'Save'
        : plan?.split != null
            ? ((_splitMode ?? plan!.split!.def) == 'list' ? 'Add list' : 'Add ${plan!.split!.parts.length}')
            : switch (_mode) { Mode.link => 'Save', Mode.reminder => 'Set reminder', Mode.todo => 'Add to-do' };
    final group = _folder.isEmpty ? null : st.folderNamed(_folder);

    Widget field() {
      if (_mode == Mode.link) {
        if (_info != null) {
          return Container(
            key: widget.fieldKey,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: ll.dark ? ll.surface : Colors.white, borderRadius: BorderRadius.circular(20)),
            child: Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: _info!.image.isNotEmpty ? Image.network(Plat.image(_info!.image), fit: BoxFit.cover, errorBuilder: (_, _, _) => Container(color: ll.chip)) : Container(color: ll.chip, alignment: Alignment.center, child: Text(_info!.domain[0].toUpperCase(), style: t(20, FontWeight.w600, ll.ink2))),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(_loading ? 'Getting the title…' : _info!.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: t(17, FontWeight.w600, _loading ? ll.ink2 : ll.ink, h: 1.25)),
                  const SizedBox(height: 3),
                  Mono(_info!.domain),
                ]),
              ),
              if (!widget.shared)
                Tap(
                  onTap: () => setState(() {
                    _info = null;
                    _url.clear();
                  }),
                  child: Padding(padding: const EdgeInsets.all(6), child: LLIcon('x', size: 16, color: ll.ink2)),
                ),
            ]),
          );
        }
        return Container(
          key: widget.fieldKey,
          height: 56,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: ll.dark ? ll.surface : Colors.white, borderRadius: BorderRadius.circular(20)),
          child: Row(children: [
            Opacity(opacity: .6, child: LLIcon('link', size: 18, color: ll.ink)),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _url,
                focusNode: _urlFocus,
                keyboardType: TextInputType.url,
                textInputAction: TextInputAction.go,
                onSubmitted: (v) {
                  final u = extractUrl(v) ?? v.trim();
                  if (u.isNotEmpty) _setLink(u);
                },
                style: t(15, FontWeight.w500, ll.ink),
                decoration: InputDecoration.collapsed(hintText: widget.fromBar ? 'Add a link, reminder or to-do' : 'Paste a link', hintStyle: t(15, FontWeight.w500, ll.ink3)),
              ),
            ),
            Tap(
              onTap: () async {
                final d = await Clipboard.getData('text/plain');
                final u = extractUrl(d?.text ?? '');
                if (u != null) {
                  _url.text = u;
                  _setLink(u);
                } else {
                  if (context.mounted) AppScope.of(context).toast.show('No link copied yet');
                }
              },
              child: Container(height: 32, padding: const EdgeInsets.symmetric(horizontal: 12), alignment: Alignment.center, decoration: BoxDecoration(color: ll.chip, borderRadius: BorderRadius.circular(99)), child: Text('Paste', style: t(13, FontWeight.w500, ll.ink))),
            ),
          ]),
        );
      }
      return Container(
        key: widget.fieldKey,
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.fromLTRB(16, 4, 6, 4),
        decoration: BoxDecoration(color: ll.dark ? ll.surface : Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Row(children: [
          Expanded(
            child: TextField(
              controller: _title,
              focusNode: _titleFocus,
              minLines: 1,
              maxLines: 3,
              textCapitalization: TextCapitalization.sentences,
              style: t(15, FontWeight.w500, ll.ink, h: 1.4),
              decoration: InputDecoration.collapsed(
                hintText: _mode == Mode.todo ? 'What needs doing? “school task 15 aug”' : 'Remind me to… “call mom 9pm tomorrow”',
                hintStyle: t(15, FontWeight.w400, ll.ink3),
              ),
            ),
          ),
          Tap(
            onTap: _pickPhoto,
            semanticLabel: _photo == null ? 'Add a photo' : 'Change photo',
            child: Padding(padding: const EdgeInsets.all(10), child: LLIcon('photo', size: 19, color: _photo == null ? ll.ink3 : ll.ink)),
          ),
        ]),
      );
    }

    // One layout and one height for Link, Reminder and To-do. Only the
    // middle scrolls, so switching tabs never makes the sheet jump.
    final mq = MediaQuery.of(context);
    final midH = (mq.size.height - mq.viewInsets.bottom - mq.padding.top - 330).clamp(170.0, 400.0);
    final locked = nlFound || (_mode == Mode.link && _sayWhen != null);
    final when = locked ? (nlFound ? _typedWhen(plan.nl, text) : _sayWhen!.date) : _chosen();
    final typed = locked && nlFound;
    final needTime = typed && !plan.nl.timeSet && !(_nlPick != null && _nlPickFor == text);
    final passed = typed && plan.nl.passed && !(_nlPick != null && _nlPickFor == text);
    final split = plan?.split != null;
    final folders = [for (final f in st.folders) f.name];
    const tileW = 94.0;

    Widget tilesRow() => IgnorePointer(
          ignoring: locked,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: locked ? .35 : 1,
            child: SizedBox(
              height: 58,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: tiles.length,
                separatorBuilder: (_, _) => const SizedBox(width: 6),
                itemBuilder: (_, i) {
                  final sel = _tile == i;
                  final isPick = tiles[i].label == 'Pick';
                  final sub = isPick && sel && _override != null ? '${fmtDay(_override!)} ${fmtT(_override!)}' : sel && _override != null && !isPick ? fmtT(_override!) : tiles[i].sub;
                  return Tap(
                    onTap: () async {
                      Haptics.tick();
                      if (isPick) {
                        setState(() => _tile = i);
                        await _pickDate();
                        return;
                      }
                      setState(() {
                        if (_tile != i) _override = null;
                        _tile = i;
                      });
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: tileW,
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      decoration: BoxDecoration(color: sel ? ll.ink : ll.chip, borderRadius: BorderRadius.circular(16)),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(tiles[i].label, maxLines: 1, overflow: TextOverflow.ellipsis, style: t(13, FontWeight.w600, sel ? ll.onInk : ll.ink)),
                        Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: t(11.5, FontWeight.w400, sel ? ll.onInk.withValues(alpha: .7) : ll.ink3)),
                      ]),
                    ),
                  );
                },
              ),
            ),
          ),
        );

    Widget timeRow(DateTime w) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Tap(
            scale: .98,
            onTap: typed ? () => _pickTypedTime(plan.nl, text) : (locked ? null : _pickTimeOnly),
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.only(left: 14, right: 6, top: 6, bottom: 6),
              decoration: BoxDecoration(color: ll.chip, borderRadius: BorderRadius.circular(16)),
              child: Row(children: [
                LLIcon('clock', size: 17, color: ll.ink3),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(needTime ? fmtDay(w) : '${fmtDay(w)}, ${fmtT(w)}', style: t(15, FontWeight.w500, ll.ink)),
                    if (passed) Text('Today’s time has passed', style: t(12.5, FontWeight.w400, ll.ink3)),
                  ]),
                ),
                if (!locked || typed)
                  Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: needTime ? ll.ink : ll.surface, borderRadius: BorderRadius.circular(99)),
                    child: Text(needTime ? 'Pick time' : 'Change', style: t(13, FontWeight.w500, needTime ? ll.onInk : ll.ink2)),
                  ),
              ]),
            ),
          ),
        );

    Widget repeatRow() {
      final off = when == null;
      return IgnorePointer(
        ignoring: off,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 200),
          opacity: off ? .35 : 1,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            const SheetLabel('Repeat'),
            SizedBox(
              height: 40,
              child: ListView(scrollDirection: Axis.horizontal, children: [
              PillChip(label: 'Once', on: _repeat.isEmpty && !_pickDays, onTap: () => setState(() => [_repeat = [], _pickDays = false])),
              PillChip(label: 'Every day', on: _repeat.length == 7, onTap: () => setState(() => [_repeat = [1, 2, 3, 4, 5, 6, 7], _pickDays = false])),
              PillChip(label: 'Mon–Fri', on: !_pickDays && _repeat.length == 5, onTap: () => setState(() => [_repeat = [1, 2, 3, 4, 5], _pickDays = false])),
              PillChip(label: 'Pick days', on: _pickDays, onTap: () => setState(() => [_pickDays = true, if (_repeat.isEmpty || _repeat.length == 7) _repeat = [AppStore.now().weekday]])),
              ].expand((w) => [w, const SizedBox(width: 8)]).toList()..removeLast()),
            ),
            if (_pickDays)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(children: [
                  for (var i = 1; i <= 7; i++) ...[
                    if (i > 1) const SizedBox(width: 6),
                    Expanded(
                      child: Tap(
                        onTap: () => setState(() {
                          final n = [..._repeat];
                          n.contains(i) ? n.remove(i) : n.add(i);
                          if (n.isNotEmpty) _repeat = n..sort();
                        }),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          height: 40,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: _repeat.contains(i) ? ll.ink : ll.chip),
                          child: Text('MTWTFSS'[i - 1], style: t(13, FontWeight.w600, _repeat.contains(i) ? ll.onInk : ll.ink2)),
                        ),
                      ),
                    ),
                  ],
                ]),
              ),
          ]),
        ),
      );
    }

    final middle = Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (_mode == Mode.todo) _stepsWidget(ll),
      if (plan != null && (split || plan.link != null)) Padding(padding: const EdgeInsets.only(top: 8), child: PlanPreview(plan: plan, mode: _splitMode, onMode: (m) => setState(() => _splitMode = m))),
      if (_photo != null)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Stack(children: [
            ClipRRect(borderRadius: BorderRadius.circular(18), child: Image(image: (_photo!.startsWith('http') ? NetworkImage(_photo!) : FileImage(File(_photo!))) as ImageProvider, height: 120, width: double.infinity, fit: BoxFit.cover)),
            Positioned(top: 8, right: 8, child: RoundBtn(icon: 'x', size: 34, iconSize: 16, onTap: () => setState(() => _photo = null))),
          ]),
        ),
      if (!split) ...[
        const SheetLabel('Bring it back'),
        tilesRow(),
        if (when != null) timeRow(when),
        repeatRow(),
      ],
      const SheetLabel('Folder'),
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final n in folders)
          PillChip(
            label: n,
            icon: st.folderNamed(n)?.collab == true ? 'users' : null,
            on: _folder.toLowerCase() == n.toLowerCase(),
            onTap: () => setState(() => _folder = n),
          ),
        PillChip(
          label: 'New',
          icon: 'plus',
          onTap: () async {
            final f = await newFolderSheet(context);
            if (f != null && mounted) setState(() => _folder = f.name);
          },
        ),
      ]),
      if (group != null && group.collab)
        Padding(padding: const EdgeInsets.fromLTRB(4, 8, 4, 0), child: Text('${group.name} gets it too', style: t(13, FontWeight.w400, ll.ink3))),
      Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: BoxDecoration(color: ll.chip, borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            LLIcon('note', size: 16, color: ll.ink3),
            const SizedBox(width: 10),
            Expanded(child: TextField(controller: _note, style: t(15, FontWeight.w400, ll.ink), decoration: InputDecoration.collapsed(hintText: 'Note', hintStyle: t(15, FontWeight.w400, ll.ink3)))),
          ]),
        ),
      ),
      const SizedBox(height: 8),
    ]);

    final body = Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (!widget.shared)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SegTabs(
            options: const [('link', 'Link'), ('reminder', 'Reminder'), ('todo', 'To-do')],
            value: _mode.name,
            onChanged: (m) => setState(() {
              final carry = _mode == Mode.link ? _url.text : _title.text;
              _mode = Mode.values.byName(m);
              _tile = 1;
              _override = null;
              if (_mode != Mode.link && _title.text.isEmpty && carry.isNotEmpty && extractUrl(carry) == null) _title.text = carry;
            }),
          ),
        ),
      field(),
      SizedBox(height: midH, child: SingleChildScrollView(child: middle)),
      const SizedBox(height: 10),
      Row(children: [
        GhostBtn(label: 'Cancel', onTap: widget.onClose),
        const SizedBox(width: 8),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            switchInCurve: Curves.easeOut,
            child: _done ? const _SavedTick(key: ValueKey('done')) : AccentBtn(key: const ValueKey('save'), label: saveLabel, enabled: canSave, onTap: _save),
          ),
        ),
      ]),
    ]);

    return SheetFrame(child: body);
  }
}

/// The Save button after tapping: a tick springs in with "Saved".
class _SavedTick extends StatelessWidget {
  const _SavedTick({super.key});
  @override
  Widget build(BuildContext context) {
    final ll = LL.of(context);
    return Container(
      height: 52,
      decoration: BoxDecoration(color: ll.blue, borderRadius: BorderRadius.circular(99)),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 520),
        curve: const Cubic(.34, 1.5, .5, 1),
        builder: (_, v, _) => Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          Transform.scale(
            scale: v.clamp(0, 1.4),
            child: Transform.rotate(angle: (1 - v) * -.6, child: LLIcon('check', size: 20, color: ll.onAccent, stroke: 2.6)),
          ),
          const SizedBox(width: 8),
          Opacity(opacity: v.clamp(0, 1), child: Text('Saved', style: t(15, FontWeight.w600, ll.onAccent))),
        ]),
      ),
    );
  }
}

// =============================================================================
// Share window: the small card over Instagram / YouTube. No mode tabs.

class ShareSave extends StatelessWidget {
  const ShareSave({super.key, required this.text, required this.onDone, this.onSaved});
  final String text;
  final VoidCallback onDone;
  final Future<void> Function()? onSaved;
  @override
  Widget build(BuildContext context) => SaveBody(
        text: text,
        shared: extractUrl(text) != null,
        mode: extractUrl(text) != null ? Mode.link : Mode.reminder,
        onClose: () async => onDone(),
        onSaved: onSaved,
      );
}
