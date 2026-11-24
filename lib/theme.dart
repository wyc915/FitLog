import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:animations/animations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class Palette {
  const Palette({
    required this.dark,
    required this.indigo,
    required this.indigoSoft,
    required this.indigoLine,
    required this.ink,
    required this.subtle,
    required this.border,
    required this.bg,
    required this.card,
    required this.fill,
    required this.fill2,
    required this.shadow,
  });
  final bool dark;
  final Color indigo, indigoSoft, indigoLine, ink, subtle, border, bg, card, fill, fill2, shadow;
}

const lightPalette = Palette(
  dark: false,
  indigo: Color(0xFF4F46E5),
  indigoSoft: Color(0xFFEEF2FF),
  indigoLine: Color(0xFFC7D2FE),
  ink: Color(0xFF111827),
  subtle: Color(0xFF6B7280),
  border: Color(0xFFE5E7EB),
  bg: Color(0xFFF8F9FC),
  card: Colors.white,
  fill: Color(0xFFF1F2F8),
  fill2: Color(0xFFEDEFF5),
  shadow: Color(0x0F4F46E5),
);

const darkPalette = Palette(
  dark: true,
  indigo: Color(0xFF7C83F7),
  indigoSoft: Color(0xFF23264A),
  indigoLine: Color(0xFF3B4192),
  ink: Color(0xFFE9EBF3),
  subtle: Color(0xFF9CA2B6),
  border: Color(0xFF2B3042),
  bg: Color(0xFF0D0F17),
  card: Color(0xFF171A25),
  fill: Color(0xFF222634),
  fill2: Color(0xFF262A39),
  shadow: Color(0x33000000),
);

/// App colours. Values follow the active [Palette] (light / dark); the root
/// widget swaps [p] and rebuilds the tree when the brightness changes.
class AppColors {
  static Palette p = lightPalette;

  /// Brand indigo that never changes (logo, app icon).
  static const brand = Color(0xFF4F46E5);
  static const indigoDark = Color(0xFF3730A3);
  static const danger = Color(0xFFDC2626);
  static const gold = Color(0xFFF59E0B);

  static Color get indigo => p.indigo;
  static Color get indigoSoft => p.indigoSoft;
  static Color get indigoLine => p.indigoLine;
  static Color get ink => p.ink;
  static Color get subtle => p.subtle;
  static Color get border => p.border;
  static Color get bg => p.bg;
  static Color get card => p.card;
  static Color get fill => p.fill;
  static Color get fill2 => p.fill2;
}

ThemeData buildTheme(Palette p) {
  final scheme = ColorScheme.fromSeed(
    seedColor: AppColors.brand,
    primary: p.indigo,
    surface: p.card,
    onSurface: p.ink,
    brightness: p.dark ? Brightness.dark : Brightness.light,
  );
  final base = ThemeData(useMaterial3: true, colorScheme: scheme);
  return base.copyWith(
    scaffoldBackgroundColor: p.bg,
    canvasColor: p.card,
    dividerColor: p.border,
    textTheme: base.textTheme.apply(bodyColor: p.ink, displayColor: p.ink),
    appBarTheme: AppBarTheme(
      backgroundColor: p.bg,
      surfaceTintColor: Colors.transparent,
      foregroundColor: p.ink,
      elevation: 0,
      // No soft shadow / tint when content scrolls under the bar: the top
      // edge stays a flat solid colour on every page.
      scrolledUnderElevation: 0,
      shadowColor: Colors.transparent,
      centerTitle: false,
      systemOverlayStyle: overlayStyle(p),
      titleTextStyle: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: p.ink),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android:
          SharedAxisPageTransitionsBuilder(transitionType: SharedAxisTransitionType.horizontal),
      TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.windows:
          SharedAxisPageTransitionsBuilder(transitionType: SharedAxisTransitionType.horizontal),
      TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      TargetPlatform.linux:
          SharedAxisPageTransitionsBuilder(transitionType: SharedAxisTransitionType.horizontal),
    }),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.fill,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.indigo, width: 1.6)),
      errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.2)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.dark ? AppColors.brand : p.indigo,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.dark ? const Color(0xFF2A2F42) : const Color(0xFF111827),
      contentTextStyle: const TextStyle(color: Colors.white),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: p.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    popupMenuTheme: PopupMenuThemeData(color: p.card, surfaceTintColor: Colors.transparent),
    datePickerTheme: DatePickerThemeData(
        backgroundColor: p.card, surfaceTintColor: Colors.transparent),
    timePickerTheme: TimePickerThemeData(backgroundColor: p.card),
  );
}

SystemUiOverlayStyle overlayStyle(Palette p) => SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: p.dark ? Brightness.light : Brightness.dark,
      statusBarBrightness: p.dark ? Brightness.dark : Brightness.light,
      systemNavigationBarColor: p.bg,
      systemNavigationBarIconBrightness: p.dark ? Brightness.light : Brightness.dark,
    );

/// Soft card used across the app.
BoxDecoration cardDecoration({double radius = 20, Color? color}) => BoxDecoration(
      color: color ?? AppColors.card,
      borderRadius: BorderRadius.circular(radius),
      border: AppColors.p.dark ? Border.all(color: AppColors.border.withValues(alpha: 0.6)) : null,
      boxShadow: [
        BoxShadow(color: AppColors.p.shadow, blurRadius: 24, offset: const Offset(0, 8)),
      ],
    );

/// Marks every element dirty so widgets reading [AppColors] repaint after a
/// palette swap (many of them are const and would otherwise be skipped).
void rebuildAllChildren(BuildContext context) {
  void rebuild(Element el) {
    el.markNeedsBuild();
    el.visitChildren(rebuild);
  }

  (context as Element).visitChildren(rebuild);
}
