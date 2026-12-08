import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:risala/translation/translation.dart';

/// Risala design tokens.
///
/// One idea runs through the whole app: candlelight on ink. Every theme is a
/// dark "ground" that carries the brand, a calm reading surface, and a single
/// warm accent. Nothing else is allowed to shout.
///
/// Rules of thumb:
///  * spacing only from [RSpace], radii only from [RRadius];
///  * colours only from [RisalaPalette] (via `context.rs`);
///  * devotional text (Quran, dhikr, hadith) is set in a book face, interface
///    text in the platform face so every script falls back cleanly.

// ---------------------------------------------------------------------------
// Spacing, radii, motion
// ---------------------------------------------------------------------------

/// 4-point spacing scale.
abstract final class RSpace {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;
  static const double huge = 48;

  /// Horizontal page gutter.
  static const double gutter = 20;

  /// Minimum touch target (Apple HIG 44, Material 48).
  static const double touch = 48;
}

abstract final class RRadius {
  static const double sm = 8;
  static const double md = 14;
  static const double lg = 22;
  static const double sheet = 28;
  static const double pill = 999;
}

abstract final class RMotion {
  static const Duration fast = Duration(milliseconds: 140);
  static const Duration base = Duration(milliseconds: 220);
  static const Duration slow = Duration(milliseconds: 380);
  static const Curve curve = Curves.easeOutCubic;
}

/// Font families bundled with the app.
abstract final class RFont {
  /// Naskh book face used for titles and devotional text. It also carries a
  /// Latin serif, so titles stay in one voice across languages.
  static const String book = 'Amiri';
  static const String quranHafs = 'UthmanicHafs';
  static const String quranQaloun = 'UthmanicQaloun';
}

// ---------------------------------------------------------------------------
// Palette
// ---------------------------------------------------------------------------

@immutable
class RisalaPalette {
  const RisalaPalette({
    required this.brightness,
    required this.ground,
    required this.onGround,
    required this.surface,
    required this.surfaceRaised,
    required this.ink,
    required this.inkMuted,
    required this.line,
    required this.primary,
    required this.onPrimary,
    required this.accent,
    required this.highlight,
    required this.wordHighlight,
    required this.hasScene,
  });

  final Brightness brightness;

  /// Deep brand colour behind headers and tool screens.
  final Color ground;
  final Color onGround;

  /// Reading surface and the layer just above it (sheets, fields, bars).
  final Color surface;
  final Color surfaceRaised;

  final Color ink;
  final Color inkMuted;
  final Color line;

  /// Filled controls.
  final Color primary;
  final Color onPrimary;

  /// Text-safe accent on [surface] (links, active icons, numerals).
  final Color accent;

  /// Selected verse / selected row wash.
  final Color highlight;

  /// Selected single word inside a selected verse.
  final Color wordHighlight;

  /// Whether this theme has an animated scene behind its ground.
  final bool hasScene;

  /// Outline of decorative frames: a touch warmer than a hairline.
  Color get ornament => Color.lerp(line, accent, isDark ? 0.3 : 0.4)!;

  Color get onGroundMuted => onGround.withValues(alpha: 0.68);
  Color get groundLine => onGround.withValues(alpha: 0.16);
  Color get groundFill => onGround.withValues(alpha: 0.10);
  bool get isDark => brightness == Brightness.dark;

  static const Color danger = Color(0xFFC0392B);
  static const Color dangerOnDark = Color(0xFFFF8A7A);
  static const Color success = Color(0xFF3F8F5B);
  static const Color successOnDark = Color(0xFF8FD6A4);

  Color get dangerColor => isDark ? dangerOnDark : danger;
  Color get successColor => isDark ? successOnDark : success;
}

/// The four themes, in the order stored under the `myTheme` preference.
const List<RisalaPalette> risalaPalettes = [
  // 0 — Gold: brown ink on mushaf paper.
  RisalaPalette(
    brightness: Brightness.light,
    ground: Color(0xFF463700),
    onGround: Color(0xFFFFFCBA),
    surface: Color(0xFFFBF7E9),
    surfaceRaised: Color(0xFFFFFDF6),
    ink: Color(0xFF2A2104),
    inkMuted: Color(0xFF72653A),
    line: Color(0xFFE7DDBF),
    primary: Color(0xFF463700),
    onPrimary: Color(0xFFFFFCBA),
    accent: Color(0xFF7A5F00),
    highlight: Color(0xFFF4E9B4),
    wordHighlight: Color(0xFFE6D27A),
    hasScene: false,
  ),
  // 1 — Night sky.
  RisalaPalette(
    brightness: Brightness.dark,
    ground: Color(0xFF020611),
    onGround: Color(0xFFFFECB3),
    surface: Color(0xFF070F22),
    surfaceRaised: Color(0xFF0F1B38),
    ink: Color(0xFFF3ECD6),
    inkMuted: Color(0xFF97A3C0),
    line: Color(0xFF1C2A4B),
    primary: Color(0xFFFFECB3),
    onPrimary: Color(0xFF0A1226),
    accent: Color(0xFFFFDC8F),
    highlight: Color(0xFF1B2C55),
    wordHighlight: Color(0xFF33487C),
    hasScene: true,
  ),
  // 2 — Forest night.
  RisalaPalette(
    brightness: Brightness.dark,
    ground: Color(0xFF020609),
    onGround: Color(0xFFFBFFC4),
    surface: Color(0xFF06130C),
    surfaceRaised: Color(0xFF0E2415),
    ink: Color(0xFFF1F5D6),
    inkMuted: Color(0xFF97AE9B),
    line: Color(0xFF1A3522),
    primary: Color(0xFFFBFFC4),
    onPrimary: Color(0xFF06130C),
    accent: Color(0xFFE2EC93),
    highlight: Color(0xFF173B20),
    wordHighlight: Color(0xFF2B5A36),
    hasScene: true,
  ),
  // 3 — Ocean rain.
  RisalaPalette(
    brightness: Brightness.dark,
    ground: Color(0xFF010204),
    onGround: Color(0xFFFBFFC4),
    surface: Color(0xFF08121A),
    surfaceRaised: Color(0xFF12222D),
    ink: Color(0xFFEDF3E6),
    inkMuted: Color(0xFF90A6B3),
    line: Color(0xFF1C313E),
    primary: Color(0xFFFBFFC4),
    onPrimary: Color(0xFF08121A),
    accent: Color(0xFFE6EDA4),
    highlight: Color(0xFF1B3545),
    wordHighlight: Color(0xFF2E5368),
    hasScene: true,
  ),
];

RisalaPalette paletteFor(int index) =>
    risalaPalettes[(index < 0 || index >= risalaPalettes.length) ? 0 : index];

// ---------------------------------------------------------------------------
// Typography
// ---------------------------------------------------------------------------

/// Type roles. Sizes are logical pixels; the platform text scaler still
/// applies on top, so Dynamic Type / font-size accessibility keeps working.
@immutable
class RisalaType {
  const RisalaType(this._p);
  final RisalaPalette _p;

  /// Screen titles.
  TextStyle get display => TextStyle(
        fontFamily: RFont.book,
        fontSize: 32,
        height: 1.3,
        fontWeight: FontWeight.w700,
        color: _p.ink,
      );

  /// Section and sheet titles.
  TextStyle get title => TextStyle(
        fontFamily: RFont.book,
        fontSize: 22,
        height: 1.4,
        fontWeight: FontWeight.w700,
        color: _p.ink,
      );

  /// Names in lists (surahs, chapters, adhkar).
  TextStyle get name => TextStyle(
        fontFamily: RFont.book,
        fontSize: 20,
        height: 1.45,
        fontWeight: FontWeight.w700,
        color: _p.ink,
      );

  /// Long-form devotional prose (hadith, tafsir, dhikr meaning).
  TextStyle get prose => TextStyle(
        fontFamily: RFont.book,
        fontSize: 19,
        // Arabic with full vowel marks needs far more leading than Latin.
        height: appLanguage == 'ar' ? 1.95 : 1.6,
        color: _p.ink,
      );

  TextStyle get body => TextStyle(fontSize: 16, height: 1.5, color: _p.ink);

  TextStyle get bodyMuted =>
      TextStyle(fontSize: 15, height: 1.5, color: _p.inkMuted);

  TextStyle get label => TextStyle(
        fontSize: 14,
        height: 1.3,
        fontWeight: FontWeight.w600,
        color: _p.ink,
      );

  TextStyle get caption =>
      TextStyle(fontSize: 13, height: 1.35, color: _p.inkMuted);

  /// Counters, times, degrees.
  TextStyle get numeral => TextStyle(
        fontSize: 15,
        height: 1.2,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: _p.ink,
      );
}

// ---------------------------------------------------------------------------
// Theme extension + ThemeData
// ---------------------------------------------------------------------------

@immutable
class RisalaTheme extends ThemeExtension<RisalaTheme> {
  const RisalaTheme({required this.index, required this.palette});

  final int index;
  final RisalaPalette palette;

  RisalaType get typeScale => RisalaType(palette);

  @override
  RisalaTheme copyWith({int? index, RisalaPalette? palette}) => RisalaTheme(
        index: index ?? this.index,
        palette: palette ?? this.palette,
      );

  @override
  RisalaTheme lerp(ThemeExtension<RisalaTheme>? other, double t) =>
      t < 0.5 || other is! RisalaTheme ? this : other;
}

extension RisalaContext on BuildContext {
  RisalaTheme get rs => Theme.of(this).extension<RisalaTheme>()!;
  RisalaPalette get palette => rs.palette;
  RisalaType get type => rs.typeScale;
}

/// System-bar styling that matches a ground-coloured header.
SystemUiOverlayStyle overlayForGround(RisalaPalette p) =>
    SystemUiOverlayStyle.light.copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: p.surfaceRaised,
      systemNavigationBarIconBrightness:
          p.isDark ? Brightness.light : Brightness.dark,
    );

/// System-bar styling for screens whose top is the reading surface.
SystemUiOverlayStyle overlayForSurface(RisalaPalette p) =>
    (p.isDark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark)
        .copyWith(
      statusBarColor: Colors.transparent,
      systemNavigationBarColor: p.surface,
      systemNavigationBarIconBrightness:
          p.isDark ? Brightness.light : Brightness.dark,
    );

ThemeData buildRisalaTheme(int index) {
  final p = paletteFor(index);
  final t = RisalaType(p);

  final scheme = ColorScheme(
    brightness: p.brightness,
    primary: p.primary,
    onPrimary: p.onPrimary,
    secondary: p.accent,
    onSecondary: p.surface,
    error: p.dangerColor,
    onError: p.surface,
    surface: p.surface,
    onSurface: p.ink,
    surfaceContainerHighest: p.surfaceRaised,
    onSurfaceVariant: p.inkMuted,
    outline: p.line,
    outlineVariant: p.line,
  );

  final fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(RRadius.md),
    borderSide: BorderSide(color: p.line),
  );

  return ThemeData(
    useMaterial3: true,
    brightness: p.brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: p.surface,
    canvasColor: p.surface,
    dividerColor: p.line,
    splashFactory: InkSparkle.splashFactory,
    highlightColor: p.highlight.withValues(alpha: 0.5),
    splashColor: p.highlight.withValues(alpha: 0.6),
    extensions: [RisalaTheme(index: index, palette: p)],
    textTheme: TextTheme(
      bodyLarge: t.body,
      bodyMedium: t.body,
      bodySmall: t.caption,
      titleLarge: t.title,
      titleMedium: t.label.copyWith(fontSize: 16),
      labelLarge: t.label,
    ),
    iconTheme: IconThemeData(color: p.ink, size: 24),
    appBarTheme: AppBarTheme(
      backgroundColor: p.surface,
      foregroundColor: p.ink,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: true,
      systemOverlayStyle: overlayForSurface(p),
      titleTextStyle: t.title.copyWith(fontSize: 20),
    ),
    dividerTheme: DividerThemeData(color: p.line, thickness: 1, space: 1),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surfaceRaised,
      hintStyle: t.bodyMuted,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: RSpace.lg,
        vertical: RSpace.lg,
      ),
      border: fieldBorder,
      enabledBorder: fieldBorder,
      focusedBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: p.accent, width: 1.6),
      ),
      errorBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: p.dangerColor, width: 1.2),
      ),
      focusedErrorBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: p.dangerColor, width: 1.6),
      ),
      errorStyle: t.caption.copyWith(color: p.dangerColor),
      counterStyle: t.caption,
    ),
    textSelectionTheme: TextSelectionThemeData(
      cursorColor: p.accent,
      selectionColor: p.wordHighlight.withValues(alpha: 0.6),
      selectionHandleColor: p.accent,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: p.accent,
      inactiveTrackColor: p.line,
      thumbColor: p.accent,
      overlayColor: p.accent.withValues(alpha: 0.14),
      trackHeight: 3,
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.surfaceRaised,
      surfaceTintColor: Colors.transparent,
      modalBarrierColor: Colors.black.withValues(alpha: 0.55),
      shape: const RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(RRadius.sheet)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.surfaceRaised,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RRadius.lg),
      ),
      titleTextStyle: t.title,
      contentTextStyle: t.body,
    ),
    timePickerTheme: TimePickerThemeData(
      backgroundColor: p.surfaceRaised,
      dialBackgroundColor: p.surface,
      hourMinuteColor: p.surface,
      dayPeriodColor: p.highlight,
      dialHandColor: p.accent,
      dialTextColor: p.ink,
      hourMinuteTextColor: p.ink,
      dayPeriodTextColor: p.ink,
      entryModeIconColor: p.inkMuted,
      helpTextStyle: t.caption,
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: p.accent,
        minimumSize: const Size(RSpace.touch, RSpace.touch),
        textStyle: t.label.copyWith(fontSize: 15),
      ),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: p.accent,
      linearTrackColor: p.line,
      circularTrackColor: Colors.transparent,
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.isDark ? p.onGround : p.ground,
      contentTextStyle: t.label.copyWith(
        color: p.isDark ? p.onPrimary : p.onGround,
        fontSize: 15,
      ),
      actionTextColor: p.isDark ? p.onPrimary : p.onGround,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RRadius.md),
      ),
      elevation: 0,
      insetPadding: const EdgeInsets.fromLTRB(
        RSpace.gutter,
        0,
        RSpace.gutter,
        RSpace.lg,
      ),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      },
    ),
  );
}
