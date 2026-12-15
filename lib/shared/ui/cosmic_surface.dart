import 'package:flutter/material.dart';

import 'nordic_christmas_effects.dart';

/// Shared design tokens for the Nordic Pine & Warm Candlelight design system.
class CosmicTokens {
  CosmicTokens._();

  static const positiveLight = Color(0xFF1B6B4A);
  static const positiveDark = Color(0xFF52B788);

  static const negativeLight = Color(0xFFB93838);
  static const negativeDark = Color(0xFFEC7070);

  static const warningLight = Color(0xFFC49428);
  static const warningDark = Color(0xFFE5C466);

  static const infoLight = Color(0xFF215B85);
  static const infoDark = Color(0xFF6BB5E8);

  static const streakLight = Color(0xFFB93838);
  static const streakDark = Color(0xFFF08A5D);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color positive(BuildContext context) =>
      isDark(context) ? positiveDark : positiveLight;

  static Color negative(BuildContext context) =>
      isDark(context) ? negativeDark : negativeLight;

  static Color warning(BuildContext context) =>
      isDark(context) ? warningDark : warningLight;

  static Color info(BuildContext context) =>
      isDark(context) ? infoDark : infoLight;

  static Color streak(BuildContext context) =>
      isDark(context) ? streakDark : streakLight;

  static Color borderColor(BuildContext context, {double opacity = 1.0}) {
    final base = Theme.of(context).colorScheme.outlineVariant;
    return opacity >= 1.0 ? base : base.withValues(alpha: opacity);
  }
}

/// Clean warm winter-linen canvas backdrop (Ivory Snow in Light mode,
/// Deep Pine Forest in Dark mode).
class CosmicBackdrop extends StatelessWidget {
  const CosmicBackdrop({super.key, required this.child, this.showStars = false});

  final Widget child;
  final bool showStars;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: child,
    );
  }
}

/// Refined horizontal progress bar with warm-linen track and Champagne Gold or
/// Pine Green fill.
class SpectrumBar extends StatelessWidget {
  const SpectrumBar({
    super.key,
    required this.value,
    this.height = 7,
    this.color,
    this.showDot = false,
  });

  final double value;
  final double height;
  final Color? color;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final clamped = value.clamp(0.0, 1.0);
    final scheme = Theme.of(context).colorScheme;
    final fillColor = color ?? scheme.primary;
    final trackColor = CosmicTokens.isDark(context)
        ? const Color(0xFF20362B)
        : const Color(0xFFECE4D5);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final fillWidth = width * clamped;
        return SizedBox(
          height: showDot ? height + 6 : height,
          child: Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: height,
                width: width,
                decoration: BoxDecoration(
                  color: trackColor,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOutCubic,
                height: height,
                width: clamped > 0 ? fillWidth.clamp(height, width) : 0,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      fillColor,
                      Color.lerp(fillColor, NordicPalette.champagneLight, 0.25)!,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              if (showDot && clamped > 0)
                Positioned(
                  left: (fillWidth - (height + 4) / 2).clamp(
                    0.0,
                    (width - height - 4).clamp(0.0, width),
                  ),
                  child: Container(
                    width: height + 4,
                    height: height + 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFDF9),
                      shape: BoxShape.circle,
                      border: Border.all(color: fillColor, width: 2.2),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// Warm Nordic Bento KPI tile.
class CosmicMetricTile extends StatelessWidget {
  const CosmicMetricTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.caption,
    this.valueColor,
    this.iconColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? caption;
  final Color? valueColor;
  final Color? iconColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = CosmicTokens.isDark(context);
    final accent = iconColor ?? scheme.primary;

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant, width: 1),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: NordicPalette.pineDeep.withValues(alpha: 0.04),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: isDark ? 0.20 : 0.12),
                          borderRadius: BorderRadius.circular(9),
                        ),
                        child: Icon(icon, size: 15, color: accent),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                      letterSpacing: -0.5,
                      color: valueColor ?? scheme.onSurface,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  if (caption != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      caption!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontSize: 11.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Warm ivory Nordic bottom sheet with a delicate Champagne Gold shimmer line
/// along the top curve (matching the right screen of Concept 1).
class CosmicGlassSheet extends StatelessWidget {
  const CosmicGlassSheet({
    super.key,
    required this.child,
    this.padding,
    this.includeKeyboardInset = true,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final bool includeKeyboardInset;

  @override
  Widget build(BuildContext context) {
    final isDark = CosmicTokens.isDark(context);
    final bottomInset = includeKeyboardInset
        ? MediaQuery.of(context).viewInsets.bottom
        : 0.0;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF13221B) : const Color(0xFFFFFDF9),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(
          color: NordicPalette.champagneGold.withValues(
            alpha: isDark ? 0.38 : 0.45,
          ),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0E1F17).withValues(
              alpha: isDark ? 0.55 : 0.16,
            ),
            blurRadius: 28,
            offset: const Offset(0, -6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(27)),
        child: SafeArea(
          top: false,
          child: Padding(
            padding:
                padding ??
                EdgeInsets.fromLTRB(20, 14, 20, 20 + bottomInset),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Warm Nordic elevated modal dialog framed with a subtle Champagne Gold rim.
class CosmicGlassDialog extends StatelessWidget {
  const CosmicGlassDialog({
    super.key,
    required this.title,
    required this.content,
    required this.actions,
    this.icon,
    this.iconColor,
  });

  final String title;
  final Widget content;
  final List<Widget> actions;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = CosmicTokens.isDark(context);
    final accent = iconColor ?? scheme.primary;

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF15261E) : const Color(0xFFFFFDF9),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: NordicPalette.champagneGold.withValues(
              alpha: isDark ? 0.40 : 0.45,
            ),
            width: 1.1,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0E1F17).withValues(
                alpha: isDark ? 0.55 : 0.15,
              ),
              blurRadius: 28,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: isDark ? 0.20 : 0.11),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(icon, color: accent, size: 24),
              ),
              const SizedBox(height: 14),
            ],
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            DefaultTextStyle(
              style: theme.textTheme.bodyMedium!.copyWith(
                color: scheme.onSurfaceVariant,
                height: 1.45,
              ),
              textAlign: TextAlign.center,
              child: content,
            ),
            const SizedBox(height: 22),
            Row(
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(child: actions[i]),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Presents a Nordic warm-ivory bottom sheet with a pine-tinted dark scrim.
Future<T?> showCosmicBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = true,
}) {
  final isDark = CosmicTokens.isDark(context);
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xFF0E1F17).withValues(
      alpha: isDark ? 0.68 : 0.44,
    ),
    elevation: 0,
    builder: builder,
  );
}
