import 'package:flutter/material.dart';

import '../../../shared/ui/nordic_christmas_effects.dart';

/// Nordic drag handle and title header shown at the top of bottom sheets.
class SheetHeader extends StatelessWidget {
  const SheetHeader({super.key, required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: NordicPalette.champagneGold.withValues(alpha: 0.45),
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (isFestiveEnabled(context)) ...[
              const SizedBox(width: 6),
              const FestiveHollyMark(size: 22),
            ],
          ],
        ),
      ],
    );
  }
}
