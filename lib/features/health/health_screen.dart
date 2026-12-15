import 'package:flutter/material.dart';

import '../../models/health_exercise.dart';
import '../../models/task_item.dart';
import '../../service/notion_health_service.dart';
import '../../service/task_service.dart';
import '../../shared/ui/ui.dart';
import 'widgets/notion_config_sheet.dart';
import 'widgets/workout_player_sheet.dart';

/// Full Nordic Pine & Warm Candlelight Health Module synced 2-way with Notion:
/// - Deep Pine Hero card for today's scheduled workout + golden "Bắt đầu tập" CTA
/// - 2-column Bento stats (sessions this month, minutes, synced Health Stack)
/// - 28-day workout heatmap
/// - Muscle-filtered Notion exercise library with image/GIF previews
/// - 2-way synced Workout Log history
class HealthScreen extends StatefulWidget {
  const HealthScreen({super.key});

  @override
  State<HealthScreen> createState() => _HealthScreenState();
}

class _HealthScreenState extends State<HealthScreen> {
  HealthWorkspaceData? _workspace;
  bool _loading = true;
  String _selectedFilter = 'Hôm nay';
  late final Stream<List<TaskItem>> _tasks = TaskService.watch();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final data = await NotionHealthService.loadWorkspace();
    if (!mounted) return;
    setState(() {
      _workspace = data;
      _loading = false;
    });
  }

  Future<void> _openNotionSettings() async {
    final changed = await NotionConfigSheet.show(context);
    if (changed == true && mounted) {
      await _load();
    }
  }

  Future<void> _startWorkout(
    List<HealthExercise> exercises, {
    int initialIndex = 0,
  }) async {
    if (exercises.isEmpty) return;
    final now = DateTime.now();
    final weekday = weekdayShortNames[now.weekday - 1];
    final done = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => WorkoutPlayerScreen(
          exercises: exercises,
          sessionName: 'Buổi tập $weekday (${now.day}/${now.month})',
          initialIndex: initialIndex,
        ),
      ),
    );
    if (done == true && mounted) {
      await _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _workspace;
    final now = DateTime.now();
    final todayLabel = weekdayShortNames[now.weekday - 1];

    return StreamBuilder<List<TaskItem>>(
      stream: _tasks,
      builder: (context, taskSnap) {
        final tasks = taskSnap.data ?? const <TaskItem>[];
        final healthTasks = tasks
            .where((t) => t.isRecurring && t.isHealthLinked)
            .toList();
        final healthStreak = healthTasks.isEmpty
            ? 0
            : healthTasks
                  .map((t) => t.streakInfo(now).current)
                  .reduce((a, b) => a > b ? a : b);

        final exercises = data?.exercises ?? const <HealthExercise>[];
        final todayExercises = exercises
            .where((e) => e.isScheduledFor(now))
            .toList();
        final activeToday = todayExercises.isEmpty ? exercises : todayExercises;

        final muscles = <String>[
          'Hôm nay',
          'Tất cả',
          ...{for (final e in exercises) e.muscle},
        ];

        final filtered = switch (_selectedFilter) {
          'Hôm nay' => activeToday,
          'Tất cả' => exercises,
          _ => exercises.where((e) => e.muscle == _selectedFilter).toList(),
        };

        return ModuleScaffold(
          title: 'Sức khỏe',
          subtitle: data == null
              ? 'Đang tải bài tập Notion…'
              : data.fromNotion
              ? 'Đã đồng bộ Notion · $todayLabel'
              : 'Bộ bài tập mẫu · $todayLabel',
          showFestiveLights: true,
          onRefresh: _load,
          actions: [
            IconButton(
              onPressed: _openNotionSettings,
              tooltip: 'Cài đặt Notion',
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  const Icon(Icons.tune_rounded),
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: data?.fromNotion == true
                            ? CosmicTokens.positive(context)
                            : NordicPalette.champagneGold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          children: [
            if (_loading && data == null)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (data != null) ...[
              _buildHeroWorkoutCard(
                context,
                todayLabel: todayLabel,
                todayExercises: activeToday,
                fromNotion: data.fromNotion,
                healthStreak: healthStreak,
              ),
              if (!data.config.isConfigured || data.syncError != null)
                _buildNotionBanner(context, data),
              _buildStatsAndHeatmap(context, data.logs, healthStreak),
              PillRow(
                children: [
                  for (final label in muscles)
                    PillChip(
                      label: label == 'Hôm nay'
                          ? 'Hôm nay (${activeToday.length})'
                          : label,
                      selected: _selectedFilter == label,
                      onTap: () => setState(() => _selectedFilter = label),
                    ),
                ],
              ),
              if (filtered.isEmpty)
                const AppCard(
                  child: EmptyState(
                    icon: Icons.fitness_center_outlined,
                    title: 'Không có bài tập phù hợp',
                    message: 'Thêm bài tập mới trong bảng Notion của bạn.',
                  ),
                )
              else
                for (var i = 0; i < filtered.length; i++)
                  _ExerciseCard(
                    exercise: filtered[i],
                    onTap: () => _startWorkout(filtered, initialIndex: i),
                  ),
              if (data.logs.isNotEmpty) ...[
                const SectionHeader(title: 'Nhật ký tập gần đây'),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < data.logs.take(5).length; i++) ...[
                        if (i > 0) const Divider(),
                        _WorkoutLogRow(entry: data.logs[i]),
                      ],
                    ],
                  ),
                ),
              ],
            ],
          ],
        );
      },
    );
  }

  Widget _buildHeroWorkoutCard(
    BuildContext context, {
    required String todayLabel,
    required List<HealthExercise> todayExercises,
    required bool fromNotion,
    required int healthStreak,
  }) {
    final theme = Theme.of(context);
    final totalSets = todayExercises.fold<int>(0, (s, e) => s + e.sets);
    final estMinutes = (totalSets * 1.4).round().clamp(5, 90);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [NordicPalette.pineMid, NordicPalette.pineDeep],
        ),
        border: Border.all(
          color: NordicPalette.champagneGold.withValues(alpha: 0.32),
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
              child: PineBranchWatermark(size: 100),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 3.5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              fromNotion
                                  ? Icons.cloud_done_outlined
                                  : Icons.auto_awesome_rounded,
                              size: 13,
                              color: NordicPalette.champagneLight,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              fromNotion ? 'NOTION 2 CHIỀU' : 'BÀI TẬP HÔM NAY',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: NordicPalette.champagneLight,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      if (healthStreak > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color: NordicPalette.hollyBerry,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '🔥 x$healthStreak',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Lịch tập $todayLabel · ${todayExercises.length} động tác',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: const Color(0xFFFFFDF9),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$totalSets hiệp · ước tính ~$estMinutes phút · Tập xong tự cộng +1 chuỗi Stack',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: const Color(0xFFFAF7F0).withValues(alpha: 0.78),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: Material(
                      borderRadius: BorderRadius.circular(14),
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: todayExercises.isEmpty
                            ? null
                            : () => _startWorkout(todayExercises),
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [
                                NordicPalette.champagneLight,
                                NordicPalette.champagneGold,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.play_arrow_rounded,
                                color: NordicPalette.pineDeep,
                                size: 22,
                              ),
                              SizedBox(width: 6),
                              Text(
                                'Bắt đầu tập ngay',
                                style: TextStyle(
                                  color: NordicPalette.pineDeep,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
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
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotionBanner(BuildContext context, HealthWorkspaceData data) {
    final theme = Theme.of(context);
    final hasError = data.syncError != null;
    final accent = hasError
        ? CosmicTokens.negative(context)
        : NordicPalette.champagneDeep;

    return AppCard(
      onTap: _openNotionSettings,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          IconBadge(
            icon: hasError ? Icons.sync_problem_rounded : Icons.link_rounded,
            tone: ModuleTone.fromColor(context, accent),
            size: 38,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasError
                      ? 'Chưa đồng bộ được Notion'
                      : 'Kết nối Notion để đồng bộ 2 chiều',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  hasError
                      ? data.syncError!
                      : 'Dán Notion Integration Token để tải ảnh/GIF động tác & tự ghi nhật ký tập.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.chevron_right_rounded,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }

  Widget _buildStatsAndHeatmap(
    BuildContext context,
    List<WorkoutLogEntry> logs,
    int healthStreak,
  ) {
    final now = DateTime.now();
    final monthLogs = logs
        .where((l) => l.date.year == now.year && l.date.month == now.month)
        .toList();
    final monthMinutes = monthLogs.fold<int>(
      0,
      (s, l) => s + l.durationMinutes,
    );
    final doneDayKeys = {for (final l in logs) l.dayKey};
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = CosmicTokens.isDark(context);

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: CosmicMetricTile(
                icon: Icons.calendar_today_rounded,
                iconColor: CosmicTokens.positive(context),
                label: 'Tháng ${now.month}',
                value: '${monthLogs.length} buổi',
                caption: '$monthMinutes phút tập luyện',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: CosmicMetricTile(
                icon: Icons.local_fire_department_rounded,
                iconColor: NordicPalette.hollyBerry,
                label: 'Chuỗi tập',
                value: 'x$healthStreak',
                caption: healthStreak > 0
                    ? 'Đang liên thông Chuỗi lặp'
                    : 'Tập xong để kích hoạt chuỗi',
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AppCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Nhịp tập 28 ngày gần nhất',
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${doneDayKeys.length} ngày đã tập',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: 28,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 14,
                  crossAxisSpacing: 5,
                  mainAxisSpacing: 5,
                ),
                itemBuilder: (context, index) {
                  final day = now.subtract(Duration(days: 27 - index));
                  final key = TaskItem.dayKey(day);
                  final done = doneDayKeys.contains(key);
                  final isToday = index == 27;
                  return Container(
                    decoration: BoxDecoration(
                      color: done
                          ? (isDark
                                ? NordicPalette.champagneGold
                                : NordicPalette.pineDeep)
                          : (isDark
                                ? const Color(0xFF1F342A)
                                : const Color(0xFFECE4D5)),
                      borderRadius: BorderRadius.circular(4),
                      border: isToday
                          ? Border.all(
                              color: NordicPalette.champagneGold,
                              width: 1.5,
                            )
                          : null,
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({required this.exercise, required this.onTap});

  final HealthExercise exercise;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final thumbUrl = exercise.primaryImageUrl;
    final hasMotion = exercise.effectiveImages.length > 1;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          if (thumbUrl != null)
            Stack(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.network(
                    thumbUrl,
                    width: 56,
                    height: 56,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => IconBadge(
                      icon: exercise.muscleIcon,
                      tone: ModuleTone.fromColor(context, exercise.muscleColor),
                      size: 56,
                    ),
                  ),
                ),
                if (hasMotion)
                  Positioned(
                    right: 3,
                    bottom: 3,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: NordicPalette.pineDeep.withValues(alpha: 0.82),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Icon(
                        Icons.motion_photos_on_rounded,
                        size: 11,
                        color: NordicPalette.champagneLight,
                      ),
                    ),
                  ),
              ],
            )
          else
            IconBadge(
              icon: exercise.muscleIcon,
              tone: ModuleTone.fromColor(context, exercise.muscleColor),
              size: 52,
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exercise.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${exercise.muscle} · ${exercise.sets} hiệp × ${exercise.reps}'
                  '${exercise.restSec > 0 ? ' · Nghỉ ${exercise.restSec}s' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
                if (exercise.days.isNotEmpty) ...[
                  const SizedBox(height: 5),
                  Wrap(
                    spacing: 5,
                    runSpacing: 4,
                    children: [
                      for (final day in exercise.days)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainer,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            day,
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: NordicPalette.pineDeep.withValues(alpha: 0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.play_arrow_rounded,
              size: 20,
              color: CosmicTokens.isDark(context)
                  ? NordicPalette.champagneLight
                  : NordicPalette.pineDeep,
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkoutLogRow extends StatelessWidget {
  const _WorkoutLogRow({required this.entry});

  final WorkoutLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          IconBadge(
            icon: Icons.check_circle_outline_rounded,
            tone: ModuleTone.fromColor(
              context,
              CosmicTokens.positive(context),
            ),
            size: 38,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.sessionName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  '${entry.exerciseCount} động tác · ${entry.setsCompleted} hiệp · ${entry.durationMinutes} phút',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '🔥 x${entry.streakCount}',
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: NordicPalette.hollyBerry,
                ),
              ),
              Text(
                entry.syncedToNotion ? 'Notion ✓' : 'Cục bộ',
                style: theme.textTheme.labelSmall?.copyWith(
                  fontSize: 10,
                  color: entry.syncedToNotion
                      ? CosmicTokens.positive(context)
                      : scheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
