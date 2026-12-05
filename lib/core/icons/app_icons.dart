import 'package:flutter/widgets.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Registri Ikon Vektor Konsisten (Lucide Icons — Tanpa Emoji).
class AppIcons {
  const AppIcons._();

  static const Map<String, IconData> _registry = {
    // Wallet Icons
    'wallet': LucideIcons.wallet,
    'banknote': LucideIcons.banknote,
    'landmark': LucideIcons.landmark,
    'smartphone': LucideIcons.smartphone,
    'creditCard': LucideIcons.creditCard,

    // Category Icons
    'utensils': LucideIcons.utensils,
    'shoppingBag': LucideIcons.shoppingBag,
    'car': LucideIcons.car,
    'zap': LucideIcons.zap,
    'briefcase': LucideIcons.briefcase,
    'film': LucideIcons.film,
    'heartPulse': LucideIcons.heartPulse,
    'graduationCap': LucideIcons.graduationCap,
    'gift': LucideIcons.gift,
    'coffee': LucideIcons.coffee,
    'handCoins': LucideIcons.handCoins,
    'receiptText': LucideIcons.receiptText,
    'house': LucideIcons.house,
    'sparkles': LucideIcons.sparkles,
    'shapes': LucideIcons.shapes,
  };

  static const List<String> walletIconKeys = [
    'wallet',
    'banknote',
    'landmark',
    'smartphone',
    'creditCard',
  ];

  static const List<String> categoryIconKeys = [
    'utensils',
    'shoppingBag',
    'car',
    'zap',
    'briefcase',
    'film',
    'heartPulse',
    'graduationCap',
    'gift',
    'coffee',
    'handCoins',
    'receiptText',
    'house',
    'sparkles',
    'shapes',
  ];

  static IconData fromKey(String key) =>
      _registry[key] ?? LucideIcons.shapes;
}
