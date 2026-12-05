import 'package:flutter/material.dart';

/// Luxury Botanical palette derived from the supplied brand identity.
/// Text/action shades are darkened variants that meet WCAG AA on cream/white;
/// the lighter rose remains available for decorative fills only.
abstract final class AppColors {
  // Approved Botanical Atelier tokens (see design_handoff/DESIGN.md).
  static const Color cream = Color(0xFFFBF9F4);
  static const Color rose = Color(0xFFFCDBD8);
  static const Color roseInk = Color(0xFF3F2B29);
  static const Color sage = Color(0xFF4E6354);
  static const Color ink = Color(0xFF1B1C19);
  static const Color white = Color(0xFFFFFFFF);
  static const Color blush = Color(0xFFFCDBD8);
  static const Color sand = Color(0xFFE4E2DD);
  // Darkened from #737973 to reach WCAG AA (4.5:1) on cream, white and
  // surfaceLow; the original shade only reached 4.02:1 on surfaceLow.
  static const Color muted = Color(0xFF6B716B);
  static const Color star = Color(0xFFD9822B);
  static const Color danger = Color(0xFFBA1A1A);
  static const Color success = Color(0xFF4B7A58);

  // Extended approved tokens.
  static const Color surfaceLow = Color(0xFFF5F3EE);
  static const Color surfaceContainer = Color(0xFFF0EEE9);
  static const Color forest = Color(0xFF1F3427);
  static const Color forestDark = Color(0xFF1B3024);
  static const Color forestDeep = Color(0xFF0F1C15);
  static const Color sageFoliage = Color(0xFF718776);
  static const Color gold = Color(0xFFD4AF37);
  static const Color goldLight = Color(0xFFFCEFD2);
  static const Color tertiary = Color(0xFF3F2B29);
  static const Color primaryContainer = Color(0xFF354B3D);
  static const Color secondaryContainer = Color(0xFFD1E9D5);

  static const Color darkCanvas = Color(0xFF171B18);
  static const Color darkSurface = Color(0xFF232A24);
  static const Color darkOutline = Color(0xFF3A443A);
  static const Color darkText = Color(0xFFF2EFE8);
  static const Color darkMuted = Color(0xFFB8BDB3);
  static const Color darkSage = Color(0xFFB4CDBA);

  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFFFFFFFF), cream],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

class AppTheme {
  const AppTheme._();

  static const TextStyle _body = TextStyle(
    fontFamily: 'IBMPlexSansArabic',
    fontFamilyFallback: <String>['Plus Jakarta Sans'],
  );
  static const TextStyle _display = TextStyle(
    fontFamily: 'IBMPlexSansArabic',
    fontFamilyFallback: <String>['Plus Jakarta Sans'],
  );

  static ThemeData get light {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.forest,
          brightness: Brightness.light,
        ).copyWith(
          primary: AppColors.forest,
          onPrimary: AppColors.white,
          primaryContainer: AppColors.primaryContainer,
          onPrimaryContainer: const Color(0xFFA2BAA8),
          secondary: AppColors.sageFoliage,
          onSecondary: AppColors.white,
          secondaryContainer: AppColors.secondaryContainer,
          onSecondaryContainer: const Color(0xFF0C1F13),
          tertiary: AppColors.tertiary,
          onTertiary: AppColors.white,
          surface: AppColors.cream,
          onSurface: AppColors.ink,
          surfaceTint: AppColors.sageFoliage,
          outline: AppColors.muted,
          outlineVariant: AppColors.sand,
          error: AppColors.danger,
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.cream,
      fontFamily: _body.fontFamily,
      textTheme: TextTheme(
        displayLarge: _display.copyWith(
          fontSize: 32,
          height: 1.25,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        displayMedium: _display.copyWith(
          fontSize: 26,
          height: 1.31,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
        ),
        headlineMedium: _display.copyWith(
          fontSize: 20,
          height: 1.4,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
        titleLarge: _display.copyWith(
          fontSize: 18,
          height: 1.44,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
        titleMedium: _body.copyWith(
          fontSize: 16,
          height: 1.5,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
        bodyLarge: _body.copyWith(
          fontSize: 16,
          height: 1.625,
          color: AppColors.ink,
        ),
        bodyMedium: _body.copyWith(
          fontSize: 14,
          height: 1.57,
          color: AppColors.ink,
        ),
        bodySmall: _body.copyWith(fontSize: 12, color: AppColors.muted),
        // labelLarge is used for ordinary labels on cards and tiles, not only
        // on primary buttons. `onPrimary` is white here and produced
        // unreadable text (1.11:1) on light surfaces. Buttons set their own
        // foreground color through their themes.
        labelLarge: _body.copyWith(
          fontSize: 14,
          height: 1.43,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.cream,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.ink),
        titleTextStyle: _display.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: AppColors.sand.withValues(alpha: 0.7)),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.forest,
          foregroundColor: AppColors.white,
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: const StadiumBorder(),
          textStyle: _body.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.forest,
          foregroundColor: AppColors.white,
          minimumSize: const Size.fromHeight(52),
          shape: const StadiumBorder(),
          textStyle: _body.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.forest,
          side: const BorderSide(color: AppColors.sageFoliage, width: 1.5),
          minimumSize: const Size.fromHeight(52),
          shape: const StadiumBorder(),
          textStyle: _body.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 14,
        ),
        hintStyle: _body.copyWith(color: AppColors.muted, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.sand),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.sand),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.sageFoliage,
            width: 1.5,
          ),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.white,
        selectedItemColor: AppColors.forest,
        unselectedItemColor: AppColors.muted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: _body.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: _body.copyWith(fontSize: 12),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.white,
        indicatorColor: AppColors.blush,
        labelTextStyle: WidgetStatePropertyAll(_body.copyWith(fontSize: 12)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.white,
        selectedColor: AppColors.forest,
        side: const BorderSide(color: AppColors.sand),
        shape: const StadiumBorder(),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.sand,
        thickness: 1,
        space: 24,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.gold,
      ),
    );
  }

  static ThemeData get dark {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: AppColors.forest,
          brightness: Brightness.dark,
        ).copyWith(
          primary: AppColors.darkSage,
          onPrimary: AppColors.darkCanvas,
          secondary: AppColors.blush,
          onSecondary: AppColors.darkCanvas,
          tertiary: const Color(0xFF9CC3DA),
          surface: AppColors.darkSurface,
          onSurface: AppColors.darkText,
          surfaceTint: Colors.transparent,
          error: const Color(0xFFFFB4AB),
        );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.darkCanvas,
      fontFamily: _body.fontFamily,
      textTheme: TextTheme(
        displayLarge: _display.copyWith(
          fontSize: 32,
          height: 1.25,
          fontWeight: FontWeight.w700,
          color: AppColors.darkText,
        ),
        displayMedium: _display.copyWith(
          fontSize: 26,
          height: 1.31,
          fontWeight: FontWeight.w700,
          color: AppColors.darkText,
        ),
        headlineMedium: _display.copyWith(
          fontSize: 20,
          height: 1.4,
          fontWeight: FontWeight.w600,
          color: AppColors.darkText,
        ),
        titleLarge: _display.copyWith(
          fontSize: 18,
          height: 1.44,
          fontWeight: FontWeight.w600,
          color: AppColors.darkText,
        ),
        titleMedium: _body.copyWith(
          fontSize: 16,
          height: 1.5,
          fontWeight: FontWeight.w600,
          color: AppColors.darkText,
        ),
        bodyLarge: _body.copyWith(
          fontSize: 16,
          height: 1.625,
          color: AppColors.darkText,
        ),
        bodyMedium: _body.copyWith(
          fontSize: 14,
          height: 1.57,
          color: AppColors.darkText,
        ),
        bodySmall: _body.copyWith(fontSize: 12, color: AppColors.darkMuted),
        labelLarge: _body.copyWith(
          fontSize: 14,
          height: 1.43,
          fontWeight: FontWeight.w600,
          color: AppColors.darkText,
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.darkCanvas,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.darkText),
        titleTextStyle: _display.copyWith(
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.darkText,
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.darkSurface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppColors.darkOutline),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.darkSage,
          foregroundColor: AppColors.darkCanvas,
          minimumSize: const Size.fromHeight(52),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 24),
          shape: const StadiumBorder(),
          textStyle: _body.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.darkSage,
          foregroundColor: AppColors.darkCanvas,
          minimumSize: const Size.fromHeight(52),
          shape: const StadiumBorder(),
          textStyle: _body.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.darkSage,
          side: const BorderSide(color: AppColors.darkSage, width: 1.5),
          minimumSize: const Size.fromHeight(52),
          shape: const StadiumBorder(),
          textStyle: _body.copyWith(fontSize: 14, fontWeight: FontWeight.w600),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.darkSurface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 18,
          vertical: 14,
        ),
        hintStyle: _body.copyWith(color: AppColors.darkMuted, fontSize: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.darkOutline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.darkOutline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.darkSage, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: Color(0xFFFFB4AB)),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: AppColors.darkSurface,
        selectedItemColor: AppColors.darkSage,
        unselectedItemColor: AppColors.darkMuted,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
        selectedLabelStyle: _body.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: _body.copyWith(fontSize: 12),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.darkSurface,
        indicatorColor: scheme.secondaryContainer,
        labelTextStyle: WidgetStatePropertyAll(_body.copyWith(fontSize: 12)),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.darkSurface,
        selectedColor: AppColors.darkSage,
        side: const BorderSide(color: AppColors.darkOutline),
        shape: const StadiumBorder(),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.darkOutline,
        thickness: 1,
        space: 24,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.gold,
      ),
    );
  }
}

/// Theme-aware chrome colors for surfaces that float above the page
/// (bottom action bars, sheets). Light mode keeps the approved palette;
/// dark mode swaps in the dark surface instead of a white panel.
extension AppSurfaceColors on BuildContext {
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;

  Color get elevatedSurface =>
      isDarkMode ? AppColors.darkSurface : AppColors.white;

  Color get chromeShadow => isDarkMode
      ? Colors.black.withValues(alpha: 0.45)
      : AppColors.ink.withValues(alpha: 0.08);
}

/// Theme-aware foregrounds for the few places that sit on a neutral surface
/// instead of a branded dark panel. Using the raw light tokens there made
/// secondary text unreadable in dark mode.
extension AppContrastColors on BuildContext {
  Color get mutedText =>
      isDarkMode ? AppColors.darkMuted : AppColors.muted;

  Color get primaryText =>
      isDarkMode ? AppColors.darkText : AppColors.ink;

  Color get accentText =>
      isDarkMode ? AppColors.darkSage : AppColors.forestDark;

  /// Background used for quiet tiled surfaces (quick actions, chips).
  Color get subtleSurface =>
      isDarkMode ? AppColors.darkSurface : AppColors.surfaceLow;
}
