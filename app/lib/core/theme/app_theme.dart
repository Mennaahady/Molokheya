import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Flutter's default [MaterialScrollBehavior] only treats touch/stylus as
/// drag gestures — a mouse click-drag on a horizontal list (e.g. the Food
/// Roulette slider) does nothing on web/desktop unless the mouse is added
/// here. Passed as `scrollBehavior:` to every MaterialApp in app.dart.
class AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        ...super.dragDevices,
        PointerDeviceKind.mouse,
      };
}

/// Confident, vivid palette: a bright emerald green as the hero color,
/// chosen for distinctive on-screen presence and to stand apart from
/// competitors trading on a similar deep forest green. A deeper green
/// serves as the secondary accent (used often — buttons,
/// FAB, highlights), and gold reserved for sparing accents rather than large
/// fills. Typeface is Cairo (Google Fonts), which has full Arabic + Latin
/// support and enough personality to not read as a default Material app.
/// Cards/inputs lean rounded with soft elevation rather than flat/sharp, and
/// each meal category gets its own accent color so the catalog doesn't read
/// as one uniform block.
class AppTheme {
  AppTheme._();

  static const Color primaryGreen = Color(0xFF1E8449);
  static const Color secondaryGreen = Color(0xFF2F6B3A);
  static const Color accentGold = Color(0xFFF4C542);
  static const Color cream = Color(0xFFFFF8EE);
  static const Color darkColor = Color(0xFF122016);
  static const Color flagRed = Color(0xFFCE1126); // Egyptian flag red, kept for warnings/errors

  // Per-category accents (meal categories + a couple not otherwise covered).
  static const Color categoryBreakfast = accentGold;
  static const Color categoryMainDish = primaryGreen;
  static const Color categorySide = secondaryGreen;
  static const Color categorySoupStew = Color(0xFFB5502E); // warm terracotta
  static const Color categoryDessert = Color(0xFFB5335C); // dusty rose/berry

  static const double cardRadius = 20;
  static const double inputRadius = 14;

  static ThemeData light() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primaryGreen,
      brightness: Brightness.light,
    ).copyWith(
      primary: primaryGreen,
      onPrimary: Colors.white,
      secondary: secondaryGreen,
      onSecondary: Colors.white,
      tertiary: accentGold,
      onTertiary: darkColor,
      error: flagRed,
      onError: Colors.white,
      surface: cream,
    );

    final baseTextTheme = ThemeData(brightness: Brightness.light).textTheme;
    final cairoTextTheme = GoogleFonts.cairoTextTheme(baseTextTheme);

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      textTheme: cairoTextTheme,
      scaffoldBackgroundColor: colorScheme.surface,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: colorScheme.onPrimary,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: GoogleFonts.cairo(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: colorScheme.onPrimary,
        ),
      ),
      cardTheme: CardThemeData(
        elevation: 3,
        shadowColor: primaryGreen.withValues(alpha: 0.25),
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(cardRadius)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.secondaryContainer,
        labelStyle: GoogleFonts.cairo(color: colorScheme.onSecondaryContainer),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.secondary,
        foregroundColor: colorScheme.onSecondary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(inputRadius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(inputRadius),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(inputRadius),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surface,
        indicatorColor: colorScheme.primaryContainer,
        elevation: 0,
      ),
    );
  }
}
