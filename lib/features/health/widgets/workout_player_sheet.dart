import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../models/health_exercise.dart';
import '../../../service/notion_health_service.dart';
import '../../../shared/ui/ui.dart';

/// Guided step-by-step workout player displaying Notion exercise illustrations
/// (images/GIFs), interactive set check-ins, hold countdown timer, rest timer,
/// and 2-way Notion log + automatic Habit Stack streak completion.
class WorkoutPlayerScreen extends StatefulWidget {
  const WorkoutPlayerScreen({
    super.key,
    required this.exercises,
    required this.sessionName,
    this.initialIndex = 0,
  });

  final List<HealthExercise> exercises;
  final String sessionName;
  final int initialIndex;

  @override
  State<WorkoutPlayerScreen> createState() => _WorkoutPlayerScreenState();
}

class _WorkoutPlayerScreenState extends State<WorkoutPlayerScreen> {
  late int _currentIndex = widget.initialIndex.clamp(
    0,
    widget.exercises.length - 1,
  );
  late final DateTime _startedAt = DateTime.now();

  /// Map of exercise index -> set of completed set numbers (0-based).
  final Map<int, Set<int>> _completedSets = {};

  // Countdown timer (used for both timed exercises and rest periods).
  Timer? _timer;
  int _remainingSec = 0;
  bool _isRestTimer = false;
  bool _timerRunning = false;
  bool _finishing = false;

  HealthExercise get _exercise => widget.exercises[_currentIndex];

  int get _totalSetsTarget =>
      widget.exercises.fold<int>(0, (s, e) => s + e.sets);

  int get _totalSetsDone =>
      _completedSets.values.fold<int>(0, (s, set) => s + set.length);

  @override
  void initState() {
    super.initState();
    _resetHoldTimerForCurrent();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _resetHoldTimerForCurrent() {
    _timer?.cancel();
    _timerRunning = false;
    _isRestTimer = false;
    _remainingSec = _exercise.timedSeconds ?? 0;
  }

  void _startCountdown(int seconds, {required bool isRest}) {
    _timer?.cancel();
    if (seconds <= 0) return;
    setState(() {
      _remainingSec = seconds;
      _isRestTimer = isRest;
      _timerRunning = true;
    });
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSec <= 1) {
        timer.cancel();
        HapticFeedback.heavyImpact();
        setState(() {
          _remainingSec = 0;
          _timerRunning = false;
          if (_isRestTimer) {
            _isRestTimer = false;
            _remainingSec = _exercise.timedSeconds ?? 0;
          }
        });
      } else {
        setState(() => _remainingSec--);
      }
    });
  }

  void _toggleTimer() {
    if (_timerRunning) {
      _timer?.cancel();
      setState(() => _timerRunning = false);
      return;
    }
    final target = _remainingSec > 0
        ? _remainingSec
        : (_exercise.timedSeconds ?? 30);
    _startCountdown(target, isRest: _isRestTimer);
  }

  void _toggleSet(int setIdx) {
    HapticFeedback.selectionClick();
    final set = _completedSets.putIfAbsent(_currentIndex, () => <int>{});
    final wasDone = set.contains(setIdx);
    setState(() {
      if (wasDone) {
        set.remove(setIdx);
      } else {
        set.add(setIdx);
      }
    });
    if (!wasDone && _exercise.restSec > 0 && set.length < _exercise.sets) {
      _startCountdown(_exercise.restSec, isRest: true);
    }
  }

  void _goTo(int index) {
    if (index < 0 || index >= widget.exercises.length) return;
    setState(() {
      _currentIndex = index;
      _resetHoldTimerForCurrent();
    });
  }

  Future<void> _finishWorkout() async {
    if (_finishing) return;
    _timer?.cancel();
    setState(() => _finishing = true);

    final elapsedMin = DateTime.now().difference(_startedAt).inMinutes.clamp(
      1,
      240,
    );
    final setsDone = _totalSetsDone == 0 ? _totalSetsTarget : _totalSetsDone;
    final allDone = setsDone >= _totalSetsTarget;

    final result = await NotionHealthService.completeWorkout(
      sessionName: widget.sessionName,
      durationMinutes: elapsedMin,
      exerciseCount: widget.exercises.length,
      setsCompleted: setsDone,
      allCompleted: allDone,
    );

    if (!mounted) return;
    setState(() => _finishing = false);
    HapticFeedback.mediumImpact();

    await showDialog<void>(
      context: context,
      barrierColor: const Color(0xFF0E1F17).withValues(alpha: 0.5),
      builder: (dialogContext) => CosmicGlassDialog(
        icon: Icons.emoji_events_rounded,
        iconColor: NordicPalette.champagneGold,
        title: 'Hoàn thành buổi tập!',
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${widget.exercises.length} động tác · $setsDone hiệp · $elapsedMin phút',
              style: Theme.of(
                dialogContext,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: NordicPalette.pineDeep.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    result.streakUpdated
                        ? '🔥 Đã cộng +1 vào chuỗi Sức khỏe (Stack x${result.newStreak})'
                        : '🔥 Chuỗi Sức khỏe hiện tại: Stack x${result.newStreak}',
                    textAlign: TextAlign.center,
                    style: Theme.of(dialogContext).textTheme.labelMedium
                        ?.copyWith(
                          color: CosmicTokens.positive(dialogContext),
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    result.syncedToNotion
                        ? '✅ Đã ghi nhật ký 2 chiều lên Notion'
                        : result.notionError != null
                        ? 'Đã lưu cục bộ (Notion: ${result.notionError})'
                        : 'Đã lưu cục bộ · Kết nối Notion để đồng bộ 2 chiều',
                    textAlign: TextAlign.center,
                    style: Theme.of(dialogContext).textTheme.labelSmall
                        ?.copyWith(
                          color: Theme.of(
                            dialogContext,
                          ).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Tuyệt vời'),
          ),
        ],
      ),
    );

    if (mounted) Navigator.pop(context, true);
  }

  String _formatSeconds(int sec) {
    final m = (sec ~/ 60).toString().padLeft(2, '0');
    final s = (sec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ex = _exercise;
    final doneSets = _completedSets[_currentIndex] ?? const <int>{};
    final isLast = _currentIndex == widget.exercises.length - 1;
    final progress = (_currentIndex + 1) / widget.exercises.length;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Động tác ${_currentIndex + 1}/${widget.exercises.length}',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              widget.sessionName,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _finishing ? null : _finishWorkout,
            child: const Text(
              'Kết thúc',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
              child: SpectrumBar(
                value: progress,
                color: NordicPalette.champagneGold,
                height: 6,
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                children: [
                  _buildIllustrationCard(context, ex),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: ex.muscleColor.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          ex.muscle,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: ex.muscleColor,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          '${ex.sets} hiệp × ${ex.reps}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.labelMedium?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (ex.restSec > 0) ...[
                        const SizedBox(width: 8),
                        Text(
                          'Nghỉ ${ex.restSec}s',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    ex.name,
                    style: theme.textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (ex.notes.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    AppCard(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.tips_and_updates_outlined,
                            size: 18,
                            color: NordicPalette.champagneDeep,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              ex.notes,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: scheme.onSurface,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  if (_isRestTimer || ex.timedSeconds != null)
                    _buildTimerCard(context, ex),
                  const SizedBox(height: 14),
                  AppCard(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Đánh dấu từng hiệp',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${doneSets.length}/${ex.sets} hiệp',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: CosmicTokens.positive(context),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            for (var i = 0; i < ex.sets; i++)
                              _SetPill(
                                index: i + 1,
                                reps: ex.reps,
                                done: doneSets.contains(i),
                                onTap: () => _toggleSet(i),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  if (_currentIndex > 0) ...[
                    OutlinedButton.icon(
                      onPressed: () => _goTo(_currentIndex - 1),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                      ),
                      icon: const Icon(Icons.arrow_back_rounded, size: 18),
                      label: const Text(
                        'Trước',
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _finishing
                          ? null
                          : isLast
                          ? _finishWorkout
                          : () => _goTo(_currentIndex + 1),
                      icon: _finishing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFFFAF7F0),
                              ),
                            )
                          : Icon(
                              isLast
                                  ? Icons.check_circle_rounded
                                  : Icons.arrow_forward_rounded,
                              size: 19,
                            ),
                      label: Text(
                        isLast ? 'Hoàn thành & Tích +1' : 'Động tác tiếp theo',
                      ),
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

  Widget _buildIllustrationCard(BuildContext context, HealthExercise ex) {
    final frames = ex.effectiveImages;
    if (frames.isEmpty) {
      return _fallbackIllustration(context, ex);
    }
    return _ExerciseMotionStage(
      key: ValueKey(ex.id),
      frames: frames,
      isAutoIllustrated: ex.isAutoIllustrated,
      fallback: _fallbackIllustration(context, ex),
    );
  }

  Widget _fallbackIllustration(BuildContext context, HealthExercise ex) {
    final theme = Theme.of(context);
    return Container(
      height: 190,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [NordicPalette.pineMid, NordicPalette.pineDeep],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: NordicPalette.champagneGold.withValues(alpha: 0.35),
        ),
      ),
      child: Stack(
        children: [
          const Positioned(
            top: 0,
            right: 0,
            child: PineBranchWatermark(size: 100),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      color: NordicPalette.champagneGold.withValues(
                        alpha: 0.18,
                      ),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: NordicPalette.champagneLight.withValues(
                          alpha: 0.45,
                        ),
                      ),
                    ),
                    child: Center(
                      child: Text(
                        ex.iconEmoji,
                        style: const TextStyle(fontSize: 32),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Thêm ảnh / GIF vào cột Media trên Notion\nđể hiển thị minh họa động tác tại đây',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: const Color(0xFFFAF7F0).withValues(alpha: 0.72),
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimerCard(BuildContext context, HealthExercise ex) {
    final theme = Theme.of(context);
    final accent = _isRestTimer
        ? NordicPalette.champagneGold
        : CosmicTokens.positive(context);

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              _isRestTimer ? Icons.hourglass_bottom_rounded : Icons.timer_rounded,
              color: accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isRestTimer ? 'Đang nghỉ giữa hiệp' : 'Đồng hồ động tác',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  _formatSeconds(_remainingSec),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: accent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          if (_isRestTimer)
            TextButton(
              onPressed: () {
                _timer?.cancel();
                setState(() {
                  _timerRunning = false;
                  _isRestTimer = false;
                  _remainingSec = ex.timedSeconds ?? 0;
                });
              },
              child: const Text('Bỏ qua'),
            )
          else
            FilledButton.tonalIcon(
              onPressed: _toggleTimer,
              icon: Icon(
                _timerRunning ? Icons.pause_rounded : Icons.play_arrow_rounded,
                size: 18,
              ),
              label: Text(_timerRunning ? 'Tạm dừng' : 'Bắt đầu'),
            ),
        ],
      ),
    );
  }
}

class _SetPill extends StatelessWidget {
  const _SetPill({
    required this.index,
    required this.reps,
    required this.done,
    required this.onTap,
  });

  final int index;
  final String reps;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Material(
      color: done ? NordicPalette.pineDeep : scheme.surfaceContainer,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: done
                  ? NordicPalette.champagneGold.withValues(alpha: 0.5)
                  : scheme.outlineVariant,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                done ? Icons.check_circle_rounded : Icons.circle_outlined,
                size: 17,
                color: done
                    ? NordicPalette.champagneLight
                    : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                'Hiệp $index',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: done ? const Color(0xFFFFFDF9) : scheme.onSurface,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Interactive 2-frame exercise motion viewer. Cycles smoothly between start &
/// end frames (`0.jpg` ↔ `1.jpg`) like an animated GIF, pre-caching frames to
/// prevent flicker, with tap-to-flip and pause/play controls.
class _ExerciseMotionStage extends StatefulWidget {
  const _ExerciseMotionStage({
    super.key,
    required this.frames,
    required this.isAutoIllustrated,
    required this.fallback,
  });

  final List<String> frames;
  final bool isAutoIllustrated;
  final Widget fallback;

  @override
  State<_ExerciseMotionStage> createState() => _ExerciseMotionStageState();
}

class _ExerciseMotionStageState extends State<_ExerciseMotionStage> {
  Timer? _frameTimer;
  int _frameIndex = 0;
  bool _playing = true;
  final Set<int> _failedFrames = {};

  bool get _hasMultiple => widget.frames.length > 1;

  @override
  void initState() {
    super.initState();
    _startLoop();
  }

  void _markFailed(int i) {
    if (!mounted || _failedFrames.contains(i)) return;
    setState(() {
      _failedFrames.add(i);
      if (_failedFrames.length >= widget.frames.length) {
        _frameTimer?.cancel();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Pre-cache every frame so cross-fading between posture 1 and posture 2 is
    // seamless without blank loading flashes.
    for (var i = 0; i < widget.frames.length; i++) {
      precacheImage(
        NetworkImage(widget.frames[i]),
        context,
        onError: (_, _) => _markFailed(i),
      );
    }
  }

  @override
  void dispose() {
    _frameTimer?.cancel();
    super.dispose();
  }

  void _startLoop() {
    _frameTimer?.cancel();
    if (!_hasMultiple || !_playing) return;
    _frameTimer = Timer.periodic(const Duration(milliseconds: 1150), (_) {
      if (!mounted) return;
      setState(() {
        _frameIndex = (_frameIndex + 1) % widget.frames.length;
      });
    });
  }

  void _togglePlaying() {
    setState(() => _playing = !_playing);
    if (_playing) {
      _startLoop();
    } else {
      _frameTimer?.cancel();
    }
  }

  void _stepManual() {
    if (!_hasMultiple) return;
    setState(() {
      _frameIndex = (_frameIndex + 1) % widget.frames.length;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (_failedFrames.length >= widget.frames.length) {
      return widget.fallback;
    }

    final safeIndex = _frameIndex.clamp(0, widget.frames.length - 1);
    final stepLabel = _hasMultiple
        ? (safeIndex == 0 ? 'Tư thế 1 · Bắt đầu' : 'Tư thế 2 · Thực hiện')
        : 'Minh họa động tác';

    return GestureDetector(
      onTap: _stepManual,
      child: Container(
        height: 224,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: NordicPalette.champagneGold.withValues(alpha: 0.35),
          ),
          boxShadow: [
            BoxShadow(
              color: NordicPalette.pineDeep.withValues(alpha: 0.12),
              blurRadius: 16,
              offset: const Offset(0, 6),
              spreadRadius: -4,
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(21),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Render all frames stacked with AnimatedOpacity so switching
              // between frame 0 and frame 1 is ultra-smooth with zero flicker.
              for (var i = 0; i < widget.frames.length; i++)
                AnimatedOpacity(
                  opacity: i == safeIndex ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeInOut,
                  child: Image.network(
                    widget.frames[i],
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                    loadingBuilder: (context, child, progress) {
                      if (progress == null) return child;
                      if (i != safeIndex) return const SizedBox.shrink();
                      return const Center(
                        child: CircularProgressIndicator(strokeWidth: 2.4),
                      );
                    },
                    errorBuilder: (_, _, _) {
                      if (!_failedFrames.contains(i)) {
                        WidgetsBinding.instance.addPostFrameCallback(
                          (_) => _markFailed(i),
                        );
                      }
                      return i == safeIndex
                          ? widget.fallback
                          : const SizedBox.shrink();
                    },
                  ),
                ),
              // Subtle bottom gradient scrim so controls stay readable on any photo.
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 60,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.transparent,
                        NordicPalette.pineDeep.withValues(alpha: 0.72),
                      ],
                    ),
                  ),
                ),
              ),
              if (widget.isAutoIllustrated)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      color: NordicPalette.pineDeep.withValues(alpha: 0.78),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: NordicPalette.champagneGold.withValues(
                          alpha: 0.45,
                        ),
                      ),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.auto_awesome_rounded,
                          size: 11,
                          color: NordicPalette.champagneLight,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Ảnh tự động',
                          style: TextStyle(
                            color: Color(0xFFFFFDF9),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 10,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: NordicPalette.pineDeep.withValues(alpha: 0.78),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_hasMultiple) ...[
                              for (var i = 0; i < widget.frames.length; i++)
                                Container(
                                  width: i == safeIndex ? 14 : 6,
                                  height: 6,
                                  margin: const EdgeInsets.only(right: 4),
                                  decoration: BoxDecoration(
                                    color: i == safeIndex
                                        ? NordicPalette.champagneGold
                                        : Colors.white.withValues(alpha: 0.45),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              const SizedBox(width: 3),
                            ],
                            Flexible(
                              child: Text(
                                stepLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Color(0xFFFFFDF9),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (_hasMultiple) ...[
                      const SizedBox(width: 8),
                      Material(
                        color: NordicPalette.pineDeep.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(999),
                        child: InkWell(
                          onTap: _togglePlaying,
                          borderRadius: BorderRadius.circular(999),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _playing
                                      ? Icons.pause_rounded
                                      : Icons.play_arrow_rounded,
                                  size: 14,
                                  color: NordicPalette.champagneLight,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  _playing ? 'Đang động' : 'Tạm dừng',
                                  style: const TextStyle(
                                    color: Color(0xFFFFFDF9),
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
