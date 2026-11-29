// Today: greeting sentence, the save bar, the big card (links first), then
// Saved for later, To-do lists, and a quiet list of reminders.
import 'package:material_ui/material_ui.dart';

import '../data/models.dart';
import '../data/store.dart';
import '../mascot/mascot_svg.dart';
import '../services/haptics.dart';
import '../theme/tokens.dart';
import '../widgets/eyes_refresh.dart';
import 'items.dart';
import 'kit.dart';
import 'save.dart';

const _rank = {ItemKind.link: 0, ItemKind.todoList: 1, ItemKind.reminder: 2};

/// Today's own things (group reminders stay inside groups), links first.
List<Item> personalQueue(AppStore st) {
  final q = st.todayQueue.where((i) => groupOf(st, i) == null && i.extra['msg'] != true).toList();
  q.sort((a, b) {
    final r = _rank[a.kind]!.compareTo(_rank[b.kind]!);
    return r != 0 ? r : a.whenTs.compareTo(b.whenTs);
  });
  return q;
}

class TodayView extends StatefulWidget {
  const TodayView({super.key, required this.scroll});
  final ScrollController scroll;
  @override
  State<TodayView> createState() => _TodayViewState();
}

class _TodayViewState extends State<TodayView> {
  final _barKey = GlobalKey();
  final bool _barHidden = false;

  Future<void> _openBar() async {
    // The sheet rises from the bottom over a soft scrim (smoother than morphing).
    await openSave(context);
  }

  String _greeting() {
    final h = AppStore.now().hour;
    return h < 5
        ? 'Up late'
        : h < 12
        ? 'Good morning'
        : h < 17
        ? 'Good afternoon'
        : 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final ll = LL.of(context);
    final s = AppScope.of(context);
    final st = s.store;
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) {
        final q = personalQueue(st);
        final hero = q.isEmpty ? null : q.first;
        final links = q.where((i) => i.kind == ItemKind.link).length, tds = q.where((i) => i.kind == ItemKind.todoList).length, rem = q.where((i) => i.kind == ItemKind.reminder).length;
        final name = st.userName.isEmpty ? '' : ', ${st.userName.split(' ').first}';
        final parts = <(int, String, String)>[if (links > 0) (links, 'link', 'links'), if (tds > 0) (tds, 'to-do', 'to-dos'), if (rem > 0) (rem, 'reminder', 'reminders')];
        final what = StringBuffer();
        for (var i = 0; i < parts.length; i++) {
          if (i > 0) what.write(i == parts.length - 1 ? ' and ' : ', ');
          what.write('${parts[i].$1} ${parts[i].$1 == 1 ? parts[i].$2 : parts[i].$3}');
        }
        final headA = q.isEmpty ? 'All clear' : q.length == 1 ? '1 thing' : '${q.length} things';
        final headB = q.isEmpty ? 'for today' : 'waiting';

        final mine = st.items.where((i) => !i.isDone && groupOf(st, i) == null && i != hero && i.extra['msg'] != true).toList();
        int byWhen(Item a, Item b) => (a.whenTs == 0 ? 1 : 0).compareTo(b.whenTs == 0 ? 1 : 0) != 0 ? (a.whenTs == 0 ? 1 : 0).compareTo(b.whenTs == 0 ? 1 : 0) : a.whenTs.compareTo(b.whenTs);
        final saved = mine.where((i) => i.kind == ItemKind.link).toList()..sort(byWhen);
        final todos = mine.where((i) => i.kind == ItemKind.todoList).toList()..sort(byWhen);
        final rems = mine.where((i) => i.kind == ItemKind.reminder && i.whenTs > 0).toList()..sort(byWhen);
        final top = MediaQuery.paddingOf(context).top;

        return Stack(
          children: [
            EyesRefresh(
              onRefresh: s.app.refresh,
              child: ListView(
                controller: widget.scroll,
                physics: const AlwaysScrollableScrollPhysics(parent: ClampingScrollPhysics()),
                padding: EdgeInsets.fromLTRB(0, top + 14, 0, 150),
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Row(
                      children: [
                        // The logo opens Lil's journey.
                        Tap(onTap: () => s.app.openLil(), semanticLabel: '${st.mascotName}’s journey', child: const MarkLogo(size: 44)),
                        const Spacer(),
                        Tap(
                          onTap: () => s.app.openLil(streak: true),
                          semanticLabel: '${st.streak} day streak',
                          child: Container(
                            height: 38,
                            padding: const EdgeInsets.only(left: 11, right: 14),
                            decoration: BoxDecoration(color: ll.surface, borderRadius: BorderRadius.circular(99), border: Border.all(color: ll.line)),
                            child: Row(
                              children: [
                                LLIcon('flame', size: 16, color: ll.ember, stroke: 2.2),
                                const SizedBox(width: 6),
                                Text('${st.streak}', style: t(14, FontWeight.w600, ll.ink)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                    child: Text('${_greeting()}$name', style: t(15, FontWeight.w400, ll.ink2)),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 4, 24, 0),
                    child: Text.rich(TextSpan(children: [
                      TextSpan(text: '$headA ', style: t(36, FontWeight.w600, ll.ink, ls: -.04, h: 1.08)),
                      TextSpan(text: headB, style: t(36, FontWeight.w600, ll.ink3, ls: -.04, h: 1.08)),
                    ])),
                  ),
                  if (what.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 6, 24, 0),
                      child: Text(what.toString(), style: t(13.5, FontWeight.w400, ll.ink3)),
                    ),
                  // The save bar: tap and it grows into the save sheet.
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
                    child: Opacity(
                      opacity: _barHidden ? 0 : 1,
                      child: Container(
                        key: _barKey,
                        height: 56,
                        padding: const EdgeInsets.only(left: 16, right: 6),
                        decoration: BoxDecoration(
                          color: ll.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: ll.line),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTap: _openBar,
                                child: SizedBox(
                                  height: 56,
                                  child: Row(
                                    children: [
                                      LLIcon('link', size: 18, color: ll.ink3),
                                      const SizedBox(width: 11),
                                      Expanded(child: Text('Paste a link or type a reminder', maxLines: 1, overflow: TextOverflow.ellipsis, style: t(15, FontWeight.w400, ll.ink3))),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Tap(
                              onTap: () => openSave(context, mode: Mode.reminder),
                              semanticLabel: 'Save a photo',
                              child: Padding(
                                padding: const EdgeInsets.all(11),
                                child: LLIcon('photo', size: 19, color: ll.ink3),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 420),
                    switchInCurve: Motion.smooth,
                    // The next card rises from behind the one that left.
                    transitionBuilder: (c, a) => FadeTransition(
                      opacity: CurvedAnimation(parent: a, curve: const Interval(0, .6)),
                      child: ScaleTransition(
                        scale: Tween(begin: .92, end: 1.0).animate(CurvedAnimation(parent: a, curve: const Cubic(.3, 1.3, .5, 1))),
                        child: SlideTransition(
                          position: Tween(begin: const Offset(0, .05), end: Offset.zero).animate(a),
                          child: c,
                        ),
                      ),
                    ),
                    child: hero == null
                        ? Padding(
                            key: const ValueKey('empty'),
                            padding: const EdgeInsets.symmetric(vertical: 20),
                            child: Column(
                              children: [
                                const Lil(size: 110, mood: Mood.sleep),
                                const SizedBox(height: 8),
                                Text('Nothing left for today. ${st.mascotName} is proud of you.', textAlign: TextAlign.center, style: t(15, FontWeight.w400, ll.ink2)),
                              ],
                            ),
                          )
                        : _Focus(key: ValueKey(hero.id), item: hero, next: q.length > 1 ? q[1] : null),
                  ),
                  if (saved.isNotEmpty) ...[
                    _Head('Saved for later', action: 'See all', onAction: () => s.goTab(1)),
                    SizedBox(
                      height: 190,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: saved.length.clamp(0, 10),
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (_, i) => _LinkCard(item: saved[i]),
                      ),
                    ),
                  ],
                  if (todos.isNotEmpty) ...[
                    const _Head('To-do lists'),
                    Surface(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      child: Column(
                        children: [
                          for (var i = 0; i < todos.length; i++) ...[if (i > 0) Divider(height: 1, thickness: 1, indent: 78, color: ll.line), ItemRow(item: todos[i])],
                        ],
                      ),
                    ),
                  ],
                  if (rems.isNotEmpty) ...[
                    const _Head('Reminders', right: 'They’ll ping you'),
                    Surface(
                      margin: const EdgeInsets.symmetric(horizontal: 16),
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Column(
                        children: [
                          for (var i = 0; i < rems.length && i < 6; i++) ...[
                            if (i > 0) Divider(height: 1, thickness: 1, indent: 16, endIndent: 16, color: ll.line),
                            Tap(
                              scale: .98,
                              onTap: () => openDetail(context, rems[i]),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                                child: Row(
                                  children: [
                                    SizedBox(width: 70, child: Text(fmtT(DateTime.fromMillisecondsSinceEpoch(rems[i].whenTs)), style: t(13, FontWeight.w600, ll.ink))),
                                    Expanded(
                                      child: Text(rems[i].title, maxLines: 1, overflow: TextOverflow.ellipsis, style: t(15, FontWeight.w500, ll.ink)),
                                    ),
                                    Text('${fmtDay(DateTime.fromMillisecondsSinceEpoch(rems[i].whenTs))}${rems[i].repeats ? ' · ${repeatLabel(rems[i].repeatDays)}' : ''}', style: t(13, FontWeight.w400, ll.ink2)),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _Head extends StatelessWidget {
  const _Head(this.title, {this.action, this.onAction, this.right});
  final String title;
  final String? action, right;
  final VoidCallback? onAction;
  @override
  Widget build(BuildContext context) {
    final ll = LL.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 30, 22, 12),
      child: Row(
        children: [
          Text(title, style: t(13.5, FontWeight.w500, ll.ink2)),
          const Spacer(),
          if (action != null)
            Tap(
              onTap: onAction,
              child: Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Text(action!, style: t(13.5, FontWeight.w400, ll.ink3))),
            ),
          if (right != null) Text(right!, style: t(13.5, FontWeight.w400, ll.ink3)),
        ],
      ),
    );
  }
}

class _LinkCard extends StatelessWidget {
  const _LinkCard({required this.item});
  final Item item;
  @override
  Widget build(BuildContext context) {
    final ll = LL.of(context);
    final s = AppScope.of(context);
    final due = isDueToday(item);
    return Tap(
      onTap: () => openUrl(s, item),
      child: GestureDetector(
        onLongPress: () => openDetail(context, item),
        child: SizedBox(
          width: 150,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Cover2(item: item, width: 150, height: 106, radius: 18),
              const SizedBox(height: 8),
              Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: t(15, FontWeight.w600, ll.ink, h: 1.25)),
              const SizedBox(height: 3),
              Text(item.whenTs > 0 ? whenLabel(item) : item.domain, maxLines: 1, overflow: TextOverflow.ellipsis, style: t(13, FontWeight.w400, due ? ll.blueInk : ll.ink2)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The big card: swipe right for Done, left for Later.
class _Focus extends StatefulWidget {
  const _Focus({super.key, required this.item, this.next});
  final Item item;
  final Item? next;
  @override
  State<_Focus> createState() => _FocusState();
}

class _FocusState extends State<_Focus> with TickerProviderStateMixin {
  double _dx = 0;
  late final AnimationController _back = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
  // Done / Later: the card leaves the screen, then the next one rises.
  late final AnimationController _fly = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
  double _from = 0, _flyFrom = 0, _flyTo = 0;
  double _lift = 0; // Done lifts the card a little as it goes

  @override
  void initState() {
    super.initState();
    _back.addListener(() => setState(() => _dx = _from * (1 - Curves.easeOutBack.transform(_back.value))));
    _fly.addListener(() {
      final v = Curves.easeInCubic.transform(_fly.value);
      setState(() {
        _dx = _flyFrom + (_flyTo - _flyFrom) * v;
        _lift = _flyTo > 0 ? -40 * v : 0;
      });
    });
  }

  void _flyOut(bool done) {
    if (_fly.isAnimating) return;
    final w = MediaQuery.sizeOf(context).width;
    _flyFrom = _dx;
    _flyTo = done ? w * 1.3 : -w * 1.3;
    if (done) Haptics.medium();
    _fly.forward(from: 0).then((_) {
      if (!mounted) return;
      final s = AppScope.of(context);
      done ? markDone(s, widget.item) : markLater(s, widget.item);
    });
  }

  @override
  void dispose() {
    _back.dispose();
    _fly.dispose();
    super.dispose();
  }

  void _end(DragEndDetails d) {
    final w = MediaQuery.sizeOf(context).width;
    if (_dx > w * .3 || d.primaryVelocity! > 900) {
      _flyOut(true);
    } else if (_dx < -w * .3 || d.primaryVelocity! < -900) {
      _flyOut(false);
    } else {
      _from = _dx;
      _back.forward(from: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ll = LL.of(context);
    final s = AppScope.of(context);
    final it = widget.item;
    final link = it.kind == ItemKind.link;
    final d = DateTime.fromMillisecondsSinceEpoch(it.whenTs);
    final tm = fmtT(d).split(' ');
    final meta = [if (it.folder.isNotEmpty) it.folder, if (link) it.domain, if (it.repeats) repeatLabel(it.repeatDays)].join(' · ');
    final w = MediaQuery.sizeOf(context).width;
    final p = (_dx / (w * .3)).clamp(-1.0, 1.0);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          GestureDetector(
            onHorizontalDragUpdate: (u) => setState(() => _dx += u.delta.dx),
            onHorizontalDragEnd: _end,
            onTap: () => openDetail(context, it),
            child: Transform.translate(
              offset: Offset(_dx, _lift),
              child: Transform.rotate(
                angle: _dx / w * .16,
                child: Stack(
                  children: [
                    Surface(
                      radius: 30,
                      padding: const EdgeInsets.all(8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (link || it.thumbnail.isNotEmpty)
                            Stack(
                              children: [
                                Cover2(item: it, height: 180, radius: 22),
                                if (link)
                                  Positioned(
                                    left: 12,
                                    bottom: 12,
                                    child: Tap(
                                      onTap: () => openUrl(s, it),
                                      child: Container(
                                        height: 30,
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .45), borderRadius: BorderRadius.circular(99)),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const LLIcon('play', size: 12, color: Colors.white, stroke: 2.6),
                                            const SizedBox(width: 6),
                                            Text('Open', style: t(13, FontWeight.w600, Colors.white)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            )
                          else
                            Container(
                              height: 120,
                              decoration: BoxDecoration(color: ll.chip, borderRadius: BorderRadius.circular(22)),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Opacity(opacity: .7, child: LLIcon(it.kind == ItemKind.todoList ? 'todo' : 'bell', size: 14, color: ll.ink)),
                                      const SizedBox(width: 6),
                                      Text(it.kind == ItemKind.todoList ? 'To-do' : 'Reminder', style: t(13, FontWeight.w600, ll.ink2)),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.baseline,
                                    textBaseline: TextBaseline.alphabetic,
                                    children: [
                                      Text(tm.first, style: t(44, FontWeight.w600, ll.ink, ls: -.04, h: 1)),
                                      const SizedBox(width: 4),
                                      Text(tm.last, style: t(17, FontWeight.w500, ll.ink2)),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(10, 14, 10, 6),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Mono(meta.isEmpty ? fmtDay(d) : meta),
                                const SizedBox(height: 4),
                                Text(it.title, maxLines: 3, overflow: TextOverflow.ellipsis, style: t(22, FontWeight.w600, ll.ink, ls: -.02, h: 1.25)),
                                if (it.note.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(it.note, maxLines: 2, overflow: TextOverflow.ellipsis, style: t(15, FontWeight.w400, ll.ink2)),
                                  ),
                                if (it.tasks.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: StepsList(item: it, max: 5),
                                  ),
                                const SizedBox(height: 14),
                                // Later · Open · Done
                                Row(
                                  children: [
                                    Expanded(child: GhostBtn(label: 'Later', onTap: () => _flyOut(false))),
                                    if (link) ...[const SizedBox(width: 8), RoundBtn(icon: 'ext', size: 52, label: 'Open', bg: ll.chip, onTap: () => openUrl(s, it))],
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Builder(
                                        builder: (bc) => InkBtn(
                                          label: 'Done',
                                          onTap: () => _flyOut(true),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (p.abs() > .05)
                      Positioned(
                        top: 18,
                        left: p > 0 ? 18 : null,
                        right: p < 0 ? 18 : null,
                        child: Opacity(
                          opacity: p.abs(),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(color: p > 0 ? ll.blue : ll.ink, borderRadius: BorderRadius.circular(99)),
                            child: Text(p > 0 ? 'Done' : 'Later', style: t(15, FontWeight.w600, p > 0 ? ll.onAccent : ll.onInk)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          if (widget.next != null)
            // Hidden while the card flies off, so two "Next" rows never stack.
            Opacity(
              opacity: (1 - _fly.value * 3).clamp(0.0, 1.0),
              child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              decoration: BoxDecoration(
                color: ll.dark ? ll.surface2 : ll.surface2,
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
              ),
              child: Row(
                children: [
                  Text('Next', style: t(13, FontWeight.w400, ll.ink2)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(widget.next!.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: t(13, FontWeight.w600, ll.ink)),
                  ),
                  Text(fmtT(DateTime.fromMillisecondsSinceEpoch(widget.next!.whenTs)), style: t(13, FontWeight.w400, ll.ink2)),
                ],
              ),
            ),
            )
        ],
      ),
    );
  }
}

/// Lil's daily hello (streak counted when you open the app).
void haptic() => Haptics.light();
