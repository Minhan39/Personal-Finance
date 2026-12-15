import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';

/// How often a task comes back.
enum TaskRepeat {
  none('Một lần'),
  daily('Hằng ngày'),
  weekly('Hằng tuần'),
  monthly('Hằng tháng');

  const TaskRepeat(this.label);

  final String label;

  static TaskRepeat fromName(String? name) => TaskRepeat.values.firstWhere(
    (repeat) => repeat.name == name,
    orElse: () => TaskRepeat.none,
  );
}

/// Short Vietnamese weekday names, indexed by [DateTime.weekday] - 1.
const weekdayShortNames = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

/// One scheduled occurrence slot shown in the recent streak chain bar.
class StreakSlot {
  const StreakSlot({
    required this.date,
    required this.done,
    required this.isToday,
    required this.isFuture,
  });

  final DateTime date;
  final bool done;
  final bool isToday;
  final bool isFuture;
}

/// Streak/stack statistics for a recurring [TaskItem].
class TaskStreak {
  const TaskStreak({
    required this.current,
    required this.best,
    required this.totalDone,
    required this.doneToday,
    required this.dueToday,
    required this.atRisk,
    required this.recentSlots,
    required this.nextMilestone,
  });

  static const empty = TaskStreak(
    current: 0,
    best: 0,
    totalDone: 0,
    doneToday: false,
    dueToday: false,
    atRisk: false,
    recentSlots: [],
    nextMilestone: 3,
  );

  /// Active consecutive completed occurrences.
  final int current;

  /// All-time longest consecutive streak.
  final int best;

  /// Total completed occurrences recorded.
  final int totalDone;

  /// Whether today's scheduled occurrence has been ticked off.
  final bool doneToday;

  /// Whether today has a scheduled occurrence for this task.
  final bool dueToday;

  /// True when a streak (> 0) is active and today's occurrence is still pending.
  final bool atRisk;

  /// Up to 7 recent (or upcoming) scheduled occurrences for the visual stack bar.
  final List<StreakSlot> recentSlots;

  /// Next stack milestone target (e.g. 3, 7, 14, 30, 60, 100...).
  final int nextMilestone;

  /// Short Vietnamese tier label matching the current stack level.
  String get tierLabel {
    if (current >= 30) return 'Huyền thoại';
    if (current >= 14) return 'Siêu chuỗi';
    if (current >= 7) return 'Bền bỉ';
    if (current >= 3) return 'Giữ nhịp';
    if (current >= 1) return 'Khởi động';
    return 'Chưa có chuỗi';
  }
}

/// A to-do item, either done once at [startAt] or repeated from [startAt]
/// (daily, on chosen weekdays, or monthly) until the optional [endDate].
class TaskItem {
  const TaskItem({
    this.id = '',
    required this.title,
    this.note = '',
    this.repeat = TaskRepeat.none,
    this.weekdays = const [],
    required this.startAt,
    this.endDate,
    this.remind = true,
    this.completedAt,
    this.doneDays = const {},
    this.bestStreak = 0,
    this.linkedModule,
    this.createdAt,
  });

  /// Firestore document id; empty until the task is saved.
  final String id;
  final String title;
  final String note;
  final TaskRepeat repeat;

  /// [DateTime.monday]..[DateTime.sunday], used when [repeat] is weekly.
  final List<int> weekdays;

  /// Date and time of the first occurrence; its time of day is reused by
  /// every repetition.
  final DateTime startAt;

  /// Last day (inclusive) a recurring task repeats on.
  final DateTime? endDate;

  /// Whether a notification is shown at each occurrence.
  final bool remind;

  /// When a one-time task was ticked off.
  final DateTime? completedAt;

  /// Days ([dayKey]) on which a recurring task's occurrence was ticked off.
  final Set<String> doneDays;

  /// Archived best streak preserved even when very old [doneDays] are pruned.
  final int bestStreak;

  /// Optional module linked to this habit (e.g. `'health'` for Notion workouts).
  final String? linkedModule;
  final DateTime? createdAt;

  bool get isRecurring => repeat != TaskRepeat.none;
  bool get isHealthLinked => linkedModule == 'health';

  static String dayKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  DateTime _at(DateTime day) =>
      DateTime(day.year, day.month, day.day, startAt.hour, startAt.minute);

  /// Weekdays the task repeats on; defaults to the start date's weekday.
  Set<int> get effectiveWeekdays =>
      weekdays.isEmpty ? {startAt.weekday} : weekdays.toSet();

  /// Occurrences at or after [from], in order, stopping after [endDate].
  /// Infinite for open-ended recurring tasks, so callers must limit it.
  Iterable<DateTime> occurrencesFrom(DateTime from) sync* {
    final end = endDate;
    final lastMoment = end == null
        ? null
        : DateTime(end.year, end.month, end.day, 23, 59, 59);
    bool afterEnd(DateTime value) =>
        lastMoment != null && value.isAfter(lastMoment);

    switch (repeat) {
      case TaskRepeat.none:
        if (!startAt.isBefore(from)) yield startAt;

      case TaskRepeat.daily:
      case TaskRepeat.weekly:
        final days = repeat == TaskRepeat.daily
            ? const {1, 2, 3, 4, 5, 6, 7}
            : effectiveWeekdays;
        final startDay = _dateOnly(startAt);
        final fromDay = _dateOnly(from);
        var day = fromDay.isAfter(startDay) ? fromDay : startDay;
        // Ten years of days is far more than any caller takes.
        for (var i = 0; i < 3660; i++) {
          if (afterEnd(day)) return;
          if (days.contains(day.weekday)) {
            final occurrence = _at(day);
            if (!occurrence.isBefore(from)) {
              if (afterEnd(occurrence)) return;
              yield occurrence;
            }
          }
          day = DateTime(day.year, day.month, day.day + 1);
        }

      case TaskRepeat.monthly:
        for (var i = 0; i < 1200; i++) {
          final month = DateTime(startAt.year, startAt.month + i);
          final lastDayOfMonth = DateTime(month.year, month.month + 1, 0).day;
          final occurrence = _at(
            DateTime(
              month.year,
              month.month,
              math.min(startAt.day, lastDayOfMonth),
            ),
          );
          if (occurrence.isBefore(from)) continue;
          if (afterEnd(occurrence)) return;
          yield occurrence;
        }
    }
  }

  /// The occurrence the user still has to do: for a one-time task its date
  /// (even if overdue), for a recurring task the first occurrence from today
  /// that isn't ticked off. `null` when nothing is left.
  DateTime? nextPending(DateTime now) {
    if (!isRecurring) return completedAt == null ? startAt : null;
    for (final occurrence in occurrencesFrom(_dateOnly(now)).take(400)) {
      if (!doneDays.contains(dayKey(occurrence))) return occurrence;
    }
    return null;
  }

  /// Whether a recurring task has an occurrence today that was ticked off.
  bool isDoneOn(DateTime day) =>
      isRecurring &&
      doneDays.contains(dayKey(day)) &&
      occurrencesFrom(
        _dateOnly(day),
      ).take(1).any((occurrence) => dayKey(occurrence) == dayKey(day));

  /// Nothing left to do: a completed one-time task, or a recurring task
  /// whose last occurrence is done or past.
  bool isFinished(DateTime now) => nextPending(now) == null;

  static const _milestones = [3, 7, 14, 30, 60, 100, 180, 365];

  static int _nextMilestoneFor(int streak) {
    for (final m in _milestones) {
      if (streak < m) return m;
    }
    return ((streak ~/ 100) + 1) * 100;
  }

  /// Computes streak / stack statistics for a recurring task at [now].
  TaskStreak streakInfo(DateTime now, {int slotCount = 7}) {
    if (!isRecurring) return TaskStreak.empty;

    final today = _dateOnly(now);
    final todayKey = dayKey(today);
    final startDay = _dateOnly(startAt);

    // Collect scheduled occurrences from startAt up through today (and any
    // early-completed future occurrences).
    final latestDoneDate = _latestDoneDate();
    final scanEndDay = latestDoneDate != null && latestDoneDate.isAfter(today)
        ? latestDoneDate
        : today;

    final scheduled = <DateTime>[];
    for (final occurrence in occurrencesFrom(startDay)) {
      final occDay = _dateOnly(occurrence);
      if (occDay.isAfter(scanEndDay)) break;
      scheduled.add(occDay);
    }

    final dueToday = scheduled.any((d) => dayKey(d) == todayKey);
    final doneToday = dueToday && doneDays.contains(todayKey);

    // Longest run across all scheduled occurrences in history.
    var longestRun = 0;
    var running = 0;
    for (final day in scheduled) {
      if (doneDays.contains(dayKey(day))) {
        running++;
        if (running > longestRun) longestRun = running;
      } else {
        running = 0;
      }
    }

    // Current streak: walk backwards from the latest relevant occurrence.
    // - Include any contiguous done occurrences up to scanEndDay (supports early
    //   tick-off of the next occurrence).
    // - If today is due and not yet done, don't break the streak yet; count
    //   backwards from the immediately preceding scheduled occurrence.
    var current = 0;
    if (scheduled.isNotEmpty) {
      var idx = scheduled.length - 1;
      // Skip un-ticked future dates (if any exist before latestDoneDate).
      while (idx >= 0 &&
          scheduled[idx].isAfter(today) &&
          !doneDays.contains(dayKey(scheduled[idx]))) {
        idx--;
      }
      // If today is due and not ticked yet (and nothing future was ticked),
      // give the user until the end of today before breaking the streak.
      if (idx >= 0 &&
          dayKey(scheduled[idx]) == todayKey &&
          !doneDays.contains(todayKey)) {
        idx--;
      }
      while (idx >= 0 && doneDays.contains(dayKey(scheduled[idx]))) {
        current++;
        idx--;
      }
    }

    // Build visual slots (up to [slotCount]) showing recent history and, if
    // the task recently started, upcoming scheduled occurrences to fill the bar.
    final pastAndToday = scheduled
        .where((d) => !d.isAfter(today) || doneDays.contains(dayKey(d)))
        .toList();
    final slotDates = <DateTime>[];
    if (pastAndToday.length >= slotCount) {
      slotDates.addAll(pastAndToday.sublist(pastAndToday.length - slotCount));
    } else {
      slotDates.addAll(pastAndToday);
      final searchFrom = slotDates.isEmpty
          ? startDay
          : DateTime(
              slotDates.last.year,
              slotDates.last.month,
              slotDates.last.day + 1,
            );
      for (final occ in occurrencesFrom(searchFrom)) {
        if (slotDates.length >= slotCount) break;
        final occDay = _dateOnly(occ);
        if (slotDates.isEmpty || dayKey(slotDates.last) != dayKey(occDay)) {
          slotDates.add(occDay);
        }
      }
    }

    final recentSlots = [
      for (final d in slotDates)
        StreakSlot(
          date: d,
          done: doneDays.contains(dayKey(d)),
          isToday: dayKey(d) == todayKey,
          isFuture: d.isAfter(today),
        ),
    ];

    final effectiveBest = math.max(bestStreak, math.max(longestRun, current));
    return TaskStreak(
      current: current,
      best: effectiveBest,
      totalDone: doneDays.length,
      doneToday: doneToday,
      dueToday: dueToday,
      atRisk: current > 0 && dueToday && !doneToday,
      recentSlots: recentSlots,
      nextMilestone: _nextMilestoneFor(current),
    );
  }

  DateTime? _latestDoneDate() {
    DateTime? latest;
    for (final key in doneDays) {
      final parsed = DateTime.tryParse(key);
      if (parsed == null) continue;
      final d = _dateOnly(parsed);
      if (latest == null || d.isAfter(latest)) latest = d;
    }
    return latest;
  }

  /// "08:00 · Hằng tuần T2, T4" style description of the schedule.
  String scheduleLabel() {
    final time =
        '${startAt.hour.toString().padLeft(2, '0')}:'
        '${startAt.minute.toString().padLeft(2, '0')}';
    switch (repeat) {
      case TaskRepeat.none:
        return time;
      case TaskRepeat.daily:
        return '$time · Hằng ngày';
      case TaskRepeat.weekly:
        final days = effectiveWeekdays.toList()..sort();
        return '$time · ${days.length == 7 ? 'Hằng ngày' : days.map((d) => weekdayShortNames[d - 1]).join(', ')}';
      case TaskRepeat.monthly:
        return '$time · Ngày ${startAt.day} hằng tháng';
    }
  }

  /// Ticks off (or un-ticks) the occurrence on [day] for recurring tasks,
  /// or the whole task for one-time tasks.
  TaskItem toggledOn(DateTime day, {required DateTime now}) {
    if (!isRecurring) {
      return copyWith(
        completedAt: completedAt == null ? now : null,
        clearCompletedAt: completedAt != null,
      );
    }
    final key = dayKey(day);
    final cutoff = dayKey(now.subtract(const Duration(days: 730)));
    final pruned = doneDays.any((d) => d.compareTo(cutoff) < 0);
    final archivedBest = pruned
        ? math.max(bestStreak, streakInfo(now).best)
        : bestStreak;
    final days = {...doneDays.where((d) => d.compareTo(cutoff) >= 0)};
    if (!days.remove(key)) days.add(key);
    return copyWith(doneDays: days, bestStreak: archivedBest);
  }

  TaskItem copyWith({
    String? id,
    String? title,
    String? note,
    TaskRepeat? repeat,
    List<int>? weekdays,
    DateTime? startAt,
    DateTime? endDate,
    bool clearEndDate = false,
    bool? remind,
    DateTime? completedAt,
    bool clearCompletedAt = false,
    Set<String>? doneDays,
    int? bestStreak,
    String? linkedModule,
    bool clearLinkedModule = false,
  }) {
    return TaskItem(
      id: id ?? this.id,
      title: title ?? this.title,
      note: note ?? this.note,
      repeat: repeat ?? this.repeat,
      weekdays: weekdays ?? this.weekdays,
      startAt: startAt ?? this.startAt,
      endDate: clearEndDate ? null : (endDate ?? this.endDate),
      remind: remind ?? this.remind,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
      doneDays: doneDays ?? this.doneDays,
      bestStreak: bestStreak ?? this.bestStreak,
      linkedModule: clearLinkedModule
          ? null
          : (linkedModule ?? this.linkedModule),
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'title': title,
      'note': note,
      'repeat': repeat.name,
      'weekdays': weekdays,
      'startAt': Timestamp.fromDate(startAt),
      'endDate': endDate == null ? null : Timestamp.fromDate(endDate!),
      'remind': remind,
      'completedAt': completedAt == null
          ? null
          : Timestamp.fromDate(completedAt!),
      'doneDays': doneDays.toList()..sort(),
      'bestStreak': bestStreak,
      if (linkedModule != null) 'linkedModule': linkedModule,
    };
  }

  factory TaskItem.fromFirestore(String id, Map<String, dynamic> data) {
    DateTime? date(Object? value) => value is Timestamp ? value.toDate() : null;

    return TaskItem(
      id: id,
      title: data['title'] as String? ?? '',
      note: data['note'] as String? ?? '',
      repeat: TaskRepeat.fromName(data['repeat'] as String?),
      weekdays: [
        for (final day in data['weekdays'] as List? ?? const [])
          if (day is num) day.toInt(),
      ],
      startAt: date(data['startAt']) ?? DateTime.now(),
      endDate: date(data['endDate']),
      remind: data['remind'] as bool? ?? true,
      completedAt: date(data['completedAt']),
      doneDays: {
        for (final day in data['doneDays'] as List? ?? const []) day.toString(),
      },
      bestStreak: (data['bestStreak'] as num?)?.toInt() ?? 0,
      linkedModule: data['linkedModule'] as String?,
      createdAt: date(data['createdAt']),
    );
  }
}
