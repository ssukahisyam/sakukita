import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'pastel_palette.dart';

class AppTheme {
  const AppTheme._();

  static ThemeData light() => _build(PastelPalette.light, Brightness.light);
  static ThemeData dark() => _build(PastelPalette.dark, Brightness.dark);

  static ThemeData _build(PastelPalette p, Brightness brightness) {
    final baseText = GoogleFonts.plusJakartaSansTextTheme().apply(
      bodyColor: p.textPrimary,
      displayColor: p.textPrimary,
    );

    TextStyle? withTabular(TextStyle? style) =>
        style?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

    final tabularTextTheme = baseText.copyWith(
      displayLarge: withTabular(baseText.displayLarge),
      displayMedium: withTabular(baseText.displayMedium),
      displaySmall: withTabular(baseText.displaySmall),
      headlineLarge: withTabular(baseText.headlineLarge),
      headlineMedium: withTabular(baseText.headlineMedium),
      headlineSmall: withTabular(baseText.headlineSmall),
      titleLarge: withTabular(baseText.titleLarge),
      titleMedium: withTabular(baseText.titleMedium),
      titleSmall: withTabular(baseText.titleSmall),
      bodyLarge: withTabular(baseText.bodyLarge),
      bodyMedium: withTabular(baseText.bodyMedium),
      bodySmall: withTabular(baseText.bodySmall),
      labelLarge: withTabular(baseText.labelLarge),
      labelMedium: withTabular(baseText.labelMedium),
      labelSmall: withTabular(baseText.labelSmall),
    );

    final colorScheme = ColorScheme(
      brightness: brightness,
      primary: p.mintAccent,
      onPrimary: p.isDark ? p.mintForeground : Colors.white,
      primaryContainer: p.mintContainer,
      onPrimaryContainer: p.mintForeground,
      secondary: p.lavenderForeground,
      onSecondary: p.isDark ? const Color(0xFF191530) : Colors.white,
      secondaryContainer: p.lavenderContainer,
      onSecondaryContainer: p.lavenderForeground,
      error: p.expenseForeground,
      onError: Colors.white,
      surface: p.card,
      onSurface: p.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: p.background,
      colorScheme: colorScheme,
      textTheme: tabularTextTheme,
      dividerColor: p.border,
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      cardTheme: CardThemeData(
        color: p.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.surfaceSecondary,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        hintStyle: TextStyle(color: p.textSecondary, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: p.mintAccent, width: 1.5),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: p.border),
        ),
      ),
      extensions: [p],
    );
  }
}
