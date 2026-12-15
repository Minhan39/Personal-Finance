import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/health_exercise.dart';

/// Resolved illustration frames (usually 2 frames: start position & end
/// position) for a single exercise.
class ExerciseIllustration {
  const ExerciseIllustration({
    required this.urls,
    required this.matchedName,
    this.fromCatalog = true,
  });

  final List<String> urls;
  final String matchedName;
  final bool fromCatalog;
}

/// Automatically provides 2-frame step-by-step exercise illustrations from the
/// public-domain `yuhonas/free-exercise-db` dataset (880+ movements) via
/// jsDelivr CDN — zero API key required, cached locally for fast reuse.
///
/// Resolution order for each [HealthExercise]:
/// 1. User-supplied Notion `Media` / `ImageUrl` / `cover` (if it's a
///    `free-exercise-db` `.../0.jpg` URL, automatically pairs with `.../1.jpg`).
/// 2. Instant built-in Vietnamese + English synonym table for popular exercises
///    (works even completely offline without waiting for catalog download).
/// 3. Fuzzy token matching against the full cached 880+ exercise JSON catalog.
class ExerciseIllustrationService {
  ExerciseIllustrationService._();

  static const cdnBase =
      'https://cdn.jsdelivr.net/gh/yuhonas/free-exercise-db@main';
  static const catalogUrl = '$cdnBase/dist/exercises.json';
  static const imageBase = '$cdnBase/exercises/';

  static const _prefCatalogJson = 'free_exercise_db_catalog_v1';
  static const _prefCatalogUpdatedAt = 'free_exercise_db_updated_ms_v1';
  static const _cacheTtl = Duration(days: 7);

  static List<_CatalogEntry>? _memoryCatalog;
  static Future<List<_CatalogEntry>>? _inFlightLoad;

  /// Builds the `[0.jpg, 1.jpg]` jsDelivr CDN pair for a `free-exercise-db` ID.
  static List<String> framesForId(String exerciseId) => [
    '$imageBase$exerciseId/0.jpg',
    '$imageBase$exerciseId/1.jpg',
  ];

  /// If [url] points to a `free-exercise-db` `.../0.jpg` frame, automatically
  /// expands it into `[.../0.jpg, .../1.jpg]` so Workout Player can animate it.
  static List<String> expandUrlToFrames(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return const [];
    final match = RegExp(
      r'^(https://(?:cdn\.jsdelivr\.net/gh|raw\.githubusercontent\.com)/yuhonas/free-exercise-db(?:@|/)main/exercises/[^/]+)/0\.(jpg|jpeg|png)$',
      caseSensitive: false,
    ).firstMatch(trimmed);
    if (match != null) {
      final prefix = match.group(1)!;
      final ext = match.group(2)!;
      return ['$prefix/0.$ext', '$prefix/1.$ext'];
    }
    return [trimmed];
  }

  /// Built-in fast-path mappings from common Vietnamese & English exercise
  /// keywords to verified `free-exercise-db` IDs (every ID verified to contain
  /// both `0.jpg` and `1.jpg`).
  static const Map<String, String> _keywordToId = {
    'chong day': 'Pushups',
    'hit dat': 'Pushups',
    'push-up': 'Pushups',
    'push up': 'Pushups',
    'pushup': 'Pushups',
    'incline push': 'Incline_Push-Up',
    'decline push': 'Decline_Push-Up',
    'diamond push': 'Close-Grip_Push-Up_off_of_a_Dumbbell',
    'bodyweight squat': 'Bodyweight_Squat',
    'air squat': 'Bodyweight_Squat',
    'squat': 'Bodyweight_Squat',
    'ngoai xom': 'Bodyweight_Squat',
    'ngoi xom': 'Bodyweight_Squat',
    'goblet squat': 'Goblet_Squat',
    'sumo squat': 'Dumbbell_Squat',
    'jump squat': 'Freehand_Jump_Squat',
    'side plank': 'Side_Bridge',
    'plank': 'Plank',
    'cat-cow': 'Cat_Stretch',
    'cat cow': 'Cat_Stretch',
    'cat stretch': 'Cat_Stretch',
    'gian co': 'Cat_Stretch',
    'superman': 'Superman',
    'nang lung': 'Superman',
    'walking lunge': 'Bodyweight_Walking_Lunge',
    'lunge': 'Bodyweight_Walking_Lunge',
    'buoc chan': 'Bodyweight_Walking_Lunge',
    'jumping jack': 'Star_Jump',
    'bat nhay': 'Star_Jump',
    'star jump': 'Star_Jump',
    'glute bridge': 'Butt_Lift_Bridge',
    'butt lift': 'Butt_Lift_Bridge',
    'nang hong': 'Butt_Lift_Bridge',
    'hip thrust': 'Barbell_Hip_Thrust',
    'gap bung': 'Crunches',
    'crunch': 'Crunches',
    'sit-up': '3_4_Sit-Up',
    'sit up': '3_4_Sit-Up',
    'bicycle': 'Air_Bike',
    'dap xe': 'Air_Bike',
    'russian twist': 'Russian_Twist',
    'xoay eo': 'Russian_Twist',
    'leg raise': 'Flat_Bench_Lying_Leg_Raise',
    'nang chan': 'Flat_Bench_Lying_Leg_Raise',
    'mountain climber': 'Mountain_Climbers',
    'leo nui': 'Mountain_Climbers',
    'burpee': 'Burpee',
    'pull-up': 'Pullups',
    'pull up': 'Pullups',
    'pullup': 'Pullups',
    'keo xa': 'Pullups',
    'hit xa': 'Pullups',
    'chin-up': 'Chin-Up',
    'chin up': 'Chin-Up',
    'bench dip': 'Bench_Dips',
    'tricep dip': 'Dips_-_Triceps_Version',
    'dip': 'Dips_-_Triceps_Version',
    'deadlift': 'Barbell_Deadlift',
    'romanian deadlift': 'Romanian_Deadlift',
    'bench press': 'Barbell_Bench_Press_-_Medium_Grip',
    'day nguc': 'Barbell_Bench_Press_-_Medium_Grip',
    'shoulder press': 'Dumbbell_Shoulder_Press',
    'day vai': 'Dumbbell_Shoulder_Press',
    'lateral raise': 'Side_Lateral_Raise',
    'nang vai': 'Side_Lateral_Raise',
    'bicep curl': 'Dumbbell_Bicep_Curl',
    'cuon tay': 'Dumbbell_Bicep_Curl',
    'hammer curl': 'Hammer_Curls',
    'bent over row': 'Bent_Over_Barbell_Row',
    'dumbbell row': 'One-Arm_Dumbbell_Row',
    'calf raise': 'Standing_Calf_Raises',
    'nhon got': 'Standing_Calf_Raises',
    'child pose': 'Childs_Pose',
    'cobra': 'Stomach_Vacuum',
    'hamstring stretch': 'Standing_Hamstring_and_Calf_Stretch',
    'nhay day': 'Rope_Jumping',
    'jump rope': 'Rope_Jumping',
    'chay tai cho': 'Running_Treadmill',
    'wall sit': 'Wall_Sit',
    'step-up': 'Dumbbell_Step_Ups',
    'step up': 'Dumbbell_Step_Ups',
  };

  /// Enriches a list of exercises so every item gets 2-frame illustrations:
  /// - Preserves custom Notion Media / ImageUrl (and expands `free-exercise-db`
  ///   `0.jpg` URLs into `[0.jpg, 1.jpg]`).
  /// - Automatically fills missing illustrations using the shortcut map and
  ///   the cached 880+ exercise catalog.
  static Future<List<HealthExercise>> enrichExercises(
    List<HealthExercise> exercises, {
    bool fetchRemoteCatalog = true,
  }) async {
    final needsCatalog = exercises.any(
      (e) => e.effectiveImages.isEmpty && _matchShortcutId(e.name) == null,
    );

    List<_CatalogEntry> catalog = const [];
    if (needsCatalog && fetchRemoteCatalog) {
      catalog = await _loadCatalog();
    }

    return [
      for (final ex in exercises) _enrichSingle(ex, catalog),
    ];
  }

  /// Synchronous best-effort enrichment (uses existing URLs + built-in
  /// Vietnamese/English dictionary without making network calls).
  static HealthExercise enrichSync(HealthExercise ex) {
    return _enrichSingle(ex, _memoryCatalog ?? const []);
  }

  static HealthExercise _enrichSingle(
    HealthExercise ex,
    List<_CatalogEntry> catalog,
  ) {
    // 1. Respect explicit images from Notion (Media / ImageUrl / cover).
    if (ex.imageUrls.isNotEmpty) {
      final expanded = ex.imageUrls.length == 1
          ? expandUrlToFrames(ex.imageUrls.first)
          : ex.imageUrls;
      return ex.copyWith(
        imageUrl: expanded.first,
        imageUrls: expanded,
      );
    }
    if (ex.imageUrl != null && ex.imageUrl!.trim().isNotEmpty) {
      final expanded = expandUrlToFrames(ex.imageUrl!);
      return ex.copyWith(
        imageUrl: expanded.first,
        imageUrls: expanded,
      );
    }

    // 2. Fast built-in Vietnamese/English keyword match.
    final shortcutId = _matchShortcutId(ex.name);
    if (shortcutId != null) {
      final frames = framesForId(shortcutId);
      return ex.copyWith(
        imageUrl: frames.first,
        imageUrls: frames,
        isAutoIllustrated: true,
      );
    }

    // 3. Fuzzy match against the 880+ exercise catalog.
    final best = matchInCatalog(ex.name, ex.muscle, catalog);
    if (best != null) {
      return ex.copyWith(
        imageUrl: best.urls.first,
        imageUrls: best.urls,
        isAutoIllustrated: true,
      );
    }

    return ex;
  }

  @visibleForTesting
  static String? matchShortcutId(String exerciseName) =>
      _matchShortcutId(exerciseName);

  static String? _matchShortcutId(String exerciseName) {
    final normalized = normalizeVietnamese(exerciseName);
    if (normalized.isEmpty) return null;
    // Longer phrases checked first so "side plank" wins over "plank",
    // "walking lunge" wins over "lunge", etc.
    String? bestKey;
    String? bestId;
    for (final entry in _keywordToId.entries) {
      if (normalized.contains(entry.key)) {
        if (bestKey == null || entry.key.length > bestKey.length) {
          bestKey = entry.key;
          bestId = entry.value;
        }
      }
    }
    return bestId;
  }

  /// Fuzzy-matches an arbitrary exercise name + muscle group against a parsed
  /// `free-exercise-db` catalog.
  @visibleForTesting
  static ExerciseIllustration? matchInCatalog(
    String exerciseName,
    String muscle,
    List<_CatalogEntry> catalog,
  ) {
    if (catalog.isEmpty) return null;
    final normQuery = normalizeVietnamese(exerciseName);
    final queryTokens = _tokenize(normQuery);
    if (queryTokens.isEmpty) return null;

    final muscleTargets = _vietnameseMuscleTargets(muscle);

    _CatalogEntry? best;
    double bestScore = 0;

    for (final entry in catalog) {
      if (entry.images.isEmpty) continue;
      double score = 0;

      if (entry.normalizedName == normQuery) {
        score += 10;
      } else if (normQuery.contains(entry.normalizedName) ||
          entry.normalizedName.contains(normQuery)) {
        score += 4.5;
      }

      var matchedTokens = 0;
      for (final token in queryTokens) {
        if (entry.tokens.contains(token)) {
          matchedTokens++;
          score += 2.2;
        } else if (entry.tokens.any(
          (t) => t.startsWith(token) || token.startsWith(t),
        )) {
          matchedTokens++;
          score += 1.2;
        }
      }

      if (matchedTokens == 0 && score < 4) continue;

      if (muscleTargets.isNotEmpty &&
          entry.primaryMuscles.any(muscleTargets.contains)) {
        score += 1.0;
      }
      if (entry.isBodyweight) {
        score += 0.35;
      }

      if (score > bestScore) {
        bestScore = score;
        best = entry;
      }
    }

    if (best == null || bestScore < 2.2) return null;
    return ExerciseIllustration(
      urls: [for (final img in best.images) '$imageBase$img'],
      matchedName: best.name,
    );
  }

  static Future<List<_CatalogEntry>> _loadCatalog() {
    if (_memoryCatalog != null) return Future.value(_memoryCatalog!);
    return _inFlightLoad ??= _fetchOrLoadCachedCatalog().whenComplete(() {
      _inFlightLoad = null;
    });
  }

  static Future<List<_CatalogEntry>> _fetchOrLoadCachedCatalog() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cachedRaw = prefs.getString(_prefCatalogJson);
      final updatedMs = prefs.getInt(_prefCatalogUpdatedAt) ?? 0;
      final fresh =
          DateTime.now().millisecondsSinceEpoch - updatedMs <
          _cacheTtl.inMilliseconds;

      if (cachedRaw != null && cachedRaw.isNotEmpty && fresh) {
        final parsed = _parseCompactCatalog(cachedRaw);
        if (parsed.isNotEmpty) {
          _memoryCatalog = parsed;
          return parsed;
        }
      }

      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 15),
        ),
      );
      final response = await dio.get<dynamic>(catalogUrl);
      final rawList = response.data is String
          ? jsonDecode(response.data as String)
          : response.data;
      if (rawList is List) {
        final compact = <Map<String, dynamic>>[];
        final entries = <_CatalogEntry>[];
        for (final item in rawList) {
          if (item is! Map<String, dynamic>) continue;
          final images = [
            for (final img in (item['images'] as List? ?? const []))
              if (img is String && img.isNotEmpty) img,
          ];
          if (images.isEmpty) continue;
          final name = item['name']?.toString() ?? '';
          if (name.isEmpty) continue;
          final muscles = [
            for (final m in (item['primaryMuscles'] as List? ?? const []))
              m.toString().toLowerCase(),
          ];
          final equip = item['equipment']?.toString().toLowerCase() ?? '';
          final isBodyweight = equip == 'body only' || equip.isEmpty;

          compact.add({
            'n': name,
            'i': images,
            'm': muscles,
            'b': isBodyweight,
          });
          entries.add(_CatalogEntry.fromCompact(name, images, muscles, isBodyweight));
        }

        if (entries.isNotEmpty) {
          _memoryCatalog = entries;
          await prefs.setString(_prefCatalogJson, jsonEncode(compact));
          await prefs.setInt(
            _prefCatalogUpdatedAt,
            DateTime.now().millisecondsSinceEpoch,
          );
          return entries;
        }
      }

      // Fall back to stale cache if network returned unexpected format.
      if (cachedRaw != null && cachedRaw.isNotEmpty) {
        final parsed = _parseCompactCatalog(cachedRaw);
        _memoryCatalog = parsed;
        return parsed;
      }
    } catch (error) {
      debugPrint('ExerciseIllustrationService catalog load skipped: $error');
    }
    return const [];
  }

  static List<_CatalogEntry> _parseCompactCatalog(String raw) {
    try {
      final list = jsonDecode(raw) as List;
      return [
        for (final item in list)
          if (item is Map<String, dynamic>)
            _CatalogEntry.fromCompact(
              item['n']?.toString() ?? '',
              [for (final i in (item['i'] as List? ?? const [])) i.toString()],
              [for (final m in (item['m'] as List? ?? const [])) m.toString()],
              item['b'] == true,
            ),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// Strips Vietnamese diacritics and punctuation into clean lowercase ASCII.
  @visibleForTesting
  static String normalizeVietnamese(String input) {
    const replacements = {
      'à': 'a', 'á': 'a', 'ạ': 'a', 'ả': 'a', 'ã': 'a',
      'â': 'a', 'ầ': 'a', 'ấ': 'a', 'ậ': 'a', 'ẩ': 'a', 'ẫ': 'a',
      'ă': 'a', 'ằ': 'a', 'ắ': 'a', 'ặ': 'a', 'ẳ': 'a', 'ẵ': 'a',
      'è': 'e', 'é': 'e', 'ẹ': 'e', 'ẻ': 'e', 'ẽ': 'e',
      'ê': 'e', 'ề': 'e', 'ế': 'e', 'ệ': 'e', 'ể': 'e', 'ễ': 'e',
      'ì': 'i', 'í': 'i', 'ị': 'i', 'ỉ': 'i', 'ĩ': 'i',
      'ò': 'o', 'ó': 'o', 'ọ': 'o', 'ỏ': 'o', 'õ': 'o',
      'ô': 'o', 'ồ': 'o', 'ố': 'o', 'ộ': 'o', 'ổ': 'o', 'ỗ': 'o',
      'ơ': 'o', 'ờ': 'o', 'ớ': 'o', 'ợ': 'o', 'ở': 'o', 'ỡ': 'o',
      'ù': 'u', 'ú': 'u', 'ụ': 'u', 'ủ': 'u', 'ũ': 'u',
      'ư': 'u', 'ừ': 'u', 'ứ': 'u', 'ự': 'u', 'ử': 'u', 'ữ': 'u',
      'ỳ': 'y', 'ý': 'y', 'ỵ': 'y', 'ỷ': 'y', 'ỹ': 'y',
      'đ': 'd',
    };
    final buf = StringBuffer();
    for (final rune in input.toLowerCase().runes) {
      final ch = String.fromCharCode(rune);
      buf.write(replacements[ch] ?? ch);
    }
    return buf
        .toString()
        .replaceAll(RegExp(r'[^a-z0-9\-\s]+'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static Set<String> _tokenize(String normalized) {
    const stopWords = {'co', 'ban', 'giu', 'nang', 'than', 'thang', 'va', 'the', 'of', 'with', 'on'};
    return normalized
        .split(RegExp(r'[\s\-]+'))
        .where((w) => w.length >= 3 && !stopWords.contains(w))
        .toSet();
  }

  static Set<String> _vietnameseMuscleTargets(String muscle) {
    switch (normalizeVietnamese(muscle)) {
      case 'nguc':
        return {'chest', 'triceps', 'shoulders'};
      case 'lung':
        return {'lower back', 'middle back', 'lats', 'traps'};
      case 'chan':
        return {'quadriceps', 'hamstrings', 'glutes', 'calves'};
      case 'core':
        return {'abdominals', 'lower back'};
      case 'gian co':
        return {'lower back', 'hamstrings', 'shoulders', 'neck'};
      case 'cardio':
        return {'quadriceps', 'calves', 'abdominals'};
      default:
        return const {};
    }
  }
}

class _CatalogEntry {
  _CatalogEntry({
    required this.name,
    required this.normalizedName,
    required this.tokens,
    required this.images,
    required this.primaryMuscles,
    required this.isBodyweight,
  });

  factory _CatalogEntry.fromCompact(
    String name,
    List<String> images,
    List<String> primaryMuscles,
    bool isBodyweight,
  ) {
    final norm = ExerciseIllustrationService.normalizeVietnamese(name);
    return _CatalogEntry(
      name: name,
      normalizedName: norm,
      tokens: norm.split(RegExp(r'[\s\-]+')).where((w) => w.length >= 3).toSet(),
      images: images,
      primaryMuscles: primaryMuscles,
      isBodyweight: isBodyweight,
    );
  }

  final String name;
  final String normalizedName;
  final Set<String> tokens;
  final List<String> images;
  final List<String> primaryMuscles;
  final bool isBodyweight;
}
