import 'package:flutter/material.dart';

enum AppThemeColor { green, blue, purple }

class ThemeState {
  final ThemeMode mode;
  final AppThemeColor color;
  final bool festiveEffects;

  ThemeState({
    required this.mode,
    required this.color,
    this.festiveEffects = true,
  });

  Color get getColorPrimary {
    switch (color) {
      case AppThemeColor.green:
        return const Color(0xFF143628); // Deep Scandinavian Pine
      case AppThemeColor.blue:
        return const Color(0xFF1E4976); // Nordic Winter Fjord
      case AppThemeColor.purple:
        return const Color(0xFF8C2D3B); // Mulled Holiday Berry
    }
  }

  Color get getColorSecondary {
    switch (color) {
      case AppThemeColor.green:
        return const Color(0xFFD4AF37); // Champagne Candlelight Gold
      case AppThemeColor.blue:
        return const Color(0xFFD4AF37);
      case AppThemeColor.purple:
        return const Color(0xFFE5C07B);
    }
  }
}
