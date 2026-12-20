import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:ringbak/core/di/providers.dart';
import 'package:ringbak/core/router/app_router.dart';
import 'package:ringbak/core/theme/ringbak_theme.dart';
import 'package:ringbak/l10n/app_localizations.dart';

/// Root RingBak MaterialApp wired to Riverpod theme, locale, and GoRouter.
/// v3 editorial theme (porcelain/navy/orange) with Space Grotesk headings
/// and Inter body loaded via google_fonts.
class RingBakApp extends ConsumerWidget {
  const RingBakApp({super.key});

  static ThemeData _withFonts(ThemeData base) {
    final text = base.textTheme;
    TextStyle? grotesk(TextStyle? style) {
      return style == null ? null : GoogleFonts.spaceGrotesk(textStyle: style);
    }

    TextStyle? inter(TextStyle? style) {
      return style == null ? null : GoogleFonts.inter(textStyle: style);
    }

    return base.copyWith(
      textTheme: text.copyWith(
        displayLarge: grotesk(text.displayLarge),
        displayMedium: grotesk(text.displayMedium),
        displaySmall: grotesk(text.displaySmall),
        headlineLarge: grotesk(text.headlineLarge),
        headlineMedium: grotesk(text.headlineMedium),
        headlineSmall: grotesk(text.headlineSmall),
        titleLarge: grotesk(text.titleLarge),
        titleMedium: grotesk(text.titleMedium),
        titleSmall: grotesk(text.titleSmall),
        bodyLarge: inter(text.bodyLarge),
        bodyMedium: inter(text.bodyMedium),
        bodySmall: inter(text.bodySmall),
        labelLarge: inter(text.labelLarge),
        labelMedium: inter(text.labelMedium),
        labelSmall: inter(text.labelSmall),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final locale = ref.watch(localeProvider);
    final themeMode = ref.watch(themeModeProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      theme: _withFonts(RingBakTheme.light()),
      darkTheme: _withFonts(RingBakTheme.dark()),
      themeMode: themeMode,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      localeResolutionCallback: (deviceLocale, supportedLocales) {
        if (deviceLocale != null) {
          for (final supported in supportedLocales) {
            if (supported.languageCode == deviceLocale.languageCode) {
              return supported;
            }
          }
        }
        return const Locale('tr');
      },
      routerConfig: router,
    );
  }
}
