// Bottom dock: a glass bar with 4 tabs, the + button, and the mic above it.
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../theme/tokens.dart';
import 'kit.dart';

class Dock2 extends StatelessWidget {
  const Dock2({super.key, required this.index, required this.onTab, required this.onPlus, required this.onMic, this.plusOpen = false, this.showMic = true});
  final int index;
  final ValueChanged<int> onTab;
  final VoidCallback onPlus, onMic;
  final bool plusOpen, showMic;

  static const tabs = [('home', 'Today'), ('saved', 'Saved'), ('folder', 'Folders'), ('user', 'Profile')];

  @override
  Widget build(BuildContext context) {
    final ll = LL.of(context);
    final inset = MediaQuery.paddingOf(context).bottom;
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 130 + inset,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: const [0, .7], colors: [ll.bg.withValues(alpha: 0), ll.bg]),
                ),
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 22 + inset),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // Mic: tap and speak.
                if (showMic)
                  Padding(
                    padding: const EdgeInsets.only(right: 8, bottom: 12),
                    child: Tap(
                      onTap: onMic,
                      semanticLabel: 'Speak a reminder',
                      child: ClipOval(
                        child: BackdropFilter(
                          filter: ui.ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                          child: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: ll.glass,
                              border: Border.all(color: ll.line),
                            ),
                            alignment: Alignment.center,
                            child: LLIcon('mic', size: 20, color: ll.ink),
                          ),
                        ),
                      ),
                    ),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(99),
                        child: BackdropFilter(
                          filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
                          child: Container(
                            height: 64,
                            padding: const EdgeInsets.all(5),
                            decoration: BoxDecoration(
                              color: ll.glass,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: ll.line),
                            ),
                            child: LayoutBuilder(
                              builder: (context, c) {
                                final w = c.maxWidth / 4;
                                final d = c.maxHeight; // a true circle that fits the bar
                                return Stack(
                                  children: [
                                    AnimatedPositioned(
                                      duration: const Duration(milliseconds: 450),
                                      curve: Motion.spring,
                                      left: w * index + (w - d) / 2,
                                      top: 0,
                                      child: Container(
                                        width: d,
                                        height: d,
                                        decoration: BoxDecoration(shape: BoxShape.circle, color: ll.ink),
                                      ),
                                    ),
                                    Row(
                                      children: [
                                        for (var i = 0; i < 4; i++)
                                          Expanded(
                                            child: Tap(
                                              scale: .88,
                                              onTap: () => onTab(i),
                                              semanticLabel: tabs[i].$2,
                                              child: SizedBox(
                                                height: d,
                                                child: Center(
                                                  child: TweenAnimationBuilder<Color?>(
                                                    tween: ColorTween(end: i == index ? ll.onInk : ll.ink2),
                                                    duration: const Duration(milliseconds: 250),
                                                    builder: (_, col, _) => LLIcon(tabs[i].$1, size: 21, color: col),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Tap(
                      scale: .88,
                      onTap: onPlus,
                      semanticLabel: 'Save something',
                      child: Container(
                        width: 64,
                        height: 64,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: ll.blue),
                        child: AnimatedRotation(
                          turns: plusOpen ? 135 / 360 : 0,
                          duration: const Duration(milliseconds: 450),
                          curve: Motion.spring,
                          child: LLIcon('plus', size: 26, color: ll.onAccent, stroke: 2.4),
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
    );
  }
}

/// Sky dock: two round buttons, the mic and the 4-square menu. The menu
/// morphs open into Saved / Folders / Profile tiles and a Notifications row.
class MenuDock extends StatefulWidget {
  const MenuDock({
    super.key,
    required this.index,
    required this.onTab,
    required this.onMic,
    required this.onNotes,
    this.unread = 0,
    this.savedCount = 0,
    this.folderCount = 0,
    this.name = '',
  });
  final int index;
  final ValueChanged<int> onTab;
  final VoidCallback onMic, onNotes;
  final int unread, savedCount, folderCount;
  final String name;

  @override
  State<MenuDock> createState() => _MenuDockState();
}

class _MenuDockState extends State<MenuDock> {
  bool _open = false;
  static const _morph = Cubic(.3, 1.25, .4, 1);

  void _set(bool v) => setState(() => _open = v);

  @override
  Widget build(BuildContext context) {
    final ll = LL.of(context);
    final inset = MediaQuery.paddingOf(context).bottom;
    final w = MediaQuery.sizeOf(context).width;
    final openW = (w - 28).clamp(0.0, 362.0);
    final inner = openW - 24;
    Widget tile(int i, String icon, String label, String sub) {
      final on = widget.index == i;
      return Expanded(
        child: Tap(
          scale: .95,
          semanticLabel: label,
          onTap: () {
            _set(false);
            widget.onTab(on ? 0 : i);
          },
          child: Container(
            height: 112,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: on ? ll.ink : ll.chip,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                LLIcon(icon, size: 22, color: on ? ll.onInk : ll.ink),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(label, style: t(15, FontWeight.w600, on ? ll.onInk : ll.ink)),
                  const SizedBox(height: 1),
                  Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: t(12, FontWeight.w400, on ? ll.onInk.withValues(alpha: .6) : ll.ink3)),
                ]),
              ],
            ),
          ),
        ),
      );
    }

    return Positioned.fill(
      child: Stack(
        children: [
          // Fade so content never sits hard against the buttons.
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 120 + inset,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, stops: const [0, .7], colors: [ll.bg.withValues(alpha: 0), ll.bg]),
                ),
              ),
            ),
          ),
          // Scrim while the menu is open: the blur strength and the tint grow
          // together (no opacity layer over the blur, which made it stutter).
          Positioned.fill(
            child: IgnorePointer(
              ignoring: !_open,
              child: GestureDetector(
                onTap: () => _set(false),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: _open ? 1 : 0),
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) {
                    if (v <= .001) return const SizedBox.expand();
                    final tint = ll.dark ? Color.fromRGBO(0, 0, 0, .45 * v) : Color.fromRGBO(20, 32, 58, .16 * v);
                    return ClipRect(
                      child: BackdropFilter(
                        filter: ui.ImageFilter.blur(sigmaX: 10 * v, sigmaY: 10 * v),
                        child: ColoredBox(color: tint, child: const SizedBox.expand()),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 26 + inset,
            child: Center(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 550),
                curve: _morph,
                width: _open ? openW : 146,
                height: _open ? 262 : 76,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: ll.surface,
                  borderRadius: BorderRadius.circular(_open ? 34 : 38),
                  border: Border.all(color: ll.line),
                  boxShadow: [BoxShadow(color: ll.dark ? const Color(0x99000000) : const Color(0x2E14203A), blurRadius: 40, offset: const Offset(0, 18), spreadRadius: -16)],
                ),
                child: Stack(
                  children: [
                    Positioned(
                      left: 12,
                      top: 12,
                      child: IgnorePointer(
                        ignoring: !_open,
                        child: AnimatedOpacity(
                          opacity: _open ? 1 : 0,
                          duration: Duration(milliseconds: _open ? 320 : 120),
                          curve: _open ? const Interval(.35, 1) : Curves.linear,
                          child: SizedBox(
                            width: inner,
                            child: Column(
                              children: [
                                Row(children: [
                                  tile(1, 'saved', 'Saved', '${widget.savedCount} things'),
                                  const SizedBox(width: 8),
                                  tile(2, 'folder', 'Folders', '${widget.folderCount} folders'),
                                  const SizedBox(width: 8),
                                  tile(3, 'user', 'Profile', widget.name.isEmpty ? 'You' : widget.name),
                                ]),
                                const SizedBox(height: 8),
                                Tap(
                                  scale: .98,
                                  semanticLabel: 'Notifications',
                                  onTap: () {
                                    _set(false);
                                    widget.onNotes();
                                  },
                                  child: Container(
                                    height: 50,
                                    padding: const EdgeInsets.symmetric(horizontal: 14),
                                    decoration: BoxDecoration(color: ll.chip, borderRadius: BorderRadius.circular(18)),
                                    child: Row(children: [
                                      LLIcon('bell', size: 19, color: ll.ink),
                                      const SizedBox(width: 11),
                                      Expanded(child: Text('Notifications', style: t(14.5, FontWeight.w500, ll.ink))),
                                      if (widget.unread > 0) ...[
                                        Container(width: 7, height: 7, decoration: BoxDecoration(shape: BoxShape.circle, color: ll.ember)),
                                        const SizedBox(width: 7),
                                      ],
                                      Text(widget.unread > 0 ? '${widget.unread} new' : 'All read', style: t(13, FontWeight.w400, ll.ink3)),
                                    ]),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 7,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Tap(
                            scale: .9,
                            onTap: () {
                              _set(false);
                              widget.onMic();
                            },
                            semanticLabel: 'Speak a reminder',
                            child: Container(
                              width: 62,
                              height: 62,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(shape: BoxShape.circle, color: ll.chip),
                              child: LLIcon('mic', size: 23, color: ll.ink),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Tap(
                            scale: .9,
                            onTap: () => _set(!_open),
                            semanticLabel: _open ? 'Close menu' : 'Menu',
                            child: Container(
                              width: 62,
                              height: 62,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(shape: BoxShape.circle, color: ll.ink),
                              child: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 300),
                                transitionBuilder: (c, a) => RotationTransition(turns: Tween(begin: -.25, end: 0.0).animate(a), child: ScaleTransition(scale: a, child: c)),
                                child: _open ? LLIcon('x', key: const ValueKey('x'), size: 22, color: ll.onInk, stroke: 2.3) : _Grid(key: const ValueKey('g'), color: ll.onInk),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Four big rounded squares.
class _Grid extends StatelessWidget {
  const _Grid({super.key, required this.color});
  final Color color;
  @override
  Widget build(BuildContext context) {
    Widget sq() => Container(width: 9, height: 9, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3)));
    return SizedBox(
      width: 22,
      height: 22,
      child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [sq(), sq()]),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [sq(), sq()]),
      ]),
    );
  }
}
