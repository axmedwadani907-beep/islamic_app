import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

// ---------------------------------------------------------------------------
// JABRA Design System — Color Tokens
// ---------------------------------------------------------------------------
const Color darkGreen = Color(0xFF073B2D);
const Color emerald = Color(0xFF087A58);
const Color emeraldBright = Color(0xFF3CBF98);
const Color gold = Color(0xFFD4A84B);
const Color softGold = Color(0xFFF6EEDB);
const Color cream = Color(0xFFF8F6EF);

const Color bgDark = Color(0xFF0A1411);
const Color surfaceLight = Color(0xFFFFFFFF);
const Color surfaceDark = Color(0xFF13251F);
const Color borderLight = Color(0xFFE7E2D4);
const Color borderDark = Color(0xFF1F3830);

final ValueNotifier<ThemeMode> themeNotifier = ValueNotifier(ThemeMode.light);
final ValueNotifier<bool> hapticsNotifier = ValueNotifier(true);

// ---------------------------------------------------------------------------
// Spacing & Radius Tokens
// ---------------------------------------------------------------------------
class AppSpacing {
  AppSpacing._();

  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;

  static const EdgeInsets pagePadding = EdgeInsets.fromLTRB(16, 16, 16, 28);
  static const EdgeInsets cardPadding = EdgeInsets.all(16);
}

class AppRadius {
  AppRadius._();

  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 24;
  static const double pill = 999;
}

// ---------------------------------------------------------------------------
// Typography Helpers (Latin & Arabic)
// ---------------------------------------------------------------------------
class AppTextStyles {
  AppTextStyles._();

  static TextStyle headline(BuildContext context) => TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: inkColor(context),
        height: 1.25,
      );

  static TextStyle title(BuildContext context) => TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: inkColor(context),
        height: 1.3,
      );

  static TextStyle body(BuildContext context) => TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w400,
        color: inkColor(context),
        height: 1.45,
      );

  static TextStyle caption(BuildContext context) => TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w400,
        color: subColor(context),
        height: 1.35,
      );

  /// Preserves Arabic harakat & ligatures (letterSpacing must remain 0).
  static TextStyle arabicAyah(BuildContext context, {double fontSize = 24}) =>
      TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w500,
        color: inkColor(context),
        height: 1.95,
        letterSpacing: 0,
      );

  static TextStyle arabicTitle(BuildContext context, {double fontSize = 20}) =>
      TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w700,
        color: inkColor(context),
        height: 1.5,
        letterSpacing: 0,
      );
}

// ---------------------------------------------------------------------------
// Responsive Layout Helpers
// ---------------------------------------------------------------------------
class JabraResponsive {
  JabraResponsive._();

  static double width(BuildContext context) => MediaQuery.sizeOf(context).width;

  static bool isCompact(BuildContext context) => width(context) < 360;

  static bool isTablet(BuildContext context) => width(context) >= 600;

  static int gridColumns(BuildContext context) {
    final w = width(context);
    if (w >= 900) return 4;
    if (w >= 600) return 3;
    return 2;
  }

  static EdgeInsets pagePadding(BuildContext context) {
    final w = width(context);
    final h = w >= 600 ? 24.0 : (w < 360 ? 12.0 : 16.0);
    return EdgeInsets.fromLTRB(h, 16, h, 28);
  }
}

// ---------------------------------------------------------------------------
// Material 3 Theme Builder
// ---------------------------------------------------------------------------
ThemeData buildTheme(Brightness b) {
  final dark = b == Brightness.dark;
  final primary = dark ? emeraldBright : emerald;
  final scheme = ColorScheme.fromSeed(
    seedColor: emerald,
    brightness: b,
  ).copyWith(
    primary: primary,
    secondary: gold,
    surface: dark ? surfaceDark : surfaceLight,
    outline: dark ? borderDark : borderLight,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: b,
    colorScheme: scheme,
    scaffoldBackgroundColor: dark ? bgDark : cream,
    dividerColor: dark ? borderDark : borderLight,
    appBarTheme: AppBarTheme(
      backgroundColor: dark ? const Color(0xFF0A241C) : darkGreen,
      foregroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
      elevation: 0,
      titleTextStyle: const TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: Colors.white,
        letterSpacing: 0.3,
      ),
    ),
    cardTheme: CardThemeData(
      color: dark ? surfaceDark : surfaceLight,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        side: BorderSide(color: dark ? borderDark : borderLight),
      ),
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: dark ? bgDark : Colors.white,
        elevation: 0,
        minimumSize: const Size(48, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: primary,
        minimumSize: const Size(48, 48),
        side: BorderSide(color: primary.withValues(alpha: 0.5)),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: dark ? surfaceDark : surfaceLight,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: dark ? borderDark : borderLight),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: dark ? borderDark : borderLight),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
        borderSide: BorderSide(color: primary, width: 1.5),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: dark ? const Color(0xFF0E1D18) : surfaceLight,
      surfaceTintColor: Colors.transparent,
      indicatorColor: gold.withValues(alpha: 0.28),
      height: 68,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          fontSize: 11.5,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
          color: selected
              ? (dark ? emeraldBright : darkGreen)
              : (dark ? Colors.white70 : Colors.black54),
        );
      }),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
    ),
  );
}

bool isDark(BuildContext c) => Theme.of(c).brightness == Brightness.dark;

Color cardColor(BuildContext c) => isDark(c) ? surfaceDark : surfaceLight;

Color borderColor(BuildContext c) => isDark(c) ? borderDark : borderLight;

Color inkColor(BuildContext c) => isDark(c) ? Colors.white : darkGreen;

// Slightly darker than black54 so secondary text keeps AA contrast on cream.
Color subColor(BuildContext c) =>
    isDark(c) ? Colors.white70 : const Color(0xFF5B6360);

Color accentColor(BuildContext c) => Theme.of(c).colorScheme.primary;

void haptic([bool heavy = false]) {
  if (!hapticsNotifier.value) return;
  if (heavy) {
    HapticFeedback.heavyImpact();
  } else {
    HapticFeedback.selectionClick();
  }
}
