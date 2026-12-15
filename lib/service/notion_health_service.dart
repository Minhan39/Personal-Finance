import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/health_exercise.dart';
import '../models/task_item.dart';
import 'exercise_illustration_service.dart';
import 'task_service.dart';

/// Result returned when fetching the Health workspace snapshot.
class HealthWorkspaceData {
  const HealthWorkspaceData({
    required this.exercises,
    required this.logs,
    required this.config,
    required this.fromNotion,
    this.syncError,
  });

  final List<HealthExercise> exercises;
  final List<WorkoutLogEntry> logs;
  final NotionHealthConfig config;
  final bool fromNotion;
  final String? syncError;
}

/// Result of completing a workout session (streak update + 2-way Notion log).
class WorkoutCompletionResult {
  const WorkoutCompletionResult({
    required this.entry,
    required this.streakUpdated,
    required this.newStreak,
    required this.syncedToNotion,
    this.notionError,
  });

  final WorkoutLogEntry entry;
  final bool streakUpdated;
  final int newStreak;
  final bool syncedToNotion;
  final String? notionError;
}

/// 2-way Notion Health & Workout service:
/// - Reads exercises (including uploaded Media images/GIFs and external URLs)
///   from the Notion "Bài tập Sức khỏe" database.
/// - Writes completed sessions back to the Notion "Nhật ký tập luyện" database.
/// - Automatically increments the linked recurring Health habit streak in
///   [TaskService] so Home, Tasks, and Health stay 100% in sync.
class NotionHealthService {
  NotionHealthService._();

  static const _notionVersion = '2022-06-28';
  static const _baseUrl = 'https://api.notion.com/v1';

  static const _prefToken = 'notion_health_token';
  static const _prefExerciseDb = 'notion_health_exercise_db';
  static const _prefLogDb = 'notion_health_log_db';
  static const _prefExerciseCache = 'notion_health_exercises_cache';
  static const _prefLocalLogs = 'notion_health_local_logs';

  static Dio _client(String token) => Dio(
    BaseOptions(
      baseUrl: _baseUrl,
      connectTimeout: const Duration(seconds: 12),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'Authorization': 'Bearer ${token.trim()}',
        'Notion-Version': _notionVersion,
        'Content-Type': 'application/json',
      },
    ),
  );

  /// Normalizes a pasted Notion URL or raw UUID into a clean 32-char or dashed ID.
  static String normalizeDatabaseId(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final match = RegExp(
      r'([0-9a-fA-F]{8}-?[0-9a-fA-F]{4}-?[0-9a-fA-F]{4}-?[0-9a-fA-F]{4}-?[0-9a-fA-F]{12})',
    ).firstMatch(trimmed);
    return match?.group(1) ?? trimmed;
  }

  static Future<NotionHealthConfig> loadConfig() async {
    final prefs = await SharedPreferences.getInstance();
    final savedExerciseDb = prefs.getString(_prefExerciseDb);
    final savedLogDb = prefs.getString(_prefLogDb);
    return NotionHealthConfig(
      token: prefs.getString(_prefToken) ?? '',
      exerciseDatabaseId:
          savedExerciseDb != null && savedExerciseDb.trim().isNotEmpty
          ? savedExerciseDb
          : NotionHealthDefaults.exerciseDatabaseId,
      logDatabaseId: savedLogDb != null && savedLogDb.trim().isNotEmpty
          ? savedLogDb
          : NotionHealthDefaults.logDatabaseId,
    );
  }

  static Future<void> saveConfig(NotionHealthConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefToken, config.token.trim());
    await prefs.setString(
      _prefExerciseDb,
      normalizeDatabaseId(config.exerciseDatabaseId),
    );
    await prefs.setString(_prefLogDb, normalizeDatabaseId(config.logDatabaseId));
  }

  static Future<List<HealthExercise>> _loadCachedExercises() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefExerciseCache);
      if (raw == null || raw.isEmpty) return HealthExercise.starterExercises;
      final list = jsonDecode(raw) as List;
      final parsed = [
        for (final item in list)
          if (item is Map<String, dynamic>) HealthExercise.fromJson(item),
      ];
      return parsed.isEmpty ? HealthExercise.starterExercises : parsed;
    } catch (_) {
      return HealthExercise.starterExercises;
    }
  }

  static Future<void> _saveCachedExercises(List<HealthExercise> items) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefExerciseCache,
        jsonEncode([for (final e in items) e.toJson()]),
      );
    } catch (_) {}
  }

  static Future<List<WorkoutLogEntry>> loadLocalLogs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefLocalLogs);
      if (raw == null || raw.isEmpty) return const [];
      final list = jsonDecode(raw) as List;
      return [
        for (final item in list)
          if (item is Map<String, dynamic>) WorkoutLogEntry.fromJson(item),
      ]..sort((a, b) => b.date.compareTo(a.date));
    } catch (_) {
      return const [];
    }
  }

  static Future<void> _saveLocalLogs(List<WorkoutLogEntry> logs) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _prefLocalLogs,
        jsonEncode([for (final log in logs.take(120)) log.toJson()]),
      );
    } catch (_) {}
  }

  /// Loads exercises and workout logs, syncing live from Notion when configured
  /// and falling back gracefully to cached/starter exercises offline.
  static Future<HealthWorkspaceData> loadWorkspace() async {
    final config = await loadConfig();
    final localLogs = await loadLocalLogs();

    if (!config.isConfigured) {
      final cached = await _loadCachedExercises();
      final enriched = await ExerciseIllustrationService.enrichExercises(cached);
      return HealthWorkspaceData(
        exercises: enriched,
        logs: localLogs,
        config: config,
        fromNotion: false,
      );
    }

    try {
      final fetched = await fetchExercises(config);
      final exercises = await ExerciseIllustrationService.enrichExercises(
        fetched,
      );
      await _saveCachedExercises(exercises);

      List<WorkoutLogEntry> mergedLogs = localLogs;
      if (config.canSyncLogs) {
        try {
          final remoteLogs = await fetchWorkoutLogs(config);
          mergedLogs = _mergeLogs(localLogs, remoteLogs);
          await _saveLocalLogs(mergedLogs);
        } catch (error) {
          debugPrint('Notion log read skipped: $error');
        }
      }

      return HealthWorkspaceData(
        exercises: exercises.isEmpty
            ? HealthExercise.starterExercises
            : exercises,
        logs: mergedLogs,
        config: config,
        fromNotion: true,
      );
    } catch (error) {
      debugPrint('Notion Health sync failed: $error');
      final cached = await _loadCachedExercises();
      final enriched = await ExerciseIllustrationService.enrichExercises(
        cached,
        fetchRemoteCatalog: false,
      );
      return HealthWorkspaceData(
        exercises: enriched,
        logs: localLogs,
        config: config,
        fromNotion: false,
        syncError: _friendlyError(error),
      );
    }
  }

  /// Queries the Notion exercises database and parses every row into
  /// [HealthExercise] (accepting both English and Vietnamese column names).
  static Future<List<HealthExercise>> fetchExercises(
    NotionHealthConfig config,
  ) async {
    final dbId = normalizeDatabaseId(config.exerciseDatabaseId);
    final dio = _client(config.token);
    final response = await dio.post<Map<String, dynamic>>(
      '/databases/$dbId/query',
      data: {'page_size': 100},
    );

    final results = response.data?['results'];
    if (results is! List) return const [];

    final items = <HealthExercise>[];
    for (final raw in results) {
      if (raw is! Map<String, dynamic>) continue;
      final parsed = parseExercisePage(raw);
      if (parsed != null) items.add(parsed);
    }

    items.sort((a, b) {
      final byOrder = a.order.compareTo(b.order);
      return byOrder != 0 ? byOrder : a.name.compareTo(b.name);
    });
    return items;
  }

  /// Queries recent workout log rows from the Notion "Nhật ký tập luyện" DB.
  static Future<List<WorkoutLogEntry>> fetchWorkoutLogs(
    NotionHealthConfig config,
  ) async {
    final dbId = normalizeDatabaseId(config.logDatabaseId);
    final dio = _client(config.token);
    final response = await dio.post<Map<String, dynamic>>(
      '/databases/$dbId/query',
      data: {
        'page_size': 50,
        'sorts': [
          {'timestamp': 'created_time', 'direction': 'descending'},
        ],
      },
    );

    final results = response.data?['results'];
    if (results is! List) return const [];

    final logs = <WorkoutLogEntry>[];
    for (final raw in results) {
      if (raw is! Map<String, dynamic>) continue;
      final parsed = parseLogPage(raw);
      if (parsed != null) logs.add(parsed);
    }
    return logs;
  }

  /// Verifies a Notion integration token and database access, returning a
  /// concise Vietnamese summary string on success.
  static Future<String> testConnection(NotionHealthConfig config) async {
    if (!config.isConfigured) {
      throw StateError('Vui lòng nhập Notion Integration Token và Database ID.');
    }
    final exercises = await fetchExercises(config);
    var logStatus = 'chưa gắn bảng Nhật ký';
    if (config.canSyncLogs) {
      final dbId = normalizeDatabaseId(config.logDatabaseId);
      await _client(config.token).get<Map<String, dynamic>>('/databases/$dbId');
      logStatus = 'đã sẵn sàng ghi 2 chiều lên Nhật ký';
    }
    return 'Kết nối thành công · ${exercises.length} bài tập · $logStatus.';
  }

  /// Completes a workout session:
  /// 1. Increments (or auto-creates) the linked recurring Health habit streak.
  /// 2. Saves the log locally immediately.
  /// 3. Pushes the log row 2-way to Notion's "Nhật ký tập luyện" database.
  static Future<WorkoutCompletionResult> completeWorkout({
    required String sessionName,
    required int durationMinutes,
    required int exerciseCount,
    required int setsCompleted,
    required bool allCompleted,
    String notes = '',
  }) async {
    final now = DateTime.now();
    final streakResult = await _completeLinkedHealthStreak(now);

    var entry = WorkoutLogEntry(
      id: 'local-${now.millisecondsSinceEpoch}',
      sessionName: sessionName,
      date: now,
      durationMinutes: durationMinutes < 1 ? 1 : durationMinutes,
      exerciseCount: exerciseCount,
      setsCompleted: setsCompleted,
      streakCount: streakResult.streak,
      status: allCompleted ? 'Hoàn thành' : 'Tập một phần',
      notes: notes,
      syncedToNotion: false,
    );

    final config = await loadConfig();
    String? notionError;
    if (config.canSyncLogs) {
      try {
        await _pushWorkoutLogToNotion(config, entry);
        entry = entry.copyWith(syncedToNotion: true);
      } catch (error) {
        debugPrint('Notion 2-way log push failed: $error');
        notionError = _friendlyError(error);
      }
    }

    final existing = await loadLocalLogs();
    await _saveLocalLogs([entry, ...existing]);

    return WorkoutCompletionResult(
      entry: entry,
      streakUpdated: streakResult.updated,
      newStreak: streakResult.streak,
      syncedToNotion: entry.syncedToNotion,
      notionError: notionError,
    );
  }

  static Future<({bool updated, int streak})> _completeLinkedHealthStreak(
    DateTime now,
  ) async {
    try {
      final tasks = await TaskService.watch()
          .first
          .timeout(const Duration(seconds: 6));
      final linked = tasks.where((t) => t.isRecurring && t.isHealthLinked);
      TaskItem target;
      if (linked.isNotEmpty) {
        target = linked.first;
      } else {
        // Also match an existing exercise habit by title if present.
        final byTitle = tasks.where(
          (t) =>
              t.isRecurring &&
              (t.title.toLowerCase().contains('tập') ||
                  t.title.toLowerCase().contains('sức khỏe') ||
                  t.title.toLowerCase().contains('thể dục')),
        );
        if (byTitle.isNotEmpty) {
          target = byTitle.first.copyWith(linkedModule: 'health');
        } else {
          target = TaskItem(
            title: 'Tập luyện Sức khỏe (Notion)',
            note: 'Tự động tích chuỗi khi hoàn thành buổi tập từ Notion.',
            repeat: TaskRepeat.daily,
            startAt: DateTime(now.year, now.month, now.day, 18, 0),
            remind: false,
            linkedModule: 'health',
          );
        }
      }

      if (target.isDoneOn(now)) {
        return (updated: false, streak: target.streakInfo(now).current);
      }

      final updated = target.toggledOn(now, now: now);
      await TaskService.save(updated);
      return (updated: true, streak: updated.streakInfo(now).current);
    } catch (error) {
      debugPrint('Could not update linked health streak: $error');
      return (updated: false, streak: 1);
    }
  }

  static Future<void> _pushWorkoutLogToNotion(
    NotionHealthConfig config,
    WorkoutLogEntry entry,
  ) async {
    final dbId = normalizeDatabaseId(config.logDatabaseId);
    final dio = _client(config.token);
    await dio.post<Map<String, dynamic>>(
      '/pages',
      data: {
        'parent': {'database_id': dbId},
        'icon': {'type': 'emoji', 'emoji': '🌿'},
        'properties': {
          'Session': {
            'title': [
              {
                'text': {'content': entry.sessionName},
              },
            ],
          },
          'Date': {
            'date': {'start': entry.dayKey},
          },
          'DurationMin': {'number': entry.durationMinutes},
          'Exercises': {'number': entry.exerciseCount},
          'SetsDone': {'number': entry.setsCompleted},
          'Streak': {'number': entry.streakCount},
          'Status': {
            'select': {'name': entry.status},
          },
          if (entry.notes.trim().isNotEmpty)
            'Notes': {
              'rich_text': [
                {
                  'text': {'content': entry.notes.trim()},
                },
              ],
            },
        },
      },
    );
  }

  static List<WorkoutLogEntry> _mergeLogs(
    List<WorkoutLogEntry> local,
    List<WorkoutLogEntry> remote,
  ) {
    final byKey = <String, WorkoutLogEntry>{};
    for (final item in remote) {
      byKey['${item.dayKey}|${item.sessionName}'] = item;
    }
    for (final item in local) {
      byKey.putIfAbsent('${item.dayKey}|${item.sessionName}', () => item);
    }
    return byKey.values.toList()..sort((a, b) => b.date.compareTo(a.date));
  }

  /// Parses one Notion page JSON from the exercises database.
  @visibleForTesting
  static HealthExercise? parseExercisePage(Map<String, dynamic> page) {
    final props = page['properties'];
    if (props is! Map<String, dynamic>) return null;

    final name = _readTitle(props, const ['Name', 'Tên bài tập', 'Bài tập']);
    if (name.isEmpty) return null;

    final active = _readCheckbox(props, const ['Active', 'Đang dùng'], true);
    final muscle = _readSelect(
      props,
      const ['Muscle', 'Nhóm cơ', 'Phân loại'],
      'Core',
    );
    final days = _readMultiSelect(props, const ['Days', 'Ngày tập', 'Lịch']);
    final sets = _readNumber(props, const ['Sets', 'Số hiệp'], 3);
    final reps = _readRichText(
      props,
      const ['Reps', 'Số lần / Giây', 'Số lần'],
      '12 lần',
    );
    final restSec = _readNumber(
      props,
      const ['RestSec', 'Nghỉ (giây)', 'Nghỉ'],
      30,
    );
    final order = _readNumber(props, const ['Order', 'Thứ tự'], 99);
    final notes = _readRichText(
      props,
      const ['Notes', 'Ghi chú kỹ thuật', 'Ghi chú'],
      '',
    );

    final mediaUrls = _readFileUrls(props, const ['Media', 'Minh họa', 'Ảnh']);
    final explicitUrl =
        _readUrl(props, const ['ImageUrl', 'Link ảnh / GIF', 'URL']) ??
        _readCoverUrl(page);

    List<String> resolvedFrames;
    if (mediaUrls.length >= 2) {
      resolvedFrames = mediaUrls;
    } else if (mediaUrls.length == 1) {
      resolvedFrames = ExerciseIllustrationService.expandUrlToFrames(
        mediaUrls.first,
      );
    } else if (explicitUrl != null) {
      resolvedFrames = ExerciseIllustrationService.expandUrlToFrames(
        explicitUrl,
      );
    } else {
      resolvedFrames = const [];
    }

    final icon = page['icon'];
    final emoji = icon is Map<String, dynamic> && icon['type'] == 'emoji'
        ? (icon['emoji']?.toString() ?? '💪')
        : '💪';

    return HealthExercise(
      id: page['id']?.toString() ?? name,
      name: name,
      muscle: muscle,
      days: days,
      sets: sets < 1 ? 1 : sets,
      reps: reps.isEmpty ? '12 lần' : reps,
      restSec: restSec < 0 ? 0 : restSec,
      order: order,
      imageUrl: resolvedFrames.isNotEmpty ? resolvedFrames.first : null,
      imageUrls: resolvedFrames,
      notes: notes,
      active: active,
      iconEmoji: emoji,
    );
  }

  /// Parses one Notion page JSON from the workout logs database.
  @visibleForTesting
  static WorkoutLogEntry? parseLogPage(Map<String, dynamic> page) {
    final props = page['properties'];
    if (props is! Map<String, dynamic>) return null;

    final session = _readTitle(props, const ['Session', 'Buổi tập', 'Name']);
    if (session.isEmpty) return null;

    final dateStr = _readDate(props, const ['Date', 'Ngày']);
    final parsedDate =
        DateTime.tryParse(dateStr ?? '') ??
        DateTime.tryParse(page['created_time']?.toString() ?? '') ??
        DateTime.now();

    return WorkoutLogEntry(
      id: page['id']?.toString() ?? session,
      sessionName: session,
      date: parsedDate,
      durationMinutes: _readNumber(
        props,
        const ['DurationMin', 'Thời lượng (phút)'],
        10,
      ),
      exerciseCount: _readNumber(props, const ['Exercises', 'Số động tác'], 0),
      setsCompleted: _readNumber(
        props,
        const ['SetsDone', 'Số hiệp hoàn thành'],
        0,
      ),
      streakCount: _readNumber(props, const ['Streak', 'Chuỗi Stack'], 1),
      status: _readSelect(props, const ['Status', 'Trạng thái'], 'Hoàn thành'),
      notes: _readRichText(props, const ['Notes', 'Ghi chú'], ''),
      syncedToNotion: true,
    );
  }

  static Map<String, dynamic>? _findProp(
    Map<String, dynamic> props,
    List<String> keys,
  ) {
    for (final key in keys) {
      final exact = props[key];
      if (exact is Map<String, dynamic>) return exact;
    }
    final lowerKeys = keys.map((k) => k.toLowerCase()).toSet();
    for (final entry in props.entries) {
      if (lowerKeys.contains(entry.key.toLowerCase()) &&
          entry.value is Map<String, dynamic>) {
        return entry.value as Map<String, dynamic>;
      }
    }
    return null;
  }

  static String _readTitle(Map<String, dynamic> props, List<String> keys) {
    final prop = _findProp(props, keys);
    final list = prop?['title'];
    if (list is List) {
      return list
          .whereType<Map<String, dynamic>>()
          .map((t) => t['plain_text']?.toString() ?? '')
          .join()
          .trim();
    }
    // Fall back to whichever property has type == 'title'.
    for (final value in props.values) {
      if (value is Map<String, dynamic> && value['type'] == 'title') {
        final titleList = value['title'];
        if (titleList is List) {
          return titleList
              .whereType<Map<String, dynamic>>()
              .map((t) => t['plain_text']?.toString() ?? '')
              .join()
              .trim();
        }
      }
    }
    return '';
  }

  static String _readRichText(
    Map<String, dynamic> props,
    List<String> keys,
    String fallback,
  ) {
    final prop = _findProp(props, keys);
    final list = prop?['rich_text'];
    if (list is! List) return fallback;
    final text = list
        .whereType<Map<String, dynamic>>()
        .map((t) => t['plain_text']?.toString() ?? '')
        .join()
        .trim();
    return text.isEmpty ? fallback : text;
  }

  static String _readSelect(
    Map<String, dynamic> props,
    List<String> keys,
    String fallback,
  ) {
    final prop = _findProp(props, keys);
    final select = prop?['select'];
    if (select is Map<String, dynamic> && select['name'] != null) {
      return select['name'].toString();
    }
    return fallback;
  }

  static List<String> _readMultiSelect(
    Map<String, dynamic> props,
    List<String> keys,
  ) {
    final prop = _findProp(props, keys);
    final list = prop?['multi_select'];
    if (list is! List) return const [];
    return [
      for (final item in list)
        if (item is Map<String, dynamic> && item['name'] != null)
          item['name'].toString(),
    ];
  }

  static int _readNumber(
    Map<String, dynamic> props,
    List<String> keys,
    int fallback,
  ) {
    final prop = _findProp(props, keys);
    final n = prop?['number'];
    return n is num ? n.round() : fallback;
  }

  static bool _readCheckbox(
    Map<String, dynamic> props,
    List<String> keys,
    bool fallback,
  ) {
    final prop = _findProp(props, keys);
    final b = prop?['checkbox'];
    return b is bool ? b : fallback;
  }

  static String? _readDate(Map<String, dynamic> props, List<String> keys) {
    final prop = _findProp(props, keys);
    final date = prop?['date'];
    if (date is Map<String, dynamic>) return date['start']?.toString();
    return null;
  }

  static String? _readUrl(Map<String, dynamic> props, List<String> keys) {
    final prop = _findProp(props, keys);
    final url = prop?['url']?.toString().trim();
    return url != null && url.isNotEmpty ? url : null;
  }

  static List<String> _readFileUrls(
    Map<String, dynamic> props,
    List<String> keys,
  ) {
    final prop = _findProp(props, keys);
    final files = prop?['files'];
    if (files is! List) return const [];
    final urls = <String>[];
    for (final file in files) {
      if (file is! Map<String, dynamic>) continue;
      final type = file['type']?.toString();
      if (type == 'file' && file['file'] is Map<String, dynamic>) {
        final url = (file['file'] as Map<String, dynamic>)['url']?.toString();
        if (url != null && url.isNotEmpty) urls.add(url);
      }
      if (type == 'external' && file['external'] is Map<String, dynamic>) {
        final url = (file['external'] as Map<String, dynamic>)['url']
            ?.toString();
        if (url != null && url.isNotEmpty) urls.add(url);
      }
    }
    return urls;
  }

  static String? _readCoverUrl(Map<String, dynamic> page) {
    final cover = page['cover'];
    if (cover is! Map<String, dynamic>) return null;
    final type = cover['type']?.toString();
    if (type == 'file' && cover['file'] is Map<String, dynamic>) {
      return (cover['file'] as Map<String, dynamic>)['url']?.toString();
    }
    if (type == 'external' && cover['external'] is Map<String, dynamic>) {
      return (cover['external'] as Map<String, dynamic>)['url']?.toString();
    }
    return null;
  }

  static String _friendlyError(Object error) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      if (status == 401) {
        return 'Notion Token không hợp lệ. Kiểm tra lại Secret trong Cài đặt Notion.';
      }
      if (status == 404) {
        return 'Không tìm thấy Database. Hãy chia sẻ trang "FinMan — Sức khỏe" cho Integration trên Notion.';
      }
      if (status == 400) {
        return 'Cấu trúc cột hoặc Database ID trên Notion không khớp.';
      }
      return 'Không kết nối được Notion API. Kiểm tra mạng và thử lại.';
    }
    return error.toString();
  }
}
