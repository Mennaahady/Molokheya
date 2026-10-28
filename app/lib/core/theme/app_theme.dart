import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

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
/// serves as the secondary accent (buttons, FAB, highlights), and gold is
/// reserved for sparing accents rather than large fills.
///
/// Typeface is IBM Plex Sans Arabic, bundled in assets/fonts rather than
/// fetched, at weights 400/500/600/700. There is no 800. It replaced Cairo
/// in September.
///
/// Cards and inputs lean rounded with soft elevation rather than flat or
/// sharp, and sit as white on a warm background rather than taking the
/// background's own colour.
///
/// There is one theme. A dark green theme for Molokheya+ was built and
/// removed on 2026-09-20: a dark tint of a colour that is already the
/// brand's bright accent has nowhere to go, and the result read as a
/// single muddy field with the bright green nav bar fighting it. Paying
/// shows up as [goldSheen] fills on small marks, on the same cream app
/// everyone else uses.
///
/// Every meal category is the brand green. A per-category accent was tried
/// and dropped; see the note on the category constants below.
///
/// This comment is what docs/BRAND_IDENTITY.md is regenerated from, so it
/// being wrong makes that doc wrong. It has already happened twice.
class AppTheme {
  AppTheme._();

  static const Color primaryGreen = Color(0xFF1E8449);

  /// Text-only variant of [primaryGreen], mirroring the marketing site's
  /// `--green-text`. #1E8449 scores 4.47 against the cream background,
  /// just under the 4.5 AA floor for small text, so anything set in green
  /// ON a light surface uses this instead. Fills, gradients, app bars and
  /// icons keep [primaryGreen]: the brand colour is unchanged, only type
  /// on light backgrounds shifts.
  static const Color greenText = Color(0xFF1C7A43);
  static const Color secondaryGreen = Color(0xFF2F6B3A);
  static const Color accentGold = Color(0xFFF4C542);

  /// The Molokheya+ sheen: gold with a highlight band running through it, so
  /// the mark reads as struck metal rather than as a flat swatch.
  ///
  /// Dark type clears AA on every stop, from 13.43:1 on the highlight down to
  /// 6.27:1 at the deepest, so a label on it is legible wherever the sheen
  /// happens to fall. That is the whole reason the gold carries the badge and
  /// dark carries the text, rather than the other way round: gold as *type*
  /// scores 1.54:1 on a light card and never clears 3.93:1 on any brand green.
  ///
  /// Still an accent and not a fill. It belongs on small marks, a badge or a
  /// pill, never a panel.
  static const LinearGradient goldSheen = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFD9A520), Color(0xFFFBE58F), accentGold, Color(0xFFC9951A)],
    stops: [0.0, 0.28, 0.55, 1.0],
  );
  static const Color cream = Color(0xFFFFF8EE);

  /// The light background. Warmer than white but far less yellow than
  /// [cream], which sits at 100% saturation and reads as the 2010s
  /// artisan-food beige.
  ///
  /// Cards are white on top of this. They used to take [cream] too, by
  /// falling through to colorScheme.surface, so a card and the page
  /// behind it were the same colour and only a soft shadow held them
  /// apart. Nothing layered, and every screen leaned on green bands and
  /// green pills to supply structure the surfaces should have supplied.
  ///
  /// [cream] is unchanged and still the foreground on the brand's green
  /// fields (the splash, the auth gate, the header bands).
  static const Color surfaceLight = Color(0xFFFBF6EF);
  static const Color darkColor = Color(0xFF122016);

  /// The chalkboard sign: slate green for the board, wood for the frame
  /// around it, and the two chalks it is written with.
  static const Color boardGreen = Color(0xFF244F3A);
  static const Color boardGreenDark = Color(0xFF173627);
  static const Color woodLight = Color(0xFFB07A42);
  static const Color woodDark = Color(0xFF7C5026);
  static const Color chalkWhite = Color(0xFFF6F2E6);
  static const Color chalkYellow = Color(0xFFF7D774);
  static const Color flagRed = Color(0xFFCE1126); // Egyptian flag red, kept for warnings/errors

  // Per-category accents (meal categories + a couple not otherwise covered).
  // Every category is the brand green. A five tone scale was tried and
  // dropped: it read as five different greens on a phone, and the site has
  // exactly three greens in total. Categories are told apart by their
  // labels, not by colour.
  static const Color categoryBreakfast = primaryGreen;
  static const Color categoryMainDish = primaryGreen;
  static const Color categorySide = primaryGreen;
  static const Color categorySoupStew = primaryGreen;
  static const Color categoryDessert = primaryGreen;

  /// The brand's green field, matching the marketing site's hero exactly:
  /// `linear-gradient(160deg, var(--primary-green), var(--dark) 85%)`.
  ///
  /// Use this for full-screen brand surfaces (splash, auth gate, onboarding,
  /// the Molokheya+ card). Before it existed the app had three different
  /// gradient directions across six surfaces, so the same two colours
  /// rendered as visibly different greens depending on the screen.
  ///
  /// CSS 160deg is mostly vertical with a slight lean. The x offset is not
  /// tan(20 degrees): Alignment is normalised per axis, so an offset of
  /// 0.36 on a 375x812 phone yields a 9.4 degree lean, not 20, and the
  /// gradient then runs almost straight down and reaches full dark far too
  /// early. The offset has to be scaled by the aspect ratio,
  /// tan(20) * 812/375 = 0.79, which is what actually reproduces the site's
  /// hero on a phone. This is why the splash kept reading as darker green
  /// than the landing page.
  ///
  /// The 0.85 stop matters as much as the angle: the last 15% is flat dark
  /// rather than still transitioning, which is what gives the hero its
  /// weight.
  static const LinearGradient brandGradient = LinearGradient(
    begin: Alignment(-0.79, -1.0),
    end: Alignment(0.79, 1.0),
    colors: [primaryGreen, darkColor],
    stops: [0.0, 0.85],
  );

  /// Same tones and the same 85% stop, but strictly vertical.
  ///
  /// For [BrandHeaderBand] only, which needs its entire top edge to be
  /// exactly [primaryGreen] so the flat app bar above continues into it
  /// with no seam. A leaning gradient's top edge is not one colour, so
  /// nothing above it can match.
  static const LinearGradient brandGradientVertical = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [primaryGreen, darkColor],
    stops: [0.0, 0.85],
  );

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
      surface: surfaceLight,
      // ColorScheme.fromSeed derives a whole tonal palette from the brand
      // green, which is where the app's stray greens came from: every one
      // of these slots was a slightly different algorithmic green, and
      // onSurfaceVariant alone is used in 53 places. Pinned to the site's
      // own neutrals so secondary text, fills and rules are warm greys on
      // cream rather than yet more greens.
      onSurfaceVariant: const Color(0xFF6B6558),
      surfaceContainerHighest: const Color(0xFFF3EADA),
      secondaryContainer: const Color(0xFFEFE7D7),
      onSecondaryContainer: darkColor,
      primaryContainer: primaryGreen,
      onPrimaryContainer: Colors.white,
      outline: const Color(0xFFD8CBB0),
      outlineVariant: const Color(0xFFE7DCC6),
      onSurface: darkColor,
    );

    final baseTextTheme = ThemeData(brightness: Brightness.light).textTheme;
    // Headings carry real weight instead of Material's default medium: the
    // brand voice (see the share card and the site hero) is a heavy name
    // over a lighter supporting line, and the default scale flattened that
    // so every screen's title read the same as its body copy.
    // apply(), not GoogleFonts' text theme: the family is bundled now, so
    // nothing is fetched and nothing can silently fall back.
    final cairoTextTheme = baseTextTheme
        .apply(fontFamily: 'IBM Plex Sans Arabic')
        .copyWith(
      headlineLarge: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', 
          fontSize: 30, fontWeight: FontWeight.w700, color: darkColor),
      headlineMedium: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', 
          fontSize: 25, fontWeight: FontWeight.w700, color: darkColor),
      headlineSmall: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', 
          fontSize: 21, fontWeight: FontWeight.w700, color: darkColor),
      titleLarge: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', 
          fontSize: 19, fontWeight: FontWeight.w700, color: darkColor),
      titleMedium: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', 
          fontSize: 16.5, fontWeight: FontWeight.w700, color: darkColor),
      titleSmall: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', 
          fontSize: 14.5, fontWeight: FontWeight.w700, color: darkColor),
      bodyLarge: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 15.5, height: 1.5),
      bodyMedium: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 14, height: 1.5),
      labelLarge: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', 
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
        titleTextStyle: TextStyle(
          fontFamily: 'IBM Plex Sans Arabic',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: colorScheme.onPrimary,
        ),
      ),
      // Lower elevation with a wider, softer green-tinted shadow: the old
      // elevation 3 drew a tight dark edge that read as a hard outline on
      // the cream background. Same shape language, less weight.
      cardTheme: CardThemeData(
        // Explicit, rather than falling through to colorScheme.surface,
        // which is what made a card indistinguishable from its page.
        color: Colors.white,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: const BorderSide(color: darkColor, width: 2),
        ),
      ),
      chipTheme: const ChipThemeData(
        backgroundColor: Colors.white,
        selectedColor: accentGold,
        checkmarkColor: darkColor,
        labelStyle: TextStyle(fontFamily: 'IBM Plex Sans Arabic', color: darkColor, fontWeight: FontWeight.w600),
        shape: StadiumBorder(),
        side: BorderSide(color: darkColor, width: 2),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: accentGold,
        foregroundColor: darkColor,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: darkColor, width: 2.5),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(inputRadius),
          borderSide: const BorderSide(color: darkColor, width: 2.5),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(inputRadius),
          borderSide: const BorderSide(color: darkColor, width: 2.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(inputRadius),
          borderSide: const BorderSide(color: accentGold, width: 3.5),
        ),
      ),
      // Buttons had no theme at all, so all 19 screens fell back to
      // Material defaults while onboarding was hand-styled. These give the
      // whole app one button language: pill-shaped, Cairo, a comfortable
      // 48px minimum height for thumbs.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accentGold,
          foregroundColor: darkColor,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          side: const BorderSide(color: darkColor, width: 2.5),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: accentGold,
          foregroundColor: darkColor,
          elevation: 0,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          side: const BorderSide(color: darkColor, width: 2.5),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: darkColor,
          backgroundColor: Colors.white,
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 24),
          side: const BorderSide(color: darkColor, width: 2.5),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 15, fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: primaryGreen,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          side: const WidgetStatePropertyAll(BorderSide(color: darkColor, width: 2.5)),
          backgroundColor: WidgetStateProperty.resolveWith(
            (states) => states.contains(WidgetState.selected) ? accentGold : Colors.white,
          ),
          foregroundColor: const WidgetStatePropertyAll(darkColor),
          iconColor: const WidgetStatePropertyAll(darkColor),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontFamily: 'IBM Plex Sans Arabic', fontSize: 14, fontWeight: FontWeight.w700),
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        trackOutlineColor: const WidgetStatePropertyAll(darkColor),
        trackOutlineWidth: const WidgetStatePropertyAll(2),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected) ? accentGold : Colors.white,
        ),
        thumbColor: const WidgetStatePropertyAll(darkColor),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: const BorderSide(color: darkColor, width: 3),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(cardRadius)),
          side: BorderSide(color: darkColor, width: 3),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: primaryGreen.withValues(alpha: 0.12),
        thickness: 1,
        space: 1,
      ),
      // Green bar, not cream. The app is framed in green at the top, so a
      // pale strip along the bottom left the screen hanging. White on this
      // green is 4.72:1, and the gold indicator is the one place gold acts
      // as a fill, at a size small enough to stay an accent.
      // Cream like the header, with the heavy ink rule ShopNavBar draws along
      // the top. The chosen tab is a gold pill with an ink outline, the way the
      // landing page marks the chosen chip; every label and icon is ink.
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surfaceLight,
        indicatorColor: accentGold,
        indicatorShape: const StadiumBorder(side: BorderSide(color: darkColor, width: 2)),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        height: 68,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontFamily: 'IBM Plex Sans Arabic',
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w600,
            color: darkColor,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected) ? darkColor : darkColor.withValues(alpha: 0.75),
          ),
        ),
      ),
    );
  }
}
