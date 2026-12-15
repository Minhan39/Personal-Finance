import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'nordic_christmas_effects.dart';

/// Warm Nordic editorial column chart: highlighted bar uses a rich subtle
/// vertical sheen, inactive bars use cohesive muted warm fills, anchored by a
/// clean hairline baseline.
class MiniBarChart extends StatelessWidget {
  const MiniBarChart({
    super.key,
    required this.values,
    required this.color,
    this.highlightIndex,
    this.labels = const [],
    this.height = 76,
    this.onBarTap,
  });

  final List<double> values;
  final Color color;
  final int? highlightIndex;
  final List<String> labels;
  final double height;
  final ValueChanged<int>? onBarTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final maxValue = values.fold<double>(0, math.max);
    final muted = color.withValues(alpha: isDark ? 0.34 : 0.28);
    final empty = isDark ? const Color(0xFF20362B) : const Color(0xFFECE4D5);
    final highlightTop = Color.lerp(
      color,
      NordicPalette.champagneLight,
      isDark ? 0.24 : 0.18,
    )!;

    return Column(
      children: [
        Container(
          height: height,
          padding: const EdgeInsets.only(bottom: 1),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: scheme.outlineVariant, width: 0.9),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (var i = 0; i < values.length; i++)
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onBarTap == null ? null : () => onBarTap!(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2.5),
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: maxValue <= 0 || values[i] <= 0
                              ? 0.06
                              : math.max(values[i] / maxValue, 0.09),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeOutCubic,
                            decoration: BoxDecoration(
                              gradient: values[i] > 0 && i == highlightIndex
                                  ? LinearGradient(
                                      begin: Alignment.bottomCenter,
                                      end: Alignment.topCenter,
                                      colors: [color, highlightTop],
                                    )
                                  : null,
                              color: values[i] <= 0
                                  ? empty
                                  : i == highlightIndex
                                  ? null
                                  : muted,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                                bottom: Radius.circular(2),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        if (labels.isNotEmpty) ...[
          const SizedBox(height: 7),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: labels
                .map(
                  (label) => Text(
                    label,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }
}

/// Labelled horizontal progress bar matching the warm Nordic linen track and
/// subtle champagne-tinted sheen of [SpectrumBar].
class ProgressRow extends StatelessWidget {
  const ProgressRow({
    super.key,
    required this.label,
    required this.value,
    required this.fraction,
    required this.color,
    this.icon,
  });

  final String label;
  final String value;
  final double fraction;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final trackColor = isDark
        ? const Color(0xFF20362B)
        : const Color(0xFFECE4D5);
    final displayColor = isDark
        ? Color.lerp(color, NordicPalette.champagneLight, 0.25)!
        : color;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (icon != null) ...[
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: displayColor.withValues(alpha: isDark ? 0.20 : 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 15, color: displayColor),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              value,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        LayoutBuilder(
          builder: (context, constraints) {
            final clamped = fraction.clamp(0.0, 1.0);
            final fillWidth = constraints.maxWidth * clamped;
            return Container(
              height: 6.5,
              width: constraints.maxWidth,
              decoration: BoxDecoration(
                color: trackColor,
                borderRadius: BorderRadius.circular(999),
              ),
              alignment: Alignment.centerLeft,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 360),
                curve: Curves.easeOutCubic,
                height: 6.5,
                width: clamped > 0
                    ? fillWidth.clamp(6.5, constraints.maxWidth)
                    : 0,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      displayColor,
                      Color.lerp(
                        displayColor,
                        NordicPalette.champagneLight,
                        0.22,
                      )!,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

/// A single bar split into warm Nordic segments proportional to their values.
class SegmentedBar extends StatelessWidget {
  const SegmentedBar({super.key, required this.segments, this.height = 10});

  final List<(double, Color)> segments;
  final double height;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final visible = segments.where((segment) => segment.$1 > 0).toList();
    final total = visible.fold<double>(0, (sum, segment) => sum + segment.$1);
    final empty = isDark ? const Color(0xFF20362B) : const Color(0xFFECE4D5);

    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: SizedBox(
        height: height,
        child: total <= 0
            ? ColoredBox(color: empty)
            : Row(
                children: [
                  for (var i = 0; i < visible.length; i++) ...[
                    if (i > 0) const SizedBox(width: 2.5),
                    Expanded(
                      flex: math.max(1, (visible[i].$1 / total * 1000).round()),
                      child: ColoredBox(
                        color: isDark
                            ? Color.lerp(
                                visible[i].$2,
                                NordicPalette.champagneLight,
                                0.25,
                              )!
                            : visible[i].$2,
                      ),
                    ),
                  ],
                ],
              ),
      ),
    );
  }
}

/// Color dot, label and value; the legend for [SegmentedBar].
class LegendRow extends StatelessWidget {
  const LegendRow({
    super.key,
    required this.color,
    required this.label,
    required this.value,
  });

  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final dotColor = isDark
        ? Color.lerp(color, NordicPalette.champagneLight, 0.25)!
        : color;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}
