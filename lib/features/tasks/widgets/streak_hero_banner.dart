import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../shared/ui/nordic_christmas_effects.dart';
import 'recurring_streak_card.dart';

/// Deep Scandinavian Pine & Champagne Gold hero banner for the recurring habit
/// stack tab: pine-branch watermark, warm golden daily ring, and 3 stat slots.
class StreakHeroBanner extends StatelessWidget {
  const StreakHeroBanner({
    super.key,
    required this.totalActiveStack,
    required this.activeChainCount,
    required this.bestOverall,
    required this.totalDoneAll,
    required this.doneToday,
    required this.dueToday,
    required this.atRisk,
  });

  final int totalActiveStack;
  final int activeChainCount;
  final int bestOverall;
  final int totalDoneAll;
  final int doneToday;
  final int dueToday;
  final int atRisk;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = StreakPalette.of(context, totalActiveStack);
    final progress = dueToday == 0
        ? (totalActiveStack > 0 ? 1.0 : 0.0)
        : (doneToday / dueToday).clamp(0.0, 1.0);

    final Color accentRing = (dueToday > 0 && doneToday == dueToday)
        ? const Color(0xFF7AD9A8)
        : NordicPalette.champagneLight;

    final statusLine = atRisk > 0
        ? 'Còn $atRisk chuỗi đang chờ giữ trong hôm nay'
        : dueToday > 0 && doneToday == dueToday
        ? 'Xuất sắc! Đã giữ trọn mọi chuỗi hôm nay'
        : totalActiveStack > 0
        ? 'Phong độ ổn định · Tiếp tục duy trì nhé!'
        : 'Tick công việc đầu tiên để thắp sáng chuỗi stack';

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [NordicPalette.pineMid, NordicPalette.pineDeep],
        ),
        border: Border.all(
          color: NordicPalette.champagneGold.withValues(alpha: 0.30),
        ),
        boxShadow: [
          BoxShadow(
            color: NordicPalette.pineDeep.withValues(alpha: 0.22),
            blurRadius: 22,
            offset: const Offset(0, 10),
            spreadRadius: -6,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            const Positioned(
              top: 0,
              right: 0,
              child: PineBranchWatermark(size: 96),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  palette.icon,
                                  size: 14,
                                  color: NordicPalette.champagneLight,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    'CHUỖI TÍCH STACK',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: NordicPalette.champagneLight,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.7,
                                      fontSize: 10.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.baseline,
                              textBaseline: TextBaseline.alphabetic,
                              children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 260),
                                  child: Text(
                                    'x$totalActiveStack',
                                    key: ValueKey(totalActiveStack),
                                    style: theme.textTheme.displaySmall
                                        ?.copyWith(
                                          color: const Color(0xFFFFFDF9),
                                          fontWeight: FontWeight.w700,
                                          fontSize: 34,
                                          letterSpacing: -1.0,
                                          height: 1.0,
                                        ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Text(
                                    'tổng stack',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: const Color(0xFFFAF7F0)
                                          .withValues(alpha: 0.72),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              statusLine,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: const Color(0xFFFAF7F0)
                                    .withValues(alpha: 0.85),
                                height: 1.35,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      _CircularDailyRing(
                        progress: progress,
                        doneToday: doneToday,
                        dueToday: dueToday,
                        color: accentRing,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: NordicPalette.champagneLight.withValues(
                          alpha: 0.16,
                        ),
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _DarkStatCol(
                            icon: Icons.emoji_events_outlined,
                            iconColor: NordicPalette.champagneLight,
                            label: 'Kỷ lục',
                            value: bestOverall > 0 ? 'x$bestOverall' : '—',
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 26,
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: _DarkStatCol(
                              icon: Icons.bolt_rounded,
                              iconColor: const Color(0xFFF4A261),
                              label: 'Đang giữ',
                              value: '$activeChainCount chuỗi',
                            ),
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 26,
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 12),
                            child: _DarkStatCol(
                              icon: Icons.check_circle_outline_rounded,
                              iconColor: const Color(0xFF7AD9A8),
                              label: 'Tổng lần',
                              value: '$totalDoneAll lần',
                            ),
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
      ),
    );
  }
}

class _CircularDailyRing extends StatelessWidget {
  const _CircularDailyRing({
    required this.progress,
    required this.doneToday,
    required this.dueToday,
    required this.color,
  });

  final double progress;
  final int doneToday;
  final int dueToday;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 76,
      height: 76,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: progress),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) {
          return CustomPaint(
            painter: _RingPainter(progress: value, color: color),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    dueToday > 0 ? '$doneToday/$dueToday' : '—',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: const Color(0xFFFFFDF9),
                      fontWeight: FontWeight.w700,
                      height: 1.0,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Hôm nay',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: const Color(0xFFFAF7F0).withValues(alpha: 0.7),
                      fontSize: 9.5,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 6.0;
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.16)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (progress <= 0) return;

    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _RingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class _DarkStatCol extends StatelessWidget {
  const _DarkStatCol({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 12, color: iconColor),
            const SizedBox(width: 4),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: const Color(0xFFFAF7F0).withValues(alpha: 0.68),
                  fontSize: 10,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleSmall?.copyWith(
            color: const Color(0xFFFFFDF9),
            fontWeight: FontWeight.w700,
            fontSize: 13,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
