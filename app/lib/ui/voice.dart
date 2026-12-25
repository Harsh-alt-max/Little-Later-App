// Tap the mic and talk. Lil keeps listening, through pauses, until you tap
// Add, Cancel or the mic button. Nothing you said is thrown away until you
// close the panel. Tap the words to fix them.
import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../data/nl.dart';
import '../mascot/mascot_svg.dart';
import '../mascot/mascot_view.dart';
import '../services/haptics.dart';
import '../services/plat.dart';
import '../theme/tokens.dart';
import '../data/store.dart';
import 'actions.dart';
import 'draft.dart';
import 'kit.dart';
import 'save.dart' show NLController, PlanPreview;

final _stt = SpeechToText();
bool _sttReady = false;

Future<bool> _initStt() async {
  if (_sttReady) return true;
  try {
    _sttReady = await _stt.initialize(onError: (_) {}, onStatus: (_) {});
  } catch (_) {
    _sttReady = false;
  }
  return _sttReady;
}

/// Opens the voice panel.
Future<void> openVoice(BuildContext context, {String folder = ''}) => showLLSheet(context, (_) => _Voice(folder: folder), scroll: false);

class _Voice extends StatefulWidget {
  const _Voice({this.folder = ''});
  final String folder;
  @override
  State<_Voice> createState() => _VoiceState();
}

/// listening: mic on. paused: mic off, words kept (tap the mic to go on).
enum _Phase { starting, listening, paused, failed }

class _VoiceState extends State<_Voice> with TickerProviderStateMixin {
  final _text = NLController();
  final _focus = FocusNode();
  final _lil = MascotController(base: Mood.listen);
  late final AnimationController _ears = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat(reverse: true);
  _Phase _phase = _Phase.starting;
  bool _editing = false;
  Timer? _quiet;
  String? _mode; // reminders | list
  // Once you change a row by hand, the rows are kept as they are (_pinned);
  // anything you say after that is added below them.
  List<Draft>? _pinned;
  String _pinBase = '';
  String? _listTitle;
  bool _closed = false;

  // The phone's recogniser stops after every pause. We keep what was heard
  // (_acc), and start it again straight away, for as long as the panel is open.
  String _acc = '', _cur = '';
  DateTime _heard = DateTime.now();
  int _session = 0; // results from an older listening session are ignored
  // One restart at a time. Android sends several "finished" signals for one
  // stop (done, notListening, an error); without this each one restarted the
  // mic, which then stopped the new session: the on/off with a beep each time.
  Timer? _restartT;
  bool _fresh = false; // just started: "finished" signals now are echoes
  bool _settled = false; // has run long enough not to count as a quick end
  Timer? _freshT, _settledT;
  int _quickEnds = 0; // sessions in a row that ended almost at once
  bool _deferred = false; // an error came while _fresh: look again after

  /// How long the mic stays on with nothing heard before it pauses itself
  /// (the words stay; tap the mic to go on).
  static const _idleLimit = Duration(seconds: 45);

  String get _lang => AppScope.of(context).store.voiceLang;

  @override
  void initState() {
    super.initState();
    _focus.addListener(() {
      if (_focus.hasFocus) _pause(editing: true);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _resume());
  }

  /// Start (or go on) listening. Whatever is in the box is kept and new words
  /// are added after it.
  Future<void> _resume() async {
    if (_closed) return;
    setState(() {
      _phase = _Phase.starting;
      _editing = false;
    });
    _focus.unfocus();
    final ok = await _initStt();
    if (!mounted || _closed || _phase != _Phase.starting) return;
    if (!ok) {
      setState(() => _phase = _Phase.failed);
      return;
    }
    // Set after initialize(), which replaces them, so a pause always restarts
    // the mic instead of leaving it off.
    _stt.statusListener = (st) {
      if (st == 'done' || st == 'notListening') _sessionEnded();
    };
    _stt.errorListener = (e) {
      final m = e.errorMsg;
      if (m.contains('permission') || m.contains('not-allowed') || m.contains('audio-capture')) {
        _restartT?.cancel();
        if (mounted) setState(() => _phase = _Phase.failed);
        return;
      }
      if (m.contains('language')) {
        // This phone has no voice typing for that language.
        _pause();
        AppScope.of(context).toast.show(_lang == 'hi-IN' ? 'Hindi voice typing isn’t on this phone' : 'Voice typing for this language isn’t on this phone');
        return;
      }
      _sessionEnded(busy: m.contains('busy') || m.contains('client'), error: true);
    };
    _acc = _text.text.trim();
    _cur = '';
    _heard = DateTime.now();
    _lil.setBase(Mood.listen);
    setState(() => _phase = _Phase.listening);
    Haptics.light();
    await _listen();
  }

  Future<void> _listen() async {
    if (!mounted || _closed || _phase != _Phase.listening) return;
    final my = ++_session;
    _fresh = true;
    _settled = false;
    _freshT?.cancel();
    _settledT?.cancel();
    _deferred = false;
    _freshT = Timer(const Duration(milliseconds: 400), () {
      _fresh = false;
      // An error right after starting may be real (not an echo): restart once.
      if (_deferred && my == _session) {
        _deferred = false;
        _sessionEnded(late: true);
      }
    });
    _settledT = Timer(const Duration(milliseconds: 1500), () => _settled = true);
    try {
      await _stt.listen(
        onResult: (r) {
          if (!mounted || _phase != _Phase.listening || my != _session) return;
          final w = r.recognizedWords.trim();
          if (w.isEmpty) return;
          _cur = w;
          if (r.finalResult) {
            _acc = mergeSpeech(_acc, _cur);
            _cur = '';
          }
          _text.text = mergeSpeech(_acc, _cur);
          _heard = DateTime.now();
          _lil.setBase(Mood.listen);
          _lil.play(MascotAct.squish);
          // A pause: Lil looks happy, but keeps listening.
          _quiet?.cancel();
          _quiet = Timer(const Duration(milliseconds: 1800), () {
            if (mounted && _phase == _Phase.listening) _lil.setBase(Mood.happy);
          });
          setState(() {});
        },
        listenOptions: SpeechListenOptions(
          partialResults: true,
          listenMode: ListenMode.dictation,
          cancelOnError: false,
          localeId: kIsWeb ? _lang : _lang.replaceAll('-', '_'),
          pauseFor: const Duration(seconds: 5),
          listenFor: const Duration(seconds: 60),
        ),
      );
    } catch (_) {
      _sessionEnded();
    }
  }

  void _sessionEnded({bool busy = false, bool late = false, bool error = false}) {
    if (!mounted || _closed || _phase != _Phase.listening) return;
    // A late signal from the session before: the mic is already on again.
    if (!busy && !late && _fresh) {
      if (error) _deferred = true;
      return;
    }
    if (_stt.isListening && !busy && !late) return;
    if (_restartT?.isActive ?? false) return;
    // Keep the last words of the session that just ended.
    if (_cur.isNotEmpty) {
      _acc = mergeSpeech(_acc, _cur);
      _cur = '';
      _text.text = _acc;
    }
    if (DateTime.now().difference(_heard) > _idleLimit) {
      _pause();
      return;
    }
    // Listen again, with a short gap. If sessions keep ending at once (the
    // phone is busy or the mic is taken), wait longer each time, and stop
    // trying after a few so it never flickers on and off.
    final quick = !_settled;
    _quickEnds = quick ? _quickEnds + 1 : 0;
    if (_quickEnds >= 5) {
      _quickEnds = 0;
      _pause();
      AppScope.of(context).toast.show('The mic is busy. Tap it to try again');
      return;
    }
    final wait = (busy ? 800 : 250) + (quick ? 300 * _quickEnds : 0);
    final from = _session;
    _restartT = Timer(Duration(milliseconds: wait), () async {
      // Only for the session that ended; a pause or a new start since cancels it.
      if (!mounted || _closed || _phase != _Phase.listening || from != _session) return;
      if (busy || _stt.isListening) await _stt.cancel();
      await _listen();
    });
  }

  /// Mic off. The words stay.
  void _pause({bool editing = false}) {
    _quiet?.cancel();
    _restartT?.cancel();
    final was = _phase;
    if (was == _Phase.listening || was == _Phase.starting) {
      _session++;
      _stt.stop(); // sends "done" at once: not a pause to restart from
      _restartT?.cancel();
      if (_cur.isNotEmpty) {
        _acc = mergeSpeech(_acc, _cur);
        _cur = '';
        _text.text = _acc;
      }
    }
    if (!mounted) return;
    _lil.setBase(Mood.idle);
    setState(() {
      if (was != _Phase.failed) _phase = _Phase.paused;
      _editing = editing;
    });
  }

  void _toggleMic() => _phase == _Phase.listening || _phase == _Phase.starting ? _pause() : _resume();

  ({List<Draft> rows, String listTitle, String mode}) get _auto => draftsFor(AppScope.of(context).store, _text.text);

  List<Draft> _rows(AppStore st) {
    final v = _text.text;
    if (_pinned == null) return draftsFor(st, v).rows;
    final delta = v.startsWith(_pinBase) ? v.substring(_pinBase.length) : '';
    final extra = draftsFor(st, delta).rows;
    // "…phir 7 baje dinner" said later belongs to the same day as the rows above.
    final day = _pinned!.map((d) => d.when).whereType<DateTime>().lastOrNull;
    if (day != null && !mentionsDay(delta)) {
      for (final d in extra) {
        final w = d.when;
        if (w != null && d.repeat.isEmpty) d.when = DateTime(day.year, day.month, day.day, w.hour, w.minute);
      }
    }
    return [..._pinned!, ...extra];
  }

  String get _modeNow => _mode ?? _auto.mode;
  String get _titleNow => _listTitle ?? _auto.listTitle;

  List<Draft> _pin() {
    final st = AppScope.of(context).store;
    final rows = [for (final d in _rows(st)) d.copy()];
    _listTitle ??= _auto.listTitle;
    _mode ??= _auto.mode;
    _pinned = rows;
    _pinBase = _text.text;
    return rows;
  }

  Future<void> _editRow(int i) async {
    _pause();
    final rows = _pin();
    final r = await editDraftSheet(context, draft: rows[i], step: _modeNow == 'list', suggest: reminderTimes(rows)[i]);
    if (!mounted || !r.changed) return;
    setState(() {
      if (r.row == null) {
        rows.removeAt(i);
      } else {
        rows[i] = r.row!;
      }
    });
  }

  void _toggleKind(int i) {
    _pause();
    final rows = _pin();
    if (i < rows.length) setState(() => rows[i].todo = !rows[i].todo);
    Haptics.tick();
  }

  Future<void> _addRow() async {
    _pause();
    final rows = _pin();
    final times = reminderTimes(rows);
    final suggest = times.isEmpty ? defaultReminderTime() : times.last.add(const Duration(hours: 1));
    final r = await editDraftSheet(context, step: _modeNow == 'list' && rows.isNotEmpty, suggest: suggest);
    if (!mounted || r.row == null) return;
    setState(() => rows.add(r.row!));
  }

  Future<void> _renameList() async {
    _pause();
    _pin();
    final v = await renameListSheet(context, _titleNow);
    if (v != null && mounted) setState(() => _listTitle = v);
  }

  void _commit() {
    if (_closed) return;
    final s = AppScope.of(context);
    final v = _text.text.trim();
    final link = _pinned == null && v.isNotEmpty ? planFor(s.store, v).link : null;
    final rows = _rows(s.store);
    if (link == null && rows.isEmpty) return;
    final mode = _modeNow, title = _titleNow;
    _closed = true;
    _session++;
    _stt.stop();
    Navigator.of(context).pop();
    if (link != null) {
      addFromText(s, v, folder: widget.folder);
    } else {
      addDrafts(s, rows, mode: mode, listTitle: title, folder: widget.folder);
    }
    Haptics.medium();
  }

  Future<void> _switchLang() async {
    final st = AppScope.of(context).store;
    st.setVoiceLang(_lang == 'hi-IN' ? 'en-IN' : 'hi-IN');
    final on = _phase == _Phase.listening || _phase == _Phase.starting;
    _pause();
    if (!on) return;
    // Let the old recogniser fully shut down before starting in the new
    // language; starting too soon made the phone answer "busy" in a loop.
    await _stt.cancel();
    for (var i = 0; i < 15 && _stt.isListening; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    }
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (mounted && !_closed) _resume();
  }

  @override
  void dispose() {
    _closed = true;
    _session++;
    _quiet?.cancel();
    _restartT?.cancel();
    _freshT?.cancel();
    _settledT?.cancel();
    _stt.cancel();
    _ears.dispose();
    _lil.dispose();
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ll = LL.of(context);
    final st = AppScope.of(context).store;
    final hi = _lang == 'hi-IN';
    final v = _text.text;
    final link = _pinned == null && v.trim().isNotEmpty ? planFor(st, v).link : null;
    final rows = link == null ? _rows(st) : const <Draft>[];
    final mode = _modeNow;
    final status = switch (_phase) {
      _Phase.starting => 'Getting the mic ready…',
      _Phase.listening => v.isEmpty ? 'Take your time. I keep listening until you tap Add.' : 'Still listening. Pause as long as you like, then tap Add.',
      _Phase.paused =>
        _editing
            ? 'Fix the words, then tap Add. Tap the mic to say more.'
            : v.isEmpty
            ? 'Mic paused. Tap the mic to talk.'
            : 'Mic paused. Tap the mic to say more, or tap Add.',
      _Phase.failed when Plat.web => 'Tap above and use the mic on your keyboard.',
      _Phase.failed => 'The mic isn’t available. Type above, or add them with +.',
    };
    final addLabel = link != null
        ? 'Set time'
        : mode == 'list'
        ? 'Add list'
        : rows.length > 1
        ? 'Add ${rows.length}'
        : 'Add';
    final canAdd = link != null || rows.isNotEmpty;
    final editing = _editing || _phase == _Phase.failed;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            // What you're speaking for, choosable while the mic is on.
            SizedBox(
              width: 210,
              child: SegTabs(options: const [('reminders', 'Reminders'), ('list', 'To-do list')], value: _modeNow, onChanged: (m) => setState(() => _mode = m), height: 36),
            ),
            const Spacer(),
            Tap(
              onTap: _switchLang,
              child: Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(color: ll.chip, borderRadius: BorderRadius.circular(99)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(hi ? 'हि' : 'EN', style: t(13, FontWeight.w600, ll.ink)),
                    const SizedBox(width: 6),
                    Text(hi ? 'Hindi' : 'English', style: t(11, FontWeight.w500, ll.ink2)),
                  ],
                ),
              ),
            ),
          ],
        ),
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  height: rows.length > 1 ? 96 : 130,
                  child: Center(
                    child: AnimatedBuilder(
                      animation: _ears,
                      builder: (_, c) => Transform.scale(scale: _phase == _Phase.listening ? 1 + .03 * _ears.value : 1, child: c),
                      child: SizedBox(
                        width: rows.length > 1 ? 90 : 124,
                        height: rows.length > 1 ? 90 : 124,
                        child: MascotView(stage: 3, controller: _lil, outfit: st.outfitNow),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                GestureDetector(
                  onTap: () {
                    _pause(editing: true);
                    _focus.requestFocus();
                  },
                  child: editing
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(color: ll.chip, borderRadius: BorderRadius.circular(18)),
                          child: TextField(
                            controller: _text,
                            focusNode: _focus,
                            autofocus: _editing,
                            minLines: 1,
                            maxLines: 4,
                            textAlign: TextAlign.center,
                            textInputAction: TextInputAction.done,
                            onChanged: (_) => setState(() {
                              // Changed the words above the rows: start the rows again from the words.
                              if (_pinned != null && !_text.text.startsWith(_pinBase)) _pinned = null;
                            }),
                            onSubmitted: (_) => _commit(),
                            style: t(20, FontWeight.w600, ll.ink, h: 1.35),
                            decoration: InputDecoration.collapsed(hintText: hi ? 'kal 12 baje doodh lana hai' : 'call mom 9pm tomorrow', hintStyle: t(20, FontWeight.w500, ll.ink3)),
                          ),
                        )
                      : Container(
                          constraints: const BoxConstraints(minHeight: 60),
                          alignment: Alignment.center,
                          child: v.isEmpty
                              ? Text(
                                  _phase == _Phase.listening || _phase == _Phase.starting ? (hi ? 'बोलिए… जैसे “kal 12 baje doodh lana hai”' : 'I’m listening… try “call mom 9pm tomorrow”') : 'Tap the mic to talk',
                                  textAlign: TextAlign.center,
                                  style: t(17, FontWeight.w500, ll.ink3),
                                )
                              : Text.rich(
                                  TextSpan(
                                    children: [
                                      _text.buildTextSpan(context: context, style: t(22, FontWeight.w600, ll.ink, ls: -.015, h: 1.35), withComposing: false),
                                      WidgetSpan(
                                        alignment: PlaceholderAlignment.middle,
                                        child: Padding(
                                          padding: const EdgeInsets.only(left: 6),
                                          child: Opacity(opacity: .7, child: IconTile('edit', size: 26, radius: 13)),
                                        ),
                                      ),
                                    ],
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                        ),
                ),
                if (link != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: PlanPreview(plan: planFor(st, v), mode: null, onMode: (_) {}, center: true),
                  )
                else if (rows.isNotEmpty || _phase != _Phase.listening && _phase != _Phase.starting)
                  Padding(
                    padding: const EdgeInsets.only(top: 10),
                    child: DraftList(rows: rows, mode: mode, listTitle: _titleNow, onMode: (m) => setState(() => _mode = m), onEdit: _editRow, onAdd: _addRow, onRename: _renameList, onKind: _toggleKind, showMode: false),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(status, textAlign: TextAlign.center, style: t(13, FontWeight.w400, ll.ink2)),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            GhostBtn(label: 'Cancel', onTap: () => Navigator.of(context).pop()),
            const SizedBox(width: 8),
            if (_phase != _Phase.failed) ...[
              AnimatedBuilder(
                animation: _ears,
                builder: (_, _) {
                  final on = _phase == _Phase.listening;
                  return Container(
                    decoration: on
                        ? BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: ll.blue.withValues(alpha: .25 + .2 * _ears.value),
                                blurRadius: 6 + 8 * _ears.value,
                              ),
                            ],
                          )
                        : null,
                    child: RoundBtn(icon: on ? 'pause' : 'mic', label: on ? 'Pause the mic' : 'Talk', size: 52, iconSize: 22, bg: on ? ll.blue : null, fg: on ? ll.onAccent : null, onTap: _toggleMic),
                  );
                },
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: KeyedSubtree(key: const ValueKey('voice-add'), child: AccentBtn(label: addLabel, enabled: canAdd, onTap: _commit)),
            ),
          ],
        ),
      ],
    );
  }
}

/// Listen once for a time ("Sunday morning", "kal raat 9 baje"). Returns the words.
Future<String?> listenOnce(BuildContext context) async {
  final st = AppScope.of(context).store;
  if (!await _initStt()) return null;
  final c = Completer<String?>();
  var said = '';
  Timer? done;
  void finish() {
    if (c.isCompleted) return;
    _stt.stop();
    c.complete(said.trim().isEmpty ? null : said);
  }

  await _stt.listen(
    onResult: (r) {
      said = r.recognizedWords;
      done?.cancel();
      done = Timer(const Duration(milliseconds: 1200), finish);
      if (r.finalResult) finish();
    },
    listenOptions: SpeechListenOptions(partialResults: true, localeId: st.voiceLang.replaceAll('-', '_'), pauseFor: const Duration(seconds: 3), listenFor: const Duration(seconds: 12), cancelOnError: true),
  );
  _stt.statusListener = (s) {
    if (s == 'done' || s == 'notListening') finish();
  };
  Timer(const Duration(seconds: 14), finish);
  return c.future;
}

/// Quick check used by the save sheet: does this text contain a time?
bool hasTime(String s) => parseNL(s).found;
