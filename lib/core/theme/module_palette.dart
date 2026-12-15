import 'package:flutter/material.dart';

/// Each feature module has its own Nordic Pine & Warm Candlelight identity
/// color so charts, badges, and report breakdowns stay visually cohesive.
enum AppModule {
  savings(Color(0xFFC89B2B)), // Brushed Champagne Gold
  spending(Color(0xFFB93838)), // Mulled Holly Berry
  income(Color(0xFF1B6B4A)), // Deep Scandinavian Pine Sage
  report(Color(0xFFC48B28)), // Warm Candlelight Amber
  tasks(Color(0xFF285E4B)); // Forest Spruce

  const AppModule(this.seed);

  final Color seed;
}

/// Light/dark-aware tones derived directly from our curated Nordic colors.
class ModuleTone {
  const ModuleTone({
    required this.accent,
    required this.container,
    required this.onContainer,
  });

  /// Strong color for bars, highlighted values and icons on plain surfaces.
  final Color accent;

  /// Soft background for icon badges and chips.
  final Color container;

  /// Text and icon color on top of [container].
  final Color onContainer;

  static final Map<(AppModule, Brightness), ModuleTone> _cache = {};

  static ModuleTone of(BuildContext context, AppModule module) {
    final brightness = Theme.of(context).brightness;
    return _cache.putIfAbsent((module, brightness), () {
      final dark = brightness == Brightness.dark;
      final accent = dark
          ? Color.lerp(module.seed, const Color(0xFFF5E6C4), 0.34)!
          : module.seed;
      return ModuleTone(
        accent: accent,
        container: accent.withValues(alpha: dark ? 0.22 : 0.12),
        onContainer: dark
            ? Color.lerp(accent, Colors.white, 0.30)!
            : Color.lerp(module.seed, Colors.black, 0.20)!,
      );
    });
  }

  /// Tones for an arbitrary color (expense category, income type...).
  static ModuleTone fromColor(BuildContext context, Color color) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark
        ? Color.lerp(color, const Color(0xFFF5E6C4), 0.30)!
        : color;
    return ModuleTone(
      accent: accent,
      container: accent.withValues(alpha: dark ? 0.22 : 0.12),
      onContainer: dark
          ? Color.lerp(accent, Colors.white, 0.35)!
          : Color.lerp(color, Colors.black, 0.25)!,
    );
  }
}
