import 'package:flutter/material.dart';

@immutable
class BadgeColorPair {
  final Color background;
  final Color foreground;
  final String keyHex;

  const BadgeColorPair({
    required this.background,
    required this.foreground,
    required this.keyHex,
  });
}

@immutable
class PastelPalette extends ThemeExtension<PastelPalette> {
  final bool isDark;
  final Color background;
  final Color card;
  final Color surfaceSecondary;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;

  final Color mintContainer;
  final Color mintForeground;
  final Color mintAccent;

  final Color lavenderContainer;
  final Color lavenderForeground;

  final Color incomeContainer;
  final Color incomeForeground;

  final Color expenseContainer;
  final Color expenseForeground;

  final Color transferContainer;
  final Color transferForeground;

  final Color warningContainer;
  final Color warningForeground;

  const PastelPalette({
    required this.isDark,
    required this.background,
    required this.card,
    required this.surfaceSecondary,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.mintContainer,
    required this.mintForeground,
    required this.mintAccent,
    required this.lavenderContainer,
    required this.lavenderForeground,
    required this.incomeContainer,
    required this.incomeForeground,
    required this.expenseContainer,
    required this.expenseForeground,
    required this.transferContainer,
    required this.transferForeground,
    required this.warningContainer,
    required this.warningForeground,
  });

  static const light = PastelPalette(
    isDark: false,
    background: Color(0xFFFAF9F6),
    card: Color(0xFFFFFFFF),
    surfaceSecondary: Color(0xFFF1F3F8),
    border: Color(0xFFE6E9F0),
    textPrimary: Color(0xFF1E2430),
    textSecondary: Color(0xFF687082),
    mintContainer: Color(0xFFA8E6CF),
    mintForeground: Color(0xFF144D38),
    mintAccent: Color(0xFF3D9A79),
    lavenderContainer: Color(0xFFE4DFFC),
    lavenderForeground: Color(0xFF5143B8),
    incomeContainer: Color(0xFFE2F7EC),
    incomeForeground: Color(0xFF267E5B),
    expenseContainer: Color(0xFFFFE8EA),
    expenseForeground: Color(0xFFCC525F),
    transferContainer: Color(0xFFE3F2FD),
    transferForeground: Color(0xFF3B78C2),
    warningContainer: Color(0xFFFFF3D6),
    warningForeground: Color(0xFFB87A14),
  );

  static const dark = PastelPalette(
    isDark: true,
    background: Color(0xFF12141C),
    card: Color(0xFF1B1F2B),
    surfaceSecondary: Color(0xFF252A3A),
    border: Color(0xFF2B3144),
    textPrimary: Color(0xFFF1F3F9),
    textSecondary: Color(0xFF949DB3),
    mintContainer: Color(0xFF7CE0BE),
    mintForeground: Color(0xFF0E2E22),
    mintAccent: Color(0xFF7CE0BE),
    lavenderContainer: Color(0xFF272342),
    lavenderForeground: Color(0xFFC2B8FF),
    incomeContainer: Color(0xFF183329),
    incomeForeground: Color(0xFF85E3BC),
    expenseContainer: Color(0xFF371F26),
    expenseForeground: Color(0xFFFFA4AE),
    transferContainer: Color(0xFF1C2D42),
    transferForeground: Color(0xFF90C8F8),
    warningContainer: Color(0xFF352C19),
    warningForeground: Color(0xFFF9D278),
  );

  static const List<String> memberHexKeys = [
    '#FFDCC8', // Pastel Peach
    '#D0EBFF', // Pastel Sky
    '#E9D8FD', // Pastel Lilac
    '#DCF5D6', // Pastel Pistachio
  ];

  static const List<String> selectablePastelHexes = [
    '#A8E6CF', // Mint
    '#FFDCC8', // Peach
    '#D0EBFF', // Sky
    '#E9D8FD', // Lilac
    '#FFE8EA', // Rose
    '#FFF3D6', // Butter
    '#DCF5D6', // Pistachio
    '#E4DFFC', // Lavender
  ];

  BadgeColorPair resolveBadge(String hexKey) {
    final normalized = hexKey.toUpperCase();
    switch (normalized) {
      case '#FFDCC8':
        return isDark
            ? const BadgeColorPair(
                background: Color(0xFF3D2A22),
                foreground: Color(0xFFF7B997),
                keyHex: '#FFDCC8',
              )
            : const BadgeColorPair(
                background: Color(0xFFFFDCC8),
                foreground: Color(0xFF7C3A16),
                keyHex: '#FFDCC8',
              );
      case '#D0EBFF':
      case '#E3F2FD':
        return isDark
            ? const BadgeColorPair(
                background: Color(0xFF1E3148),
                foreground: Color(0xFF95CAFA),
                keyHex: '#D0EBFF',
              )
            : const BadgeColorPair(
                background: Color(0xFFD0EBFF),
                foreground: Color(0xFF1D4F7A),
                keyHex: '#D0EBFF',
              );
      case '#E9D8FD':
      case '#E4DFFC':
        return isDark
            ? const BadgeColorPair(
                background: Color(0xFF2D2444),
                foreground: Color(0xFFCBB2FF),
                keyHex: '#E9D8FD',
              )
            : const BadgeColorPair(
                background: Color(0xFFE9D8FD),
                foreground: Color(0xFF53348A),
                keyHex: '#E9D8FD',
              );
      case '#FFE8EA':
        return BadgeColorPair(
          background: expenseContainer,
          foreground: expenseForeground,
          keyHex: '#FFE8EA',
        );
      case '#FFF3D6':
        return BadgeColorPair(
          background: warningContainer,
          foreground: warningForeground,
          keyHex: '#FFF3D6',
        );
      case '#DCF5D6':
        return isDark
            ? const BadgeColorPair(
                background: Color(0xFF1E3524),
                foreground: Color(0xFFA3E897),
                keyHex: '#DCF5D6',
              )
            : const BadgeColorPair(
                background: Color(0xFFDCF5D6),
                foreground: Color(0xFF23632B),
                keyHex: '#DCF5D6',
              );
      case '#A8E6CF':
      default:
        return BadgeColorPair(
          background: incomeContainer,
          foreground: incomeForeground,
          keyHex: '#A8E6CF',
        );
    }
  }

  @override
  PastelPalette copyWith({
    bool? isDark,
    Color? background,
    Color? card,
    Color? surfaceSecondary,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? mintContainer,
    Color? mintForeground,
    Color? mintAccent,
    Color? lavenderContainer,
    Color? lavenderForeground,
    Color? incomeContainer,
    Color? incomeForeground,
    Color? expenseContainer,
    Color? expenseForeground,
    Color? transferContainer,
    Color? transferForeground,
    Color? warningContainer,
    Color? warningForeground,
  }) {
    return PastelPalette(
      isDark: isDark ?? this.isDark,
      background: background ?? this.background,
      card: card ?? this.card,
      surfaceSecondary: surfaceSecondary ?? this.surfaceSecondary,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      mintContainer: mintContainer ?? this.mintContainer,
      mintForeground: mintForeground ?? this.mintForeground,
      mintAccent: mintAccent ?? this.mintAccent,
      lavenderContainer: lavenderContainer ?? this.lavenderContainer,
      lavenderForeground: lavenderForeground ?? this.lavenderForeground,
      incomeContainer: incomeContainer ?? this.incomeContainer,
      incomeForeground: incomeForeground ?? this.incomeForeground,
      expenseContainer: expenseContainer ?? this.expenseContainer,
      expenseForeground: expenseForeground ?? this.expenseForeground,
      transferContainer: transferContainer ?? this.transferContainer,
      transferForeground: transferForeground ?? this.transferForeground,
      warningContainer: warningContainer ?? this.warningContainer,
      warningForeground: warningForeground ?? this.warningForeground,
    );
  }

  @override
  PastelPalette lerp(ThemeExtension<PastelPalette>? other, double t) {
    if (other is! PastelPalette) return this;
    return PastelPalette(
      isDark: t < 0.5 ? isDark : other.isDark,
      background: Color.lerp(background, other.background, t)!,
      card: Color.lerp(card, other.card, t)!,
      surfaceSecondary: Color.lerp(surfaceSecondary, other.surfaceSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      mintContainer: Color.lerp(mintContainer, other.mintContainer, t)!,
      mintForeground: Color.lerp(mintForeground, other.mintForeground, t)!,
      mintAccent: Color.lerp(mintAccent, other.mintAccent, t)!,
      lavenderContainer:
          Color.lerp(lavenderContainer, other.lavenderContainer, t)!,
      lavenderForeground:
          Color.lerp(lavenderForeground, other.lavenderForeground, t)!,
      incomeContainer: Color.lerp(incomeContainer, other.incomeContainer, t)!,
      incomeForeground:
          Color.lerp(incomeForeground, other.incomeForeground, t)!,
      expenseContainer:
          Color.lerp(expenseContainer, other.expenseContainer, t)!,
      expenseForeground:
          Color.lerp(expenseForeground, other.expenseForeground, t)!,
      transferContainer:
          Color.lerp(transferContainer, other.transferContainer, t)!,
      transferForeground:
          Color.lerp(transferForeground, other.transferForeground, t)!,
      warningContainer:
          Color.lerp(warningContainer, other.warningContainer, t)!,
      warningForeground:
          Color.lerp(warningForeground, other.warningForeground, t)!,
    );
  }
}

extension PastelContextX on BuildContext {
  PastelPalette get pastel =>
      Theme.of(this).extension<PastelPalette>() ?? PastelPalette.light;
}
