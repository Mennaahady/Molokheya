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
    // Headings carry real weight instead of Material's default medium: the
    // brand voice (see the share card and the site hero) is a heavy name
    // over a lighter supporting line, and the default scale flattened that
    // so every screen's title read the same as its body copy.
    final cairoTextTheme = GoogleFonts.cairoTextTheme(baseTextTheme).copyWith(
      headlineLarge: GoogleFonts.cairo(
          fontSize: 30, fontWeight: FontWeight.w800, color: darkColor),
      headlineMedium: GoogleFonts.cairo(
          fontSize: 25, fontWeight: FontWeight.w800, color: darkColor),
      headlineSmall: GoogleFonts.cairo(
          fontSize: 21, fontWeight: FontWeight.w800, color: darkColor),
      titleLarge: GoogleFonts.cairo(
          fontSize: 19, fontWeight: FontWeight.w800, color: darkColor),
      titleMedium: GoogleFonts.cairo(
          fontSize: 16.5, fontWeight: FontWeight.w700, color: darkColor),
      titleSmall: GoogleFonts.cairo(
          fontSize: 14.5, fontWeight: FontWeight.w700, color: darkColor),
      bodyLarge: GoogleFonts.cairo(fontSize: 15.5, height: 1.5),
      bodyMedium: GoogleFonts.cairo(fontSize: 14, height: 1.5),
      labelLarge: GoogleFonts.cairo(
          fontSize: 14, fontWeight: FontWeight.w700, letterSpacing: 0.2),
    );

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
      // Lower elevation with a wider, softer green-tinted shadow: the old
      // elevation 3 drew a tight dark edge that read as a hard outline on
      // the cream background. Same shape language, less weight.
      cardTheme: CardThemeData(
        elevation: 1.5,
        shadowColor: primaryGreen.withValues(alpha: 0.18),
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(cardRadius)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: colorScheme.secondaryContainer,
        labelStyle: GoogleFonts.cairo(color: colorScheme.onSecondaryContainer),
        shape: const StadiumBorder(),
        side: BorderSide.none,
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
      // Buttons had no theme at all, so all 19 screens fell back to
      // Material defaults while onboarding was hand-styled. These give the
      // whole app one button language: pill-shaped, Cairo, a comfortable
      // 48px minimum height for thumbs.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primaryGreen,
          foregroundColor: Colors.white,
          elevation: 1.5,
          shadowColor: primaryGreen.withValues(alpha: 0.3),
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: primaryGreen,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          side: BorderSide(color: primaryGreen.withValues(alpha: 0.45), width: 1.5),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.cairo(fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryGreen,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: primaryGreen.withValues(alpha: 0.12),
        thickness: 1,
        space: 1,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colorScheme.surface,
        indicatorColor: accentGold.withValues(alpha: 0.28),
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => GoogleFonts.cairo(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? primaryGreen
                : primaryGreen.withValues(alpha: 0.65),
          ),
        ),
      ),
    );
  }
}
