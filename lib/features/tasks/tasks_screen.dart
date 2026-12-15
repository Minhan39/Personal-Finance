import 'package:flutter/material.dart';

import '../../models/task_item.dart';
import '../../service/task_service.dart';
import '../../shared/ui/ui.dart';
import 'task_agenda.dart';
import 'widgets/habit_stack_deck.dart';
import 'widgets/recurring_streak_card.dart';
import 'widgets/streak_hero_banner.dart';
import 'widgets/task_tile.dart';

enum _TaskView { todo, recurring, done }

/// To-do list: what's due (overdue, today, tomorrow, later), recurring habit
/// stacks, and finished tasks.
class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  late final Stream<List<TaskItem>> _tasks = TaskService.watch();
  _TaskView _view = _TaskView.todo;
  bool _bentoMode = true;
  bool _appliedInitialArg = false;

  /// Swiped-away tasks, hidden until Firestore drops them.
  final _removedIds = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_appliedInitialArg) {
      _appliedInitialArg = true;
      if (ModalRoute.of(context)?.settings.arguments == 'recurring') {
        _view = _TaskView.recurring;
      }
    }
  }

  Future<void> _openForm([TaskItem? task]) =>
      Navigator.pushNamed(context, '/tasks/edit', arguments: task);

  Future<void> _delete(TaskItem task) async {
    setState(() => _removedIds.add(task.id));
    try {
      await TaskService.delete(task.id);
    } catch (_) {
      if (!mounted) return;
      setState(() => _removedIds.remove(task.id));
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không xoá được công việc.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<TaskItem>>(
      stream: _tasks,
      builder: (context, snapshot) {
        final tasks = snapshot.data
            ?.where((task) => !_removedIds.contains(task.id))
            .toList();
        final now = DateTime.now();
        final todoPendingCount = tasks == null
            ? 0
            : buildAgenda(tasks, now)
                  .where(
                    (e) =>
                        !e.checked &&
                        (e.section == AgendaSection.overdue ||
                            e.section == AgendaSection.today),
                  )
                  .length;
        final recurringCount = tasks == null
            ? 0
            : tasks.where((t) => t.isRecurring).length;

        return ModuleScaffold(
          title: 'Công việc',
          showFestiveLights: true,
          floatingActionButton: FloatingActionButton.extended(
            onPressed: _openForm,
            icon: const Icon(Icons.add_rounded),
            label: const Text('Thêm việc'),
          ),
          children: [
            _SegmentedTaskTabs(
              selected: _view,
              todoCount: todoPendingCount,
              recurringCount: recurringCount,
              onChanged: (next) => setState(() => _view = next),
            ),
            if (snapshot.hasError)
              const EmptyState(
                icon: Icons.cloud_off_outlined,
                title: 'Không tải được công việc',
                message: 'Kiểm tra kết nối mạng và đăng nhập lại nếu cần.',
              )
            else if (tasks == null)
              const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              ...switch (_view) {
                _TaskView.todo => _buildTodo(context, tasks, now),
                _TaskView.recurring => _buildRecurring(context, tasks, now),
                _TaskView.done => _buildDone(context, tasks, now),
              },
          ],
        );
      },
    );
  }

  Widget _dismissible(TaskItem task, Widget child) {
    return Dismissible(
      key: ValueKey('task-${task.id}'),
      direction: DismissDirection.endToStart,
      background: const SwipeDeleteBackground(),
      confirmDismiss: (_) =>
          confirmDelete(context, 'Xoá công việc "${task.title}"?'),
      onDismissed: (_) => _delete(task),
      child: child,
    );
  }

  List<Widget> _buildTodo(
    BuildContext context,
    List<TaskItem> tasks,
    DateTime now,
  ) {
    final entries = buildAgenda(tasks, now);
    if (entries.isEmpty) {
      return const [
        EmptyState(
          icon: Icons.task_alt,
          title: 'Không có việc nào cần làm',
          message: 'Bấm "Thêm việc" để tạo công việc mới.',
        ),
      ];
    }

    final todayEntries = entries
        .where((e) => e.section == AgendaSection.today)
        .toList();
    final todayRemaining = todayEntries.where((e) => !e.checked).length;
    final todayDone = todayEntries.where((e) => e.checked).length;
    final overdueCount = entries
        .where((e) => e.section == AgendaSection.overdue)
        .length;
    final atRiskStreaks = tasks
        .where((t) => t.isRecurring && t.streakInfo(now).atRisk)
        .length;

    return [
      _buildTodoSummary(
        context,
        todayRemaining: todayRemaining,
        todayDone: todayDone,
        overdue: overdueCount,
        atRiskStreaks: atRiskStreaks,
      ),
      for (final section in AgendaSection.values)
        if (entries.any((e) => e.section == section))
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(title: section.label),
              const SizedBox(height: 6),
              AppCard(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
                child: Column(
                  children: [
                    for (final entry in entries.where(
                      (e) => e.section == section,
                    ))
                      _dismissible(
                        entry.task,
                        TaskTile(
                          task: entry.task,
                          checked: entry.checked,
                          overdue: section == AgendaSection.overdue,
                          subtitle:
                              taskWhenLabel(entry.when, now) +
                              (entry.task.isRecurring
                                  ? ' · ${entry.task.repeat.label}'
                                  : ''),
                          onToggle: () => toggleAgendaEntry(context, entry),
                          onTap: () => _openForm(entry.task),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
    ];
  }

  Widget _buildTodoSummary(
    BuildContext context, {
    required int todayRemaining,
    required int todayDone,
    required int overdue,
    required int atRiskStreaks,
  }) {
    final tone = ModuleTone.of(context, AppModule.tasks);
    final theme = Theme.of(context);
    final totalToday = todayRemaining + todayDone;
    final ratio = totalToday == 0 ? 1.0 : todayDone / totalToday;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(icon: Icons.task_alt_rounded, tone: tone, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      todayRemaining == 0 && overdue == 0
                          ? 'Đã hoàn thành hết việc hôm nay!'
                          : '$todayRemaining việc cần làm hôm nay'
                                '${overdue > 0 ? ' · $overdue quá hạn' : ''}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: overdue > 0 ? theme.colorScheme.error : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      totalToday > 0
                          ? 'Tiến độ hôm nay: $todayDone/$totalToday việc'
                          : 'Lịch trình hôm nay rất thoáng',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (totalToday > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 6,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                color: overdue > 0 ? theme.colorScheme.error : tone.accent,
              ),
            ),
          ],
          if (atRiskStreaks > 0) ...[
            const SizedBox(height: 12),
            InkWell(
              onTap: () => setState(() => _view = _TaskView.recurring),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: StreakPalette.of(context, 3).container,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.local_fire_department_rounded,
                      size: 16,
                      color: StreakPalette.of(context, 3).accent,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        '$atRiskStreaks chuỗi lặp đang chờ giữ hôm nay',
                        style: theme.textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: StreakPalette.of(context, 3).onContainer,
                        ),
                      ),
                    ),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: StreakPalette.of(context, 3).onContainer,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildRecurring(
    BuildContext context,
    List<TaskItem> tasks,
    DateTime now,
  ) {
    final recurring = tasks.where((task) => task.isRecurring).toList();
    if (recurring.isEmpty) {
      return const [
        EmptyState(
          icon: Icons.local_fire_department_outlined,
          title: 'Chưa có chuỗi việc lặp lại',
          message:
              'Chọn "Lặp lại" khi tạo việc để bắt đầu tích chuỗi stack mỗi chu kỳ.',
        ),
      ];
    }

    final items = [
      for (final task in recurring)
        (task: task, streak: task.streakInfo(now), next: task.nextPending(now)),
    ];

    // Sort: active streaks waiting for today first, then pending today, then
    // highest streak, then finished tasks last.
    items.sort((a, b) {
      final aFinished = a.next == null;
      final bFinished = b.next == null;
      if (aFinished != bFinished) return aFinished ? 1 : -1;
      if (a.streak.atRisk != b.streak.atRisk) return a.streak.atRisk ? -1 : 1;
      final aPendingToday = a.streak.dueToday && !a.streak.doneToday;
      final bPendingToday = b.streak.dueToday && !b.streak.doneToday;
      if (aPendingToday != bPendingToday) return aPendingToday ? -1 : 1;
      final byStreak = b.streak.current.compareTo(a.streak.current);
      if (byStreak != 0) return byStreak;
      return a.task.startAt.compareTo(b.task.startAt);
    });

    final totalActiveStack = items.fold<int>(
      0,
      (sum, item) => sum + item.streak.current,
    );
    final activeChainCount = items
        .where((item) => item.streak.current > 0)
        .length;
    final bestOverall = items.fold<int>(
      0,
      (best, item) => item.streak.best > best ? item.streak.best : best,
    );
    final totalDoneAll = items.fold<int>(
      0,
      (sum, item) => sum + item.streak.totalDone,
    );
    final dueTodayCount = items.where((item) => item.streak.dueToday).length;
    final doneTodayCount = items.where((item) => item.streak.doneToday).length;
    final atRiskCount = items.where((item) => item.streak.atRisk).length;

    return [
      StreakHeroBanner(
        totalActiveStack: totalActiveStack,
        activeChainCount: activeChainCount,
        bestOverall: bestOverall,
        totalDoneAll: totalDoneAll,
        doneToday: doneTodayCount,
        dueToday: dueTodayCount,
        atRisk: atRiskCount,
      ),
      AppCard(
        onTap: () => Navigator.pushNamed(context, '/health'),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            IconBadge(
              icon: Icons.fitness_center_rounded,
              tone: ModuleTone.fromColor(
                context,
                CosmicTokens.positive(context),
              ),
              size: 40,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Tập luyện Sức khỏe · Notion',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    'Xem động tác minh họa, đếm giờ & tự tích chuỗi +1',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ],
        ),
      ),
      HabitStackDeck(
        items: items,
        onComplete: (item) => toggleAgendaEntry(
          context,
          AgendaEntry(
            task: item.task,
            when: item.next ?? now,
            checked: false,
            section: AgendaSection.today,
          ),
        ),
        onEdit: _openForm,
      ),
      Row(
        children: [
          Expanded(
            child: Text(
              'Tất cả chuỗi (${items.length})',
              style: Theme.of(
                context,
              ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(
                value: true,
                icon: Icon(Icons.grid_view_rounded, size: 16),
              ),
              ButtonSegment(
                value: false,
                icon: Icon(Icons.view_agenda_rounded, size: 16),
              ),
            ],
            selected: {_bentoMode},
            showSelectedIcon: false,
            style: ButtonStyle(
              visualDensity: VisualDensity.compact,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            onSelectionChanged: (sel) =>
                setState(() => _bentoMode = sel.first),
          ),
        ],
      ),
      if (_bentoMode)
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.96,
          ),
          itemBuilder: (context, index) {
            final item = items[index];
            return HabitBentoTile(
              item: item,
              onToggle: () => toggleAgendaEntry(
                context,
                AgendaEntry(
                  task: item.task,
                  when: item.streak.doneToday ? now : (item.next ?? now),
                  checked: item.streak.doneToday,
                  section: AgendaSection.today,
                ),
              ),
              onTap: () => _openForm(item.task),
            );
          },
        )
      else
        Column(
          children: [
            for (final item in items)
              _dismissible(
                item.task,
                RecurringStreakCard(
                  task: item.task,
                  streak: item.streak,
                  now: now,
                  nextOccurrence: item.next,
                  onToggle: () => toggleAgendaEntry(
                    context,
                    AgendaEntry(
                      task: item.task,
                      when: item.streak.doneToday ? now : (item.next ?? now),
                      checked: item.streak.doneToday,
                      section: AgendaSection.today,
                    ),
                  ),
                  onTap: () => _openForm(item.task),
                ),
              ),
          ],
        ),
    ];
  }

  List<Widget> _buildDone(
    BuildContext context,
    List<TaskItem> tasks,
    DateTime now,
  ) {
    final done =
        tasks
            .where(
              (task) =>
                  (!task.isRecurring && task.completedAt != null) ||
                  (task.isRecurring && task.isFinished(now)),
            )
            .toList()
          ..sort(
            (a, b) => (b.completedAt ?? b.startAt).compareTo(
              a.completedAt ?? a.startAt,
            ),
          );
    if (done.isEmpty) {
      return const [
        EmptyState(icon: Icons.done_all, title: 'Chưa có việc nào xong'),
      ];
    }

    return [
      AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Column(
          children: [
            for (final task in done)
              _dismissible(
                task,
                TaskTile(
                  task: task,
                  checked: true,
                  subtitle: task.completedAt != null
                      ? 'Xong lúc ${taskWhenLabel(task.completedAt!, now)}'
                      : 'Đã kết thúc · ${task.repeat.label}',
                  onToggle: task.isRecurring
                      ? () => _openForm(task)
                      : () => toggleAgendaEntry(
                          context,
                          AgendaEntry(
                            task: task,
                            when: task.startAt,
                            checked: true,
                            section: AgendaSection.today,
                          ),
                        ),
                  onTap: () => _openForm(task),
                ),
              ),
          ],
        ),
      ),
    ];
  }
}

/// Sleek modern segmented control with live badges for switching task views.
class _SegmentedTaskTabs extends StatelessWidget {
  const _SegmentedTaskTabs({
    required this.selected,
    required this.todoCount,
    required this.recurringCount,
    required this.onChanged,
  });

  final _TaskView selected;
  final int todoCount;
  final int recurringCount;
  final ValueChanged<_TaskView> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;

    Widget buildTab({
      required _TaskView view,
      required String label,
      IconData? icon,
      int? badge,
      Color? accentIcon,
    }) {
      final isSelected = selected == view;
      return Expanded(
        child: GestureDetector(
          onTap: () => onChanged(view),
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
            decoration: BoxDecoration(
              color: isSelected
                  ? (dark ? scheme.surfaceContainerHigh : scheme.surface)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(13),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(
                          alpha: dark ? 0.25 : 0.06,
                        ),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (icon != null) ...[
                  Icon(
                    icon,
                    size: 15,
                    color: isSelected
                        ? (accentIcon ?? scheme.primary)
                        : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.labelMedium?.copyWith(
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected
                          ? scheme.onSurface
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
                if (badge != null && badge > 0) ...[
                  const SizedBox(width: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5.5,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? scheme.primary.withValues(alpha: 0.14)
                          : scheme.outlineVariant.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '$badge',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(
          alpha: dark ? 0.45 : 0.65,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          buildTab(view: _TaskView.todo, label: 'Cần làm', badge: todoCount),
          buildTab(
            view: _TaskView.recurring,
            label: 'Chuỗi',
            icon: Icons.local_fire_department_rounded,
            accentIcon: const Color(0xFFEA580C),
            badge: recurringCount,
          ),
          buildTab(view: _TaskView.done, label: 'Đã xong'),
        ],
      ),
    );
  }
}
