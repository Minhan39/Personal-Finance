import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../models/task_item.dart';
import 'recurring_streak_card.dart';

typedef RecurringStackItem = ({
  TaskItem task,
  TaskStreak streak,
  DateTime? next,
});

/// Interactive 3D physical card-stack deck for pending recurring habits.
/// Swipe right (or tap "+ Tích stack") to complete and stack +1; swipe left
/// (or tap "Để sau") to cycle the card to the back of the deck.
class HabitStackDeck extends StatefulWidget {
  const HabitStackDeck({
    super.key,
    required this.items,
    required this.onComplete,
    required this.onEdit,
  });

  final List<RecurringStackItem> items;
  final ValueChanged<RecurringStackItem> onComplete;
  final ValueChanged<TaskItem> onEdit;

  @override
  State<HabitStackDeck> createState() => _HabitStackDeckState();
}

class _HabitStackDeckState extends State<HabitStackDeck>
    with SingleTickerProviderStateMixin {
  /// Task ids temporarily skipped to the back of the deck during this session.
  final _skippedOrder = <String>[];
  Offset _drag = Offset.zero;
  late final AnimationController _snapController;
  Offset _animStart = Offset.zero;
  Offset _animTarget = Offset.zero;
  bool _flyingOut = false;

  @override
  void initState() {
    super.initState();
    _snapController =
        AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 260),
        )..addListener(() {
          setState(() {
            _drag = Offset.lerp(
              _animStart,
              _animTarget,
              Curves.easeOutCubic.transform(_snapController.value),
            )!;
          });
        });
  }

  @override
  void dispose() {
    _snapController.dispose();
    super.dispose();
  }

  List<RecurringStackItem> get _orderedDeck {
    final pending = widget.items
        .where((i) => !i.streak.doneToday && i.next != null)
        .toList();
    if (pending.isEmpty) return const [];
    // Place skipped cards at the end while preserving relative skip order.
    final normal = pending
        .where((i) => !_skippedOrder.contains(i.task.id))
        .toList();
    final skipped = <RecurringStackItem>[];
    for (final id in _skippedOrder) {
      final match = pending.where((i) => i.task.id == id);
      if (match.isNotEmpty) skipped.add(match.first);
    }
    return [...normal, ...skipped];
  }

  Future<void> _flyAndRun({
    required double directionX,
    required VoidCallback onDone,
  }) async {
    if (_flyingOut) return;
    _flyingOut = true;
    _animStart = _drag;
    _animTarget = Offset(directionX * 420, _drag.dy * 0.4 - 20);
    await _snapController.forward(from: 0);
    if (!mounted) return;
    setState(() {
      _drag = Offset.zero;
      _flyingOut = false;
    });
    onDone();
  }

  void _snapBack() {
    _animStart = _drag;
    _animTarget = Offset.zero;
    _snapController.forward(from: 0);
  }

  void _skipCard(RecurringStackItem item) {
    HapticFeedback.selectionClick();
    _flyAndRun(
      directionX: -1,
      onDone: () {
        setState(() {
          _skippedOrder.remove(item.task.id);
          _skippedOrder.add(item.task.id);
        });
      },
    );
  }

  void _completeCard(RecurringStackItem item) {
    HapticFeedback.mediumImpact();
    _flyAndRun(
      directionX: 1,
      onDone: () {
        _skippedOrder.remove(item.task.id);
        widget.onComplete(item);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final deck = _orderedDeck;
    if (deck.isEmpty) {
      return _AllStackedBanner(totalCount: widget.items.length);
    }

    final visible = deck.take(3).toList();
    final dragRatio = (_drag.dx.abs() / 130).clamp(0.0, 1.0);
    final topItem = visible.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(
            children: [
              const Icon(
                Icons.layers_rounded,
                size: 16,
                color: Color(0xFFEA580C),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Sàn tích stack hôm nay (${deck.length})',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Vuốt phải →',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 238,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.topCenter,
            children: [
              for (var i = visible.length - 1; i >= 0; i--)
                _buildLayer(
                  context,
                  item: visible[i],
                  depth: i,
                  dragRatio: dragRatio,
                  isTop: i == 0,
                  canSkip: deck.length > 1,
                  onSkip: () => _skipCard(topItem),
                  onComplete: () => _completeCard(topItem),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLayer(
    BuildContext context, {
    required RecurringStackItem item,
    required int depth,
    required double dragRatio,
    required bool isTop,
    required bool canSkip,
    required VoidCallback onSkip,
    required VoidCallback onComplete,
  }) {
    final effectiveDepth = isTop
        ? 0.0
        : math.max(0.0, depth - dragRatio * 0.85);
    final scale = 1.0 - effectiveDepth * 0.055;
    final offsetY = effectiveDepth * 15.0;
    final opacity = (1.0 - effectiveDepth * 0.16).clamp(0.65, 1.0);

    final card = _DeckCardFace(
      item: item,
      dragDx: isTop ? _drag.dx : 0,
      canSkip: canSkip,
      onSkip: onSkip,
      onComplete: onComplete,
      onEdit: () => widget.onEdit(item.task),
    );

    if (!isTop) {
      return Positioned.fill(
        bottom: 24,
        child: IgnorePointer(
          child: Opacity(
            opacity: opacity,
            child: Transform.translate(
              offset: Offset(0, offsetY),
              child: Transform.scale(scale: scale, child: card),
            ),
          ),
        ),
      );
    }

    final rotation = (_drag.dx / 900).clamp(-0.22, 0.22);
    return Positioned.fill(
      bottom: 24,
      child: GestureDetector(
        onHorizontalDragUpdate: (details) {
          if (_flyingOut) return;
          setState(() {
            _drag += Offset(details.delta.dx, details.delta.dy * 0.15);
          });
        },
        onHorizontalDragEnd: (details) {
          if (_flyingOut) return;
          final vx = details.velocity.pixelsPerSecond.dx;
          if (_drag.dx > 85 || vx > 550) {
            _completeCard(item);
          } else if (canSkip && (_drag.dx < -85 || vx < -550)) {
            _skipCard(item);
          } else {
            _snapBack();
          }
        },
        onHorizontalDragCancel: _snapBack,
        child: Transform.translate(
          offset: _drag,
          child: Transform.rotate(angle: rotation, child: card),
        ),
      ),
    );
  }
}

class _DeckCardFace extends StatelessWidget {
  const _DeckCardFace({
    required this.item,
    required this.dragDx,
    required this.canSkip,
    required this.onSkip,
    required this.onComplete,
    required this.onEdit,
  });

  final RecurringStackItem item;
  final double dragDx;
  final bool canSkip;
  final VoidCallback onSkip;
  final VoidCallback onComplete;
  final VoidCallback onEdit;

  List<Color> _cardGradient(int streak, ColorScheme scheme) {
    if (streak >= 30) {
      return const [Color(0xFF5A4010), Color(0xFF9E751E), Color(0xFFD4AF37)];
    }
    if (streak >= 14) {
      return const [Color(0xFF102A1F), Color(0xFF194231), Color(0xFF2B6A4F)];
    }
    if (streak >= 1) {
      return const [Color(0xFF5E1920), Color(0xFF8C252E), Color(0xFFB93838)];
    }
    return const [Color(0xFF143628), Color(0xFF1F4D39), Color(0xFF2C664C)];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final streak = item.streak;
    final task = item.task;
    final colors = _cardGradient(streak.current, scheme);
    final likeAlpha = (dragDx / 110).clamp(0.0, 1.0);
    final skipAlpha = (-dragDx / 110).clamp(0.0, 1.0);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ),
        boxShadow: [
          BoxShadow(
            color: colors[1].withValues(alpha: 0.34),
            blurRadius: 22,
            offset: const Offset(0, 12),
            spreadRadius: -4,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: Stack(
          children: [
            // Soft ambient glow ring.
            Positioned(
              top: -40,
              right: -25,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.22),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.repeat_rounded,
                                size: 13,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  task.scheduleLabel(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        onTap: onEdit,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.22),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.local_fire_department_rounded,
                                size: 15,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                'x${streak.current} → x${streak.current + 1}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    task.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  // Compact glowing dots for recent 7 cycles.
                  Row(
                    children: [
                      for (final slot in streak.recentSlots)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Container(
                            width: slot.isToday ? 18 : 9,
                            height: 9,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: slot.done
                                  ? Colors.white
                                  : slot.isToday
                                  ? Colors.white.withValues(alpha: 0.55)
                                  : Colors.white.withValues(alpha: 0.2),
                            ),
                          ),
                        ),
                      const Spacer(),
                      Text(
                        'Mốc x${streak.nextMilestone}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      if (canSkip) ...[
                        Material(
                          color: Colors.white.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            onTap: onSkip,
                            borderRadius: BorderRadius.circular(14),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.skip_next_rounded,
                                    size: 18,
                                    color: Colors.white,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'Để sau',
                                    style: theme.textTheme.labelMedium
                                        ?.copyWith(
                                          color: Colors.white,
                                          fontWeight: FontWeight.w600,
                                        ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Material(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          child: InkWell(
                            onTap: onComplete,
                            borderRadius: BorderRadius.circular(14),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 11),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    Icons.local_fire_department_rounded,
                                    size: 18,
                                    color: colors[1],
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    streak.atRisk
                                        ? 'Giữ chuỗi +1'
                                        : 'Tích stack +1',
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: const Color(0xFF0F172A),
                                      fontWeight: FontWeight.w800,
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
                ],
              ),
            ),

            // Swipe feedback stamps.
            if (likeAlpha > 0.05)
              Positioned(
                top: 18,
                left: 18,
                child: Opacity(
                  opacity: likeAlpha,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: const Text(
                      'TÍCH STACK +1 🔥',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ),
              ),
            if (skipAlpha > 0.05 && canSkip)
              Positioned(
                top: 18,
                right: 18,
                child: Opacity(
                  opacity: skipAlpha,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF334155),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: const Text(
                      'ĐỂ SAU ⏭',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _AllStackedBanner extends StatelessWidget {
  const _AllStackedBanner({required this.totalCount});

  final int totalCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF065F46), Color(0xFF10B981)],
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.auto_awesome_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hoàn thành trọn bộ hôm nay!',
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Cả $totalCount chuỗi lặp đều đã được giữ vững.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.88),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact 2-column Bento tile for scanning all recurring stacks at a glance.
class HabitBentoTile extends StatelessWidget {
  const HabitBentoTile({
    super.key,
    required this.item,
    required this.onToggle,
    required this.onTap,
  });

  final RecurringStackItem item;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final streak = item.streak;
    final palette = StreakPalette.of(context, streak.current);

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: streak.doneToday
              ? palette.accent.withValues(alpha: 0.55)
              : scheme.outlineVariant,
          width: streak.doneToday ? 1.4 : 1,
        ),
        boxShadow: dark
            ? null
            : [
                BoxShadow(
                  color: const Color(0xFF0F172A).withValues(alpha: 0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      StreakBadge(
                        streak: streak.current,
                        atRisk: streak.atRisk,
                        large: true,
                      ),
                      const Spacer(),
                      GestureDetector(
                        onTap: onToggle,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: streak.doneToday
                                ? palette.gradient
                                : null,
                            color: streak.doneToday
                                ? null
                                : scheme.surfaceContainerHighest,
                          ),
                          child: Icon(
                            streak.doneToday
                                ? Icons.check_rounded
                                : Icons.add_rounded,
                            size: 17,
                            color: streak.doneToday
                                ? Colors.white
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    item.task.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.task.repeat.label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  const Spacer(),
                  // Mini 7-dot streak bar.
                  Row(
                    children: [
                      for (final slot in streak.recentSlots)
                        Expanded(
                          child: Container(
                            height: 5,
                            margin: const EdgeInsets.only(right: 3),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              color: slot.done
                                  ? palette.accent
                                  : slot.isToday
                                  ? palette.accent.withValues(alpha: 0.35)
                                  : scheme.surfaceContainerHighest,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Kỷ lục x${streak.best} · ${streak.totalDone} lần',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
