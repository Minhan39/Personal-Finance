import 'package:flutter/material.dart';

/// Default Notion database IDs created inside the user's "FinMan — Sức khỏe &
/// Luyện tập" workspace hub. Users can override them in Notion settings.
class NotionHealthDefaults {
  NotionHealthDefaults._();

  static const hubPageUrl =
      'https://app.notion.com/p/4377ca6a054a810eb7a6db57be77fd3b';
  static const exerciseDatabaseId = '4377ca6a-054a-81b8-8be4-f0ddbc948afd';
  static const logDatabaseId = '4377ca6a-054a-8178-a517-e426f6b435cb';
}

/// Persisted Notion integration credentials and linked database IDs.
class NotionHealthConfig {
  const NotionHealthConfig({
    this.token = '',
    this.exerciseDatabaseId = NotionHealthDefaults.exerciseDatabaseId,
    this.logDatabaseId = NotionHealthDefaults.logDatabaseId,
  });

  final String token;
  final String exerciseDatabaseId;
  final String logDatabaseId;

  bool get isConfigured =>
      token.trim().isNotEmpty && exerciseDatabaseId.trim().isNotEmpty;

  bool get canSyncLogs =>
      token.trim().isNotEmpty && logDatabaseId.trim().isNotEmpty;

  NotionHealthConfig copyWith({
    String? token,
    String? exerciseDatabaseId,
    String? logDatabaseId,
  }) {
    return NotionHealthConfig(
      token: token ?? this.token,
      exerciseDatabaseId: exerciseDatabaseId ?? this.exerciseDatabaseId,
      logDatabaseId: logDatabaseId ?? this.logDatabaseId,
    );
  }
}

/// One exercise / movement synced from the Notion "Bài tập Sức khỏe" database.
class HealthExercise {
  const HealthExercise({
    required this.id,
    required this.name,
    required this.muscle,
    required this.days,
    required this.sets,
    required this.reps,
    required this.restSec,
    required this.order,
    this.imageUrl,
    this.imageUrls = const [],
    this.isAutoIllustrated = false,
    this.notes = '',
    this.active = true,
    this.iconEmoji = '💪',
  });

  final String id;
  final String name;
  final String muscle;
  final List<String> days;
  final int sets;
  final String reps;
  final int restSec;
  final int order;
  final String? imageUrl;
  final List<String> imageUrls;
  final bool isAutoIllustrated;
  final String notes;
  final bool active;
  final String iconEmoji;

  /// All available illustration frame URLs (e.g. `[start.jpg, end.jpg]` for
  /// 2-frame motion preview, or a single uploaded GIF/image).
  List<String> get effectiveImages {
    if (imageUrls.isNotEmpty) return imageUrls;
    if (imageUrl != null && imageUrl!.trim().isNotEmpty) {
      return [imageUrl!.trim()];
    }
    return const [];
  }

  /// Primary thumbnail URL used in exercise lists.
  String? get primaryImageUrl =>
      effectiveImages.isNotEmpty ? effectiveImages.first : null;

  HealthExercise copyWith({
    String? imageUrl,
    List<String>? imageUrls,
    bool? isAutoIllustrated,
  }) {
    return HealthExercise(
      id: id,
      name: name,
      muscle: muscle,
      days: days,
      sets: sets,
      reps: reps,
      restSec: restSec,
      order: order,
      imageUrl: imageUrl ?? this.imageUrl,
      imageUrls: imageUrls ?? this.imageUrls,
      isAutoIllustrated: isAutoIllustrated ?? this.isAutoIllustrated,
      notes: notes,
      active: active,
      iconEmoji: iconEmoji,
    );
  }

  static const _weekdayLabels = ['T2', 'T3', 'T4', 'T5', 'T6', 'T7', 'CN'];

  /// Whether this exercise is scheduled for [date].
  bool isScheduledFor(DateTime date) {
    if (!active) return false;
    if (days.isEmpty) return true;
    final todayLabel = _weekdayLabels[date.weekday - 1];
    for (final raw in days) {
      final normalized = raw.trim().toLowerCase();
      if (normalized == 'hằng ngày' ||
          normalized == 'hang ngay' ||
          normalized == 'daily' ||
          normalized == 'mỗi ngày') {
        return true;
      }
      if (raw.trim().toUpperCase() == todayLabel) return true;
    }
    return false;
  }

  /// Extracts seconds when [reps] represents a timed hold (e.g. "45 giây",
  /// "60s", "1 phút"). Returns `null` for rep-based exercises.
  int? get timedSeconds {
    final lower = reps.toLowerCase();
    final secMatch = RegExp(r'(\d+)\s*(giây|giay|s\b|sec)').firstMatch(lower);
    if (secMatch != null) return int.tryParse(secMatch.group(1)!);
    final minMatch = RegExp(r'(\d+)\s*(phút|phut|min|m\b)').firstMatch(lower);
    if (minMatch != null) {
      final mins = int.tryParse(minMatch.group(1)!);
      return mins == null ? null : mins * 60;
    }
    return null;
  }

  /// Nordic-harmonized accent color per muscle group.
  Color get muscleColor {
    switch (muscle.trim().toLowerCase()) {
      case 'ngực':
        return const Color(0xFFB93838); // Mulled Holly Berry
      case 'lưng':
        return const Color(0xFF215B85); // Nordic Fjord
      case 'chân':
        return const Color(0xFF1B6B4A); // Deep Scandinavian Pine
      case 'core':
        return const Color(0xFFC4633B); // Warm Terracotta
      case 'giãn cơ':
        return const Color(0xFF3E7C71); // Winter Eucalyptus
      case 'cardio':
        return const Color(0xFFC89B2B); // Champagne Gold
      default:
        return const Color(0xFF143628);
    }
  }

  IconData get muscleIcon {
    switch (muscle.trim().toLowerCase()) {
      case 'ngực':
        return Icons.fitness_center_rounded;
      case 'lưng':
        return Icons.accessibility_new_rounded;
      case 'chân':
        return Icons.directions_run_rounded;
      case 'core':
        return Icons.local_fire_department_rounded;
      case 'giãn cơ':
        return Icons.self_improvement_rounded;
      case 'cardio':
        return Icons.bolt_rounded;
      default:
        return Icons.sports_gymnastics_rounded;
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'muscle': muscle,
    'days': days,
    'sets': sets,
    'reps': reps,
    'restSec': restSec,
    'order': order,
    'imageUrl': imageUrl,
    'imageUrls': imageUrls,
    'isAutoIllustrated': isAutoIllustrated,
    'notes': notes,
    'active': active,
    'iconEmoji': iconEmoji,
  };

  factory HealthExercise.fromJson(Map<String, dynamic> json) {
    return HealthExercise(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      muscle: json['muscle']?.toString() ?? 'Core',
      days: [
        for (final d in (json['days'] as List? ?? const [])) d.toString(),
      ],
      sets: (json['sets'] as num?)?.toInt() ?? 3,
      reps: json['reps']?.toString() ?? '12 lần',
      restSec: (json['restSec'] as num?)?.toInt() ?? 30,
      order: (json['order'] as num?)?.toInt() ?? 99,
      imageUrl: json['imageUrl']?.toString(),
      imageUrls: [
        for (final u in (json['imageUrls'] as List? ?? const [])) u.toString(),
      ],
      isAutoIllustrated: json['isAutoIllustrated'] as bool? ?? false,
      notes: json['notes']?.toString() ?? '',
      active: json['active'] as bool? ?? true,
      iconEmoji: json['iconEmoji']?.toString() ?? '💪',
    );
  }

  static const _freeDb =
      'https://cdn.jsdelivr.net/gh/yuhonas/free-exercise-db@main/exercises';

  /// Built-in mirror of the 8 starter Notion exercises (pre-paired with
  /// verified 2-frame `free-exercise-db` illustrations) so the Health module
  /// works cleanly immediately even before a Notion token is pasted.
  static const List<HealthExercise> starterExercises = [
    HealthExercise(
      id: 'starter-pushup',
      name: 'Chống đẩy (Push-up)',
      muscle: 'Ngực',
      days: ['T2', 'T4', 'T6'],
      sets: 3,
      reps: '12–15 lần',
      restSec: 45,
      order: 1,
      imageUrl: '$_freeDb/Pushups/0.jpg',
      imageUrls: ['$_freeDb/Pushups/0.jpg', '$_freeDb/Pushups/1.jpg'],
      notes:
          'Giữ thẳng từ đầu đến gót chân, siết bụng, hạ chậm 2 giây rồi đẩy mạnh lên.',
      iconEmoji: '💪',
    ),
    HealthExercise(
      id: 'starter-squat',
      name: 'Squat cơ bản (Bodyweight Squat)',
      muscle: 'Chân',
      days: ['T2', 'T4', 'T6'],
      sets: 3,
      reps: '15–20 lần',
      restSec: 45,
      order: 2,
      imageUrl: '$_freeDb/Bodyweight_Squat/0.jpg',
      imageUrls: [
        '$_freeDb/Bodyweight_Squat/0.jpg',
        '$_freeDb/Bodyweight_Squat/1.jpg',
      ],
      notes:
          'Chân rộng bằng vai, đẩy hông ra sau như ngồi ghế, đầu gối mở theo hướng mũi chân.',
      iconEmoji: '🦵',
    ),
    HealthExercise(
      id: 'starter-plank',
      name: 'Plank giữ thân thẳng',
      muscle: 'Core',
      days: ['Hằng ngày'],
      sets: 3,
      reps: '45 giây',
      restSec: 30,
      order: 3,
      imageUrl: '$_freeDb/Plank/0.jpg',
      imageUrls: ['$_freeDb/Plank/0.jpg', '$_freeDb/Plank/1.jpg'],
      notes:
          'Khuỷu tay vuông góc dưới vai, siết chặt cơ bụng & mông, không võng lưng dưới.',
      iconEmoji: '🔥',
    ),
    HealthExercise(
      id: 'starter-catcow',
      name: 'Giãn cơ cổ – vai – lưng (Cat-Cow)',
      muscle: 'Giãn cơ',
      days: ['Hằng ngày'],
      sets: 2,
      reps: '60 giây',
      restSec: 20,
      order: 4,
      imageUrl: '$_freeDb/Cat_Stretch/0.jpg',
      imageUrls: ['$_freeDb/Cat_Stretch/0.jpg', '$_freeDb/Cat_Stretch/1.jpg'],
      notes:
          'Hít vào võng lưng mở ngực, thở ra cuộn tròn lưng đẩy vai lên, nhịp thở chậm sâu.',
      iconEmoji: '🧘',
    ),
    HealthExercise(
      id: 'starter-superman',
      name: 'Superman nâng lưng dưới',
      muscle: 'Lưng',
      days: ['T3', 'T5', 'T7'],
      sets: 3,
      reps: '12 lần',
      restSec: 40,
      order: 1,
      imageUrl: '$_freeDb/Superman/0.jpg',
      imageUrls: ['$_freeDb/Superman/0.jpg', '$_freeDb/Superman/1.jpg'],
      notes:
          'Nằm sấp nâng đồng thời tay và chân lên khỏi sàn, giữ đỉnh 2 giây rồi hạ nhẹ.',
      iconEmoji: '🦅',
    ),
    HealthExercise(
      id: 'starter-lunge',
      name: 'Lunge bước chân luân phiên',
      muscle: 'Chân',
      days: ['T3', 'T5', 'T7'],
      sets: 3,
      reps: '10 lần / chân',
      restSec: 45,
      order: 2,
      imageUrl: '$_freeDb/Bodyweight_Walking_Lunge/0.jpg',
      imageUrls: [
        '$_freeDb/Bodyweight_Walking_Lunge/0.jpg',
        '$_freeDb/Bodyweight_Walking_Lunge/1.jpg',
      ],
      notes:
          'Bước dài về trước, hạ gối sau gần chạm sàn, giữ thân trên thẳng đứng.',
      iconEmoji: '🏃',
    ),
    HealthExercise(
      id: 'starter-jacks',
      name: 'Jumping Jacks bật nhảy',
      muscle: 'Cardio',
      days: ['T3', 'T5', 'T7', 'CN'],
      sets: 3,
      reps: '40 giây',
      restSec: 30,
      order: 3,
      imageUrl: '$_freeDb/Star_Jump/0.jpg',
      imageUrls: ['$_freeDb/Star_Jump/0.jpg', '$_freeDb/Star_Jump/1.jpg'],
      notes: 'Tiếp đất nhẹ bằng mũi chân, giữ nhịp thở đều để làm nóng toàn thân.',
      iconEmoji: '⚡',
    ),
    HealthExercise(
      id: 'starter-bridge',
      name: 'Glute Bridge nâng hông',
      muscle: 'Chân',
      days: ['T2', 'T4', 'T6', 'CN'],
      sets: 3,
      reps: '15 lần',
      restSec: 35,
      order: 4,
      imageUrl: '$_freeDb/Butt_Lift_Bridge/0.jpg',
      imageUrls: [
        '$_freeDb/Butt_Lift_Bridge/0.jpg',
        '$_freeDb/Butt_Lift_Bridge/1.jpg',
      ],
      notes:
          'Nằm ngửa co gối, đạp gót chân nâng hông lên thẳng hàng với vai, siết mông 1 giây.',
      iconEmoji: '🌿',
    ),
  ];
}

/// One completed workout log stored locally and synced 2-way to the Notion
/// "Nhật ký tập luyện" database.
class WorkoutLogEntry {
  const WorkoutLogEntry({
    required this.id,
    required this.sessionName,
    required this.date,
    required this.durationMinutes,
    required this.exerciseCount,
    required this.setsCompleted,
    required this.streakCount,
    this.status = 'Hoàn thành',
    this.notes = '',
    this.syncedToNotion = false,
  });

  final String id;
  final String sessionName;
  final DateTime date;
  final int durationMinutes;
  final int exerciseCount;
  final int setsCompleted;
  final int streakCount;
  final String status;
  final String notes;
  final bool syncedToNotion;

  String get dayKey =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  WorkoutLogEntry copyWith({bool? syncedToNotion, int? streakCount}) {
    return WorkoutLogEntry(
      id: id,
      sessionName: sessionName,
      date: date,
      durationMinutes: durationMinutes,
      exerciseCount: exerciseCount,
      setsCompleted: setsCompleted,
      streakCount: streakCount ?? this.streakCount,
      status: status,
      notes: notes,
      syncedToNotion: syncedToNotion ?? this.syncedToNotion,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'sessionName': sessionName,
    'date': date.toIso8601String(),
    'durationMinutes': durationMinutes,
    'exerciseCount': exerciseCount,
    'setsCompleted': setsCompleted,
    'streakCount': streakCount,
    'status': status,
    'notes': notes,
    'syncedToNotion': syncedToNotion,
  };

  factory WorkoutLogEntry.fromJson(Map<String, dynamic> json) {
    return WorkoutLogEntry(
      id: json['id']?.toString() ?? '',
      sessionName: json['sessionName']?.toString() ?? 'Buổi tập Sức khỏe',
      date: DateTime.tryParse(json['date']?.toString() ?? '') ?? DateTime.now(),
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 10,
      exerciseCount: (json['exerciseCount'] as num?)?.toInt() ?? 0,
      setsCompleted: (json['setsCompleted'] as num?)?.toInt() ?? 0,
      streakCount: (json['streakCount'] as num?)?.toInt() ?? 1,
      status: json['status']?.toString() ?? 'Hoàn thành',
      notes: json['notes']?.toString() ?? '',
      syncedToNotion: json['syncedToNotion'] as bool? ?? false,
    );
  }
}
