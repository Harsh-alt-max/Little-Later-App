import 'package:material_ui/material_ui.dart';

/// Design tokens ported 1:1 from little-later-redesign-v7.html (:root vars).
@immutable
class LL extends ThemeExtension<LL> {
  const LL({
    required this.dark,
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.line,
    required this.ink,
    required this.ink2,
    required this.ink3,
    required this.onInk,
    required this.blue,
    required this.blue2,
    required this.blueSoft,
    required this.blueInk,
    required this.headA,
    required this.headB,
    required this.glass,
    required this.stripe,
    required this.shadow,
  });

  final bool dark;
  final Color bg, surface, surface2, line, ink, ink2, ink3, onInk;
  final Color blue, blue2, blueSoft, blueInk, headA, headB, glass, stripe;
  final List<BoxShadow> shadow;

  static const heart = Color(0xFFFF6F9C);
  static const gold = Color(0xFFFFD54A);
  static const danger = Color(0xFFFF8A8A);

  /// Sky light: cool paper, navy ink. Solid buttons are ink; Sky blue is for
  /// small accents (times, links). Text has three levels: ink, ink2 (66%),
  /// ink3 (46%: placeholders, meta, "See all").
  static const light = LL(
    dark: false,
    bg: Color(0xFFF1F5FB),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFE8EEF7),
    line: Color(0x1414203A),
    ink: Color(0xFF14203A),
    ink2: Color(0xA814203A),
    ink3: Color(0x7514203A),
    onInk: Color(0xFFFFFFFF),
    blue: Color(0xFF14203A),
    blue2: Color(0xFF2463AE),
    blueSoft: Color(0x1F2463AE),
    blueInk: Color(0xFF2463AE),
    headA: Color(0xFFD6E5FB),
    headB: Color(0xFFF1F5FB),
    glass: Color(0xE0FFFFFF),
    stripe: Color(0x0D14203A),
    shadow: [],
  );

  /// Soft black (not navy): #0E0E10 with neutral greys, light sky accents.
  static const darkTheme = LL(
    dark: true,
    bg: Color(0xFF0E0E10),
    surface: Color(0xFF1A1A1D),
    surface2: Color(0xFF222226),
    line: Color(0x12FFFFFF),
    ink: Color(0xFFF2F2F3),
    ink2: Color(0xA8F2F2F3),
    ink3: Color(0x75F2F2F3),
    onInk: Color(0xFF0E0E10),
    blue: Color(0xFFF2F2F3),
    blue2: Color(0xFF9CC9FF),
    blueSoft: Color(0x249CC9FF),
    blueInk: Color(0xFF9CC9FF),
    headA: Color(0x0AFFFFFF),
    headB: Color(0xFF0E0E10),
    glass: Color(0xE01A1A1D),
    stripe: Color(0x11FFFFFF),
    shadow: [],
  );

  /// Bottom sheets.
  Color get sheet => dark ? const Color(0xFF1A1A1D) : const Color(0xFFFFFFFF);
  /// Neutral tile behind icons, chips and segmented controls.
  Color get chip => stripe;
  /// Text on the accent colour.
  Color get onAccent => onInk;
  /// The streak flame.
  Color get ember => const Color(0xFFFF7A3D);
  /// Lil's colour (Juicy orange).
  static const lil = Color(0xFFFF8A4E);

  /// Shadow under blue buttons/tiles: 0 10px 24px rgba(61,107,245,.35)
  /// Kept very soft on purpose: heavy glows look artificial.
  List<BoxShadow> blueGlow([double a = .35, double blur = 24, double y = 10]) => const [];

  /// color-mix(in srgb, var(--ink) p%, transparent)
  Color inkMix(double p) => ink.withValues(alpha: p);

  static LL of(BuildContext c) => Theme.of(c).extension<LL>()!;

  @override
  LL copyWith() => this;


  @override
  LL lerp(LL? other, double t) => t < .5 ? this : (other ?? this);
}

/// Motion curves from v7: --spring and --smooth.
class Motion {
  static const spring = Cubic(.34, 1.45, .64, 1);
  static const smooth = Cubic(.22, 1, .36, 1);
  static const fly = Cubic(.5, 0, .2, 1);
}

const kFont = 'Geist';
const kMono = 'GeistMono';

/// Geist in three weights: 400 reading, 500 buttons/labels, 600 titles.
TextStyle t(double size, FontWeight w, Color c, {double? ls, double? h}) => TextStyle(
      fontFamily: kFont,
      fontSize: size,
      fontWeight: w.value >= 600 ? FontWeight.w600 : w.value >= 500 ? FontWeight.w500 : FontWeight.w400,
      color: c,
      letterSpacing: ls == null ? null : ls * size,
      height: h,
    );

/// Tiny uppercase labels (TODAY · 7:30 PM).
TextStyle mono(Color c, {double size = 11}) => TextStyle(fontFamily: kMono, fontSize: size, fontWeight: FontWeight.w500, color: c, letterSpacing: .08 * size, height: 1.3);

ThemeData buildTheme(LL ll) => ThemeData(
      brightness: ll.dark ? Brightness.dark : Brightness.light,
      scaffoldBackgroundColor: ll.bg,
      fontFamily: kFont,
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
      colorScheme: ColorScheme.fromSeed(seedColor: ll.blue, brightness: ll.dark ? Brightness.dark : Brightness.light, surface: ll.surface).copyWith(
        primary: ll.blue,
        onPrimary: ll.onInk,
        surface: ll.dark ? const Color(0xFF1A1A1D) : Colors.white,
        surfaceContainerHigh: ll.dark ? const Color(0xFF1A1A1D) : Colors.white,
        onSurface: ll.ink,
      ),
      timePickerTheme: TimePickerThemeData(
        backgroundColor: ll.dark ? const Color(0xFF1A1A1D) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        dialBackgroundColor: ll.surface2,
        hourMinuteShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      datePickerTheme: DatePickerThemeData(
        backgroundColor: ll.dark ? const Color(0xFF1A1A1D) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        headerBackgroundColor: ll.dark ? const Color(0xFF1A1A1D) : Colors.white,
        headerForegroundColor: ll.ink,
      ),
      textSelectionTheme: TextSelectionThemeData(cursorColor: ll.blueInk),
      extensions: [ll],
    );
