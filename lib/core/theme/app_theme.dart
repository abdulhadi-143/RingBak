import 'package:flutter/material.dart';

/// RingBak editorial transit system (pack): warm paper, cobalt brand,
/// transit-orange [signal] strictly for live telemetry and the
/// approaching ring. Space Grotesk display / Inter body (family names;
/// system fallback until font assets are bundled).
abstract final class AppTheme {
  static const Color paper = Color(0xFFF4F1EA);
  static const Color ink = Color(0xFF0F1419);
  static const Color darkPaper = Color(0xFFEEF2F5);
  static const Color darkInk = Color(0xFF0B0E12);
  static const Color signal = Color(0xFFFF5A1F);
  static const Color darkSignal = Color(0xFFFF6B35);
  static const Color brand = Color(0xFF0F4C81);
  static const Color darkBrand = Color(0xFF2E7BC4);
  static Color brandOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkBrand : brand;
  static Color signalOf(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? darkSignal : signal;

  static const Color lightBackground = paper;
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightBorder = Color(0x240F1419);
  static const Color darkBackground = darkInk;
  static const Color darkSurface = Color(0xFF131820);
  static const Color darkBorder = Color(0x29EEF2F5);

  /// Sharp editorial corners; pills are for floating controls only.
  static const double cardRadius = 14.0;

  /// Theme-aware structural foreground (ink on paper, paper on ink).
  static Color foreground(BuildContext context) =>
      Theme.of(context).colorScheme.onSurface;

  /// Extreme scale contrast: one huge readout per view (44-56),
  /// tiny tracked metadata (10-12), no medium filler sizes.
  static TextTheme _buildTextTheme(TextTheme base) {
    return base.copyWith(
      displayLarge: base.displayLarge?.copyWith(
        fontFamily: 'Space Grotesk',
        fontSize: 56,
        fontWeight: FontWeight.w800,
        height: 0.95,
        letterSpacing: -2.4,
      ),
      displayMedium: base.displayMedium?.copyWith(
        fontFamily: 'Space Grotesk',
        fontSize: 48,
        fontWeight: FontWeight.w800,
        height: 0.95,
        letterSpacing: -2,
      ),
      displaySmall: base.displaySmall?.copyWith(
        fontFamily: 'Space Grotesk',
        fontSize: 44,
        fontWeight: FontWeight.w800,
        height: 0.98,
        letterSpacing: -1.8,
      ),
      headlineSmall: base.headlineSmall?.copyWith(
        fontFamily: 'Space Grotesk',
        fontSize: 44,
        fontWeight: FontWeight.w800,
        height: 0.98,
        letterSpacing: -1.8,
      ),
      titleLarge: base.titleLarge?.copyWith(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        height: 1.2,
        letterSpacing: 1.4,
      ),
      titleMedium: base.titleMedium?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w800,
        height: 1.2,
        letterSpacing: 1.2,
      ),
      titleSmall: base.titleSmall?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w800,
        height: 1.2,
        letterSpacing: 1.6,
      ),
      bodyLarge: base.bodyLarge?.copyWith(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        height: 1.45,
        letterSpacing: 0.4,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        fontSize: 11,
        fontWeight: FontWeight.w500,
        height: 1.45,
        letterSpacing: 0.4,
      ),
      labelSmall: base.labelSmall?.copyWith(
        fontSize: 10,
        fontWeight: FontWeight.w800,
        height: 1.3,
        letterSpacing: 1.6,
      ),
    );
  }

  static ThemeData _theme({
    required Brightness brightness,
    required Color background,
    required Color foreground,
    required Color border,
    required Color brandColor,
    required Color surfaceColor,
  }) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: brandColor,
      onPrimary: const Color(0xFFFFFFFF),
      secondary: brandColor,
      onSecondary: background,
      error: foreground,
      onError: background,
      surface: surfaceColor,
      onSurface: foreground,
      onSurfaceVariant: foreground.withValues(alpha: 0.58),
      outline: border,
      outlineVariant: border,
    );
    final base = brightness == Brightness.dark
        ? ThemeData.dark()
        : ThemeData.light();
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      textTheme: _buildTextTheme(base.textTheme),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: foreground,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.8,
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceColor,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          side: BorderSide(color: border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: brandColor,
          foregroundColor: const Color(0xFFFFFFFF),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: foreground,
          side: BorderSide(color: border),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: background,
        selectedColor: brandColor,
        labelStyle: TextStyle(color: foreground, fontSize: 11),
        secondaryLabelStyle: TextStyle(color: background, fontSize: 11),
        side: BorderSide(color: border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          backgroundColor: background,
          foregroundColor: foreground,
          selectedBackgroundColor: brandColor,
          selectedForegroundColor: const Color(0xFFFFFFFF),
          side: BorderSide(color: border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(999),
          ),
          textStyle: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: background,
        indicatorColor: brandColor,
        elevation: 0,
        labelTextStyle: WidgetStatePropertyAll(
          TextStyle(
            color: foreground,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.2,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(color: border, thickness: 1),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          borderSide: BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          borderSide: BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(cardRadius),
          borderSide: BorderSide(color: foreground),
        ),
      ),
    );
  }

  static ThemeData get light => _theme(
        brightness: Brightness.light,
        background: paper,
        foreground: ink,
        border: lightBorder,
        brandColor: brand,
        surfaceColor: lightSurface,
      );

  static ThemeData get dark => _theme(
        brightness: Brightness.dark,
        background: darkInk,
        foreground: darkPaper,
        border: darkBorder,
        brandColor: darkBrand,
        surfaceColor: darkSurface,
      );
}
