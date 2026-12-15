import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../models/task_item.dart';
import 'task_tile.dart';

/// Color styling and gradient pair for each streak count tier.
class StreakPalette {
  const StreakPalette({
    required this.accent,
    required this.secondary,
    required this.container,
    required this.onContainer,
    required this.icon,
  });

  final Color accent;
  final Color secondary;
  final Color container;
  final Color onContainer;
  final IconData icon;

  LinearGradient get gradient => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [accent, secondary],
  );

  static StreakPalette of(BuildContext context, int streak) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    if (streak <= 0) {
      return StreakPalette(
        accent: theme.colorScheme.outline,
        secondary: theme.colorScheme.outlineVariant,
        container: theme.colorScheme.surfaceContainerHighest,
        onContainer: theme.colorScheme.onSurfaceVariant,
        icon: Icons.local_fire_department_outlined,
      );
    }

    final Color seed;
    final Color second;
    final IconData icon;
    if (streak >= 30) {
      seed = const Color(0xFFB58C24); // Brushed Champagne Gold
      second = const Color(0xFFE5C466);
      icon = Icons.workspace_premium_rounded;
    } else if (streak >= 14) {
      seed = const Color(0xFF1B5E42); // Deep Scandinavian Pine
      second = const Color(0xFF2D7A59);
      icon = Icons.bolt_rounded;
    } else if (streak >= 7) {
      seed = const Color(0xFFB93838); // Mulled Holly Berry
      second = const Color(0xFFD25D55);
      icon = Icons.local_fire_department_rounded;
    } else if (streak >= 3) {
      seed = const Color(0xFFC4633B); // Warm Terracotta Candle
      second = const Color(0xFFDA8A48);
      icon = Icons.local_fire_department_rounded;
    } else {
      seed = const Color(0xFFC89B2B); // Warm Candlelight Amber
      second = const Color(0xFFE2BE60);
      icon = Icons.local_fire_department_rounded;
    }

    return StreakPalette(
      accent: seed,
      secondary: second,
      container: seed.withValues(alpha: dark ? 0.26 : 0.13),
      onContainer: dark
          ? Color.lerp(seed, Colors.white, 0.5)!
          : Color.lerp(seed, Colors.black, 0.24)!,
      icon: icon,
    );
  }
}

/// Tactile glowing pill badge showing the current stack count (e.g. "x5").
class StreakBadge extends StatelessWidget {
  const StreakBadge({
    super.key,
    required this.streak,
    this.atRisk = false,
    this.large = false,
  });

  final int streak;
  final bool atRisk;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final palette = StreakPalette.of(context, streak);
    final theme = Theme.of(context);
    final active = streak > 0;
    final label = active ? 'x$streak' : '0';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      padding: EdgeInsets.symmetric(
        horizontal: large ? 11 : 8,
        vertical: large ? 6 : 3.5,
      ),
      decoration: BoxDecoration(
        gradient: active && large ? palette.gradient : null,
        color: active && large ? null : palette.container,
        borderRadius: BorderRadius.circular(999),
        border: atRisk && !large
            ? Border.all(
                color: palette.accent.withValues(alpha: 0.75),
                width: 1.2,
              )
            : null,
        boxShadow: active && large
            ? [
                BoxShadow(
                  color: palette.accent.withValues(alpha: 0.34),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                  spreadRadius: -2,
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            palette.icon,
            size: large ? 17 : 13.5,
            color: active
                ? (large ? Colors.white : palette.accent)
                : palette.onContainer,
          ),
          SizedBox(width: large ? 4 : 2.5),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 240),
            transitionBuilder: (child, anim) => ScaleTransition(
              scale: CurvedAnimation(parent: anim, curve: Curves.easeOutBack),
              child: FadeTransition(opacity: anim, child: child),
            ),
            child: Text(
              label,
              key: ValueKey(label),
              style:
                  (large
                          ? theme.textTheme.labelLarge
                          : theme.textTheme.labelSmall)
                      ?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: active && large
                            ? Colors.white
                            : palette.onContainer,
                      ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Dribbble-inspired layered stack card for a recurring task:
/// - Up to 3 physical stack layers underneath growing with the streak
/// - Ambient tinted surface wash + crisp border
/// - Connected 7-cycle visual streak chain with pulsing "today" indicator
/// - Tactile "+ Tích stack" gradient CTA button with celebratory sparkle burst
class RecurringStreakCard extends StatefulWidget {
  const RecurringStreakCard({
    super.key,
    required this.task,
    required this.streak,
    required this.now,
    required this.nextOccurrence,
    required this.onToggle,
    required this.onTap,
  });

  final TaskItem task;
  final TaskStreak streak;
  final DateTime now;
  final DateTime? nextOccurrence;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  State<RecurringStreakCard> createState() => _RecurringStreakCardState();
}

class _RecurringStreakCardState extends State<RecurringStreakCard>
    with TickerProviderStateMixin {
  late final AnimationController _burstController;
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _burstController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    _syncPulse();
  }

  @override
  void didUpdateWidget(covariant RecurringStreakCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.streak.doneToday && widget.streak.doneToday) {
      _burstController.forward(from: 0);
    }
    _syncPulse();
  }

  void _syncPulse() {
    final shouldPulse = widget.streak.dueToday && !widget.streak.doneToday;
    if (shouldPulse && !_pulseController.isAnimating) {
      _pulseController.repeat(reverse: true);
    } else if (!shouldPulse && _pulseController.isAnimating) {
      _pulseController.stop();
      _pulseController.value = 0;
    }
  }

  @override
  void dispose() {
    _burstController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  void _handleToggle() {
    if (!widget.streak.doneToday) {
      _burstController.forward(from: 0);
    }
    widget.onToggle();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final streak = widget.streak;
    final task = widget.task;
    final palette = StreakPalette.of(context, streak.current);
    final muted = scheme.onSurfaceVariant;

    final stackLayers = streak.current >= 7
        ? 3
        : streak.current >= 3
        ? 2
        : streak.current >= 1
        ? 1
        : 0;

    final progress = streak.nextMilestone == 0
        ? 1.0
        : (streak.current / streak.nextMilestone).clamp(0.0, 1.0);

    final bottomPadding = switch (stackLayers) {
      3 => 20.0,
      2 => 16.0,
      1 => 12.0,
      _ => 10.0,
    };

    final surfaceBase = dark
        ? scheme.surfaceContainerLow
        : Color.lerp(scheme.surface, Colors.white, 0.7)!;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomPadding),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Physical stacked layers beneath the card (grow as streak builds).
          if (stackLayers >= 3)
            _StackLayerShadow(
              inset: 20,
              offsetY: -13,
              color: palette.secondary.withValues(alpha: dark ? 0.16 : 0.14),
            ),
          if (stackLayers >= 2)
            _StackLayerShadow(
              inset: 13,
              offsetY: -8.5,
              color: palette.accent.withValues(alpha: dark ? 0.22 : 0.18),
            ),
          if (stackLayers >= 1)
            _StackLayerShadow(
              inset: 6,
              offsetY: -4.2,
              color: palette.accent.withValues(alpha: dark ? 0.30 : 0.24),
            ),

          // Main card surface.
          AnimatedContainer(
            duration: const Duration(milliseconds: 280),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              color: surfaceBase,
              border: Border.all(
                color: streak.doneToday
                    ? palette.accent.withValues(alpha: dark ? 0.45 : 0.35)
                    : streak.atRisk
                    ? palette.accent.withValues(alpha: dark ? 0.55 : 0.45)
                    : scheme.outlineVariant.withValues(alpha: 0.45),
                width: streak.doneToday || streak.atRisk ? 1.25 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color:
                      (streak.current > 0
                              ? palette.accent
                              : scheme.shadow)
                          .withValues(alpha: dark ? 0.18 : 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                  spreadRadius: -4,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: widget.onTap,
                  child: Stack(
                    children: [
                      // Soft corner ambient tint matching streak tier.
                      if (streak.current > 0)
                        Positioned(
                          top: -40,
                          right: -30,
                          child: IgnorePointer(
                            child: Container(
                              width: 135,
                              height: 135,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    palette.accent.withValues(
                                      alpha: dark ? 0.18 : 0.12,
                                    ),
                                    palette.accent.withValues(alpha: 0),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header row: icon badge, title + schedule + tier, flame pill.
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _TierAvatar(
                                  palette: palette,
                                  active: streak.current > 0,
                                  doneToday: streak.doneToday,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        task.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: theme.textTheme.titleMedium
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                              letterSpacing: -0.2,
                                              height: 1.2,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.schedule_rounded,
                                                size: 13,
                                                color: muted,
                                              ),
                                              const SizedBox(width: 3),
                                              Text(
                                                task.scheduleLabel(),
                                                style: theme
                                                    .textTheme
                                                    .bodySmall
                                                    ?.copyWith(color: muted),
                                              ),
                                            ],
                                          ),
                                          if (streak.current > 0)
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 7,
                                                    vertical: 2,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: palette.container,
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                streak.tierLabel,
                                                style: theme
                                                    .textTheme
                                                    .labelSmall
                                                    ?.copyWith(
                                                      fontSize: 10,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color:
                                                          palette.onContainer,
                                                    ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StreakBadge(
                                  streak: streak.current,
                                  atRisk: streak.atRisk,
                                  large: true,
                                ),
                              ],
                            ),

                            // 7-cycle recessed stack chain tray.
                            if (streak.recentSlots.isNotEmpty) ...[
                              const SizedBox(height: 14),
                              Container(
                                padding: const EdgeInsets.fromLTRB(
                                  10,
                                  10,
                                  10,
                                  8,
                                ),
                                decoration: BoxDecoration(
                                  color: scheme.surfaceContainerHighest
                                      .withValues(alpha: dark ? 0.38 : 0.45),
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                child: _StreakChainBar(
                                  slots: streak.recentSlots,
                                  repeat: task.repeat,
                                  palette: palette,
                                  pulseAnimation: _pulseController,
                                ),
                              ),
                            ],

                            const SizedBox(height: 14),

                            // Bottom action bar: milestone progress on left + tactile CTA button on right.
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(
                                            'Mốc x${streak.nextMilestone}',
                                            style: theme.textTheme.labelSmall
                                                ?.copyWith(
                                                  fontWeight: FontWeight.w700,
                                                  color: streak.current > 0
                                                      ? palette.onContainer
                                                      : muted,
                                                ),
                                          ),
                                          const SizedBox(width: 6),
                                          Flexible(
                                            child: Text(
                                              streak.best > 0
                                                  ? '· Kỷ lục x${streak.best}'
                                                  : widget.nextOccurrence !=
                                                        null
                                                  ? '· ${taskWhenLabel(widget.nextOccurrence!, widget.now)}'
                                                  : '· Đã kết thúc',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.labelSmall
                                                  ?.copyWith(color: muted),
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 6),
                                      ClipRRect(
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                        child: SizedBox(
                                          height: 6,
                                          child: Stack(
                                            children: [
                                              Container(
                                                color: scheme
                                                    .surfaceContainerHighest,
                                              ),
                                              TweenAnimationBuilder<double>(
                                                tween: Tween<double>(
                                                  end: progress,
                                                ),
                                                duration: const Duration(
                                                  milliseconds: 420,
                                                ),
                                                curve: Curves.easeOutCubic,
                                                builder: (context, value, _) =>
                                                    FractionallySizedBox(
                                                      widthFactor: value,
                                                      alignment:
                                                          Alignment.centerLeft,
                                                      child: Container(
                                                        decoration:
                                                            BoxDecoration(
                                                              gradient:
                                                                  streak.current >
                                                                      0
                                                                  ? palette
                                                                        .gradient
                                                                  : null,
                                                              color:
                                                                  streak.current >
                                                                      0
                                                                  ? null
                                                                  : scheme
                                                                        .outlineVariant,
                                                              borderRadius:
                                                                  BorderRadius.circular(
                                                                    999,
                                                                  ),
                                                            ),
                                                      ),
                                                    ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 12),
                                _SparkleCheckInButton(
                                  checked: streak.doneToday,
                                  atRisk: streak.atRisk,
                                  palette: palette,
                                  burstAnimation: _burstController,
                                  onTap: _handleToggle,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StackLayerShadow extends StatelessWidget {
  const _StackLayerShadow({
    required this.inset,
    required this.offsetY,
    required this.color,
  });

  final double inset;
  final double offsetY;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: inset,
      right: inset,
      bottom: offsetY,
      height: 24,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
        ),
      ),
    );
  }
}

class _TierAvatar extends StatelessWidget {
  const _TierAvatar({
    required this.palette,
    required this.active,
    required this.doneToday,
  });

  final StreakPalette palette;
  final bool active;
  final bool doneToday;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        gradient: doneToday ? palette.gradient : null,
        color: doneToday ? null : palette.container,
        borderRadius: BorderRadius.circular(14),
        boxShadow: doneToday
            ? [
                BoxShadow(
                  color: palette.accent.withValues(alpha: 0.32),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                  spreadRadius: -2,
                ),
              ]
            : null,
      ),
      child: Icon(
        doneToday ? Icons.check_rounded : palette.icon,
        size: 22,
        color: doneToday
            ? Colors.white
            : active
            ? palette.accent
            : palette.onContainer,
      ),
    );
  }
}

/// Pill CTA button ("+ Tích stack" / "Đã tích ✓") with animated sparkle burst.
class _SparkleCheckInButton extends StatelessWidget {
  const _SparkleCheckInButton({
    required this.checked,
    required this.atRisk,
    required this.palette,
    required this.burstAnimation,
    required this.onTap,
  });

  final bool checked;
  final bool atRisk;
  final StreakPalette palette;
  final Animation<double> burstAnimation;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final activeAccent = palette.accent == theme.colorScheme.outline
        ? theme.colorScheme.primary
        : palette.accent;
    final activeSecondary = palette.accent == theme.colorScheme.outline
        ? Color.lerp(theme.colorScheme.primary, Colors.orange, 0.35)!
        : palette.secondary;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        IgnorePointer(
          child: AnimatedBuilder(
            animation: burstAnimation,
            builder: (context, _) {
              if (burstAnimation.value == 0 || burstAnimation.value == 1) {
                return const SizedBox.shrink();
              }
              return CustomPaint(
                size: const Size(124, 56),
                painter: _SparkleBurstPainter(
                  progress: burstAnimation.value,
                  primary: activeAccent,
                  secondary: activeSecondary,
                ),
              );
            },
          ),
        ),
        Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(999),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: checked
                    ? null
                    : LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [activeAccent, activeSecondary],
                      ),
                color: checked ? palette.container : null,
                border: checked
                    ? Border.all(
                        color: activeAccent.withValues(alpha: 0.45),
                        width: 1,
                      )
                    : null,
                boxShadow: checked
                    ? null
                    : [
                        BoxShadow(
                          color: activeAccent.withValues(alpha: 0.34),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                          spreadRadius: -2,
                        ),
                      ],
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: checked
                    ? Row(
                        key: const ValueKey('done'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.check_circle_rounded,
                            size: 16,
                            color: activeAccent,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Đã tích',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: palette.onContainer,
                            ),
                          ),
                        ],
                      )
                    : Row(
                        key: const ValueKey('todo'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            atRisk
                                ? Icons.local_fire_department_rounded
                                : Icons.add_rounded,
                            size: 16,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            atRisk ? 'Giữ chuỗi' : 'Tích stack',
                            style: theme.textTheme.labelMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _SparkleBurstPainter extends CustomPainter {
  const _SparkleBurstPainter({
    required this.progress,
    required this.primary,
    required this.secondary,
  });

  final double progress;
  final Color primary;
  final Color secondary;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final ease = Curves.easeOutCubic.transform(progress);
    final opacity = (1.0 - progress).clamp(0.0, 1.0);
    const count = 10;

    for (var i = 0; i < count; i++) {
      final angle = (2 * math.pi / count) * i + 0.25;
      final dist = 24 + 34 * ease * (i.isEven ? 1.0 : 0.78);
      final pos = Offset(
        center.dx + math.cos(angle) * dist,
        center.dy + math.sin(angle) * dist * 0.72,
      );
      final radius = (i.isEven ? 3.8 : 2.6) * (1 - 0.55 * progress);
      final paint = Paint()
        ..color = (i.isEven ? primary : secondary).withValues(alpha: opacity);
      canvas.drawCircle(pos, radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _SparkleBurstPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Visual 7-block connected stack chain representing recent scheduled cycles.
class _StreakChainBar extends StatelessWidget {
  const _StreakChainBar({
    required this.slots,
    required this.repeat,
    required this.palette,
    required this.pulseAnimation,
  });

  final List<StreakSlot> slots;
  final TaskRepeat repeat;
  final StreakPalette palette;
  final Animation<double> pulseAnimation;

  String _slotLabel(StreakSlot slot) {
    if (slot.isToday) return 'Nay';
    if (repeat == TaskRepeat.monthly) {
      return 'Th${slot.date.month}';
    }
    return weekdayShortNames[slot.date.weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Row(
      children: [
        for (var i = 0; i < slots.length; i++) ...[
          if (i > 0)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(bottom: 18),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  height: 3.5,
                  decoration: BoxDecoration(
                    gradient: slots[i - 1].done && slots[i].done
                        ? palette.gradient
                        : null,
                    color: slots[i - 1].done && slots[i].done
                        ? null
                        : scheme.outlineVariant.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
          _SlotNode(
            slot: slots[i],
            label: _slotLabel(slots[i]),
            palette: palette,
            pulseAnimation: pulseAnimation,
          ),
        ],
      ],
    );
  }
}

class _SlotNode extends StatelessWidget {
  const _SlotNode({
    required this.slot,
    required this.label,
    required this.palette,
    required this.pulseAnimation,
  });

  final StreakSlot slot;
  final String label;
  final StreakPalette palette;
  final Animation<double> pulseAnimation;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final activeAccent = palette.accent == scheme.outline
        ? scheme.primary
        : palette.accent;

    Widget node;
    if (slot.done) {
      node = Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          gradient: palette.gradient,
          borderRadius: BorderRadius.circular(9),
          boxShadow: [
            BoxShadow(
              color: palette.accent.withValues(alpha: 0.28),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        alignment: Alignment.center,
        child: const Icon(Icons.check_rounded, size: 16, color: Colors.white),
      );
    } else if (slot.isToday) {
      node = AnimatedBuilder(
        animation: pulseAnimation,
        builder: (context, _) {
          final glow = 0.16 + 0.24 * pulseAnimation.value;
          final scale = 1.0 + 0.06 * pulseAnimation.value;
          return Transform.scale(
            scale: scale,
            child: Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: activeAccent.withValues(alpha: glow),
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: activeAccent, width: 1.8),
              ),
              alignment: Alignment.center,
              child: Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  color: activeAccent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          );
        },
      );
    } else if (slot.isFuture) {
      node = Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: scheme.outlineVariant.withValues(alpha: 0.55),
            width: 1.2,
          ),
        ),
      );
    } else {
      node = Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          color: scheme.surface.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(9),
        ),
        alignment: Alignment.center,
        child: Icon(
          Icons.remove_rounded,
          size: 14,
          color: scheme.outline.withValues(alpha: 0.6),
        ),
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        node,
        const SizedBox(height: 5),
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            fontSize: 10,
            fontWeight: slot.isToday ? FontWeight.w800 : FontWeight.w500,
            color: slot.isToday ? activeAccent : scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
