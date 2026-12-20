import 'dart:ui';

import 'package:flutter/material.dart';

/// RingBak v3 Editorial Design Tokens & Theme (matches index.html 1:1).
/// Strict Dart lint compliant (require_trailing_commas, zero dead null-aware).
class RingBakColors {
  const RingBakColors._();

  // Brand & Telemetry
  static const Color navy = Color(0xFF15295A);
  static const Color navyDarkMode = Color(0xFF2E7BC4);
  static const Color orange = Color(0xFFEE6C26);
  static const Color orangeDarkMode = Color(0xFFFF7838);
  static const Color liveGreen = Color(0xFF1EB854);
  static const Color liveGreenDarkMode = Color(0xFF25D366);

  // Light Editorial Porcelain Palette
  static const Color lightCanvas = Color(0xFFF4F1EA);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceSoft = Color(0xFFECE8DF);
  static const Color lightInk = Color(0xFF0F1419);
  static const Color lightInkMuted = Color(0xFF5C6268);
  static const Color lightLine = Color(0x1A0F1419);

  // Dark Editorial Obsidian Palette
  static const Color darkCanvas = Color(0xFF0B0E12);
  static const Color darkSurface = Color(0xFF131820);
  static const Color darkSurfaceSoft = Color(0xFF1D2430);
  static const Color darkInk = Color(0xFFF4F1EA);
  static const Color darkInkMuted = Color(0xFF98A2B0);
  static const Color darkLine = Color(0x1AF4F1EA);
}

class RingBakTheme {
  const RingBakTheme._();

  static ThemeData light() {
    const colorScheme = ColorScheme.light(
      primary: RingBakColors.navy,
      secondary: RingBakColors.orange,
      tertiary: RingBakColors.liveGreen,
      surface: RingBakColors.lightSurface,
      onSurface: RingBakColors.lightInk,
      onSurfaceVariant: RingBakColors.lightInkMuted,
      outline: RingBakColors.lightLine,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: RingBakColors.lightCanvas,
      fontFamily: 'Inter',
      textTheme: _buildTextTheme(
        RingBakColors.lightInk,
        RingBakColors.lightInkMuted,
      ),
      cardTheme: CardThemeData(
        color: RingBakColors.lightSurface.withValues(alpha: 0.88),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: RingBakColors.lightLine),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: RingBakColors.lightLine,
        thickness: 1,
        space: 1,
      ),
    );
  }

  static ThemeData dark() {
    const colorScheme = ColorScheme.dark(
      primary: RingBakColors.navyDarkMode,
      secondary: RingBakColors.orangeDarkMode,
      tertiary: RingBakColors.liveGreenDarkMode,
      surface: RingBakColors.darkSurface,
      onSurface: RingBakColors.darkInk,
      onSurfaceVariant: RingBakColors.darkInkMuted,
      outline: RingBakColors.darkLine,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: RingBakColors.darkCanvas,
      fontFamily: 'Inter',
      textTheme: _buildTextTheme(
        RingBakColors.darkInk,
        RingBakColors.darkInkMuted,
      ),
      cardTheme: CardThemeData(
        color: RingBakColors.darkSurface.withValues(alpha: 0.88),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: const BorderSide(color: RingBakColors.darkLine),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: RingBakColors.darkLine,
        thickness: 1,
        space: 1,
      ),
    );
  }

  static TextTheme _buildTextTheme(Color ink, Color muted) {
    return TextTheme(
      displayLarge: TextStyle(
        fontFamily: 'SpaceGrotesk',
        fontSize: 64,
        fontWeight: FontWeight.w800,
        letterSpacing: -3.2,
        height: 0.86,
        color: ink,
      ),
      headlineMedium: TextStyle(
        fontFamily: 'SpaceGrotesk',
        fontSize: 30,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.1,
        height: 1.0,
        color: ink,
      ),
      titleLarge: TextStyle(
        fontFamily: 'SpaceGrotesk',
        fontSize: 20,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
        color: ink,
      ),
      titleMedium: TextStyle(
        fontFamily: 'SpaceGrotesk',
        fontSize: 16,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
        color: ink,
      ),
      bodyMedium: TextStyle(
        fontFamily: 'Inter',
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: ink,
      ),
      labelSmall: TextStyle(
        fontFamily: 'Inter',
        fontSize: 11,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.3,
        color: muted,
      ),
    );
  }
}

/// Frosted editorial glass container matching .bottom-sheet & .map-chip.
class RingBakGlassCard extends StatelessWidget {
  const RingBakGlassCard({
    super.key,
    required this.child,
    this.borderRadius = 26,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = isDark
        ? RingBakColors.darkSurface.withValues(alpha: 0.88)
        : RingBakColors.lightSurface.withValues(alpha: 0.88);
    final border = isDark ? RingBakColors.darkLine : RingBakColors.lightLine;

    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: border),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Editorial Hero Header with oversized background watermark ("RING 01" / "FIRSAT").
class RingBakEditorialHero extends StatelessWidget {
  const RingBakEditorialHero({
    super.key,
    required this.watermark,
    required this.title,
    required this.subtitle,
    required this.badgeCount,
    required this.badgeLabel,
    this.liveDotColor = RingBakColors.liveGreen,
  });

  final String watermark;
  final String title;
  final String subtitle;
  final String badgeCount;
  final String badgeLabel;
  final Color liveDotColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 14),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: -8,
            left: -4,
            child: IgnorePointer(
              child: Text(
                watermark.toUpperCase(),
                style: theme.textTheme.displayLarge?.copyWith(
                  color: theme.colorScheme.primary.withValues(alpha: 0.09),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: liveDotColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 7),
                          Flexible(
                            child: Text(
                              subtitle,
                              style: theme.textTheme.labelSmall?.copyWith(
                                fontSize: 12,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: theme.colorScheme.onSurface,
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        badgeCount,
                        style: theme.textTheme.titleLarge?.copyWith(
                          height: 1.0,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        badgeLabel.toUpperCase(),
                        style: theme.textTheme.labelSmall?.copyWith(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Persistent Floating Pill Bottom Dock ("Ring" & "Fırsatlar").
class RingBakFloatingDock extends StatelessWidget {
  const RingBakFloatingDock({
    super.key,
    required this.selectedIndex,
    required this.onSelect,
    this.ringLabel = 'Ring',
    this.dealsLabel = 'Fırsatlar',
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final String ringLabel;
  final String dealsLabel;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 14),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: RingBakColors.lightInk.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.14),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _DockItem(
                      label: ringLabel,
                      icon: Icons.directions_bus_rounded,
                      active: selectedIndex == 0,
                      onTap: () => onSelect(0),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: _DockItem(
                      label: dealsLabel,
                      icon: Icons.local_offer_rounded,
                      active: selectedIndex == 1,
                      onTap: () => onSelect(1),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DockItem extends StatelessWidget {
  const _DockItem({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 14),
        decoration: BoxDecoration(
          color: active ? RingBakColors.orange : Colors.transparent,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 17,
              color:
                  active ? Colors.white : Colors.white.withValues(alpha: 0.68),
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'SpaceGrotesk',
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: active
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.68),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
