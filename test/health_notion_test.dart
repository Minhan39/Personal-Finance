import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance/blocs/theme/theme_bloc.dart';
import 'package:personal_finance/core/theme/app_theme.dart';
import 'package:personal_finance/features/health/widgets/notion_config_sheet.dart';
import 'package:personal_finance/features/health/widgets/workout_player_sheet.dart';
import 'package:personal_finance/models/health_exercise.dart';
import 'package:personal_finance/service/exercise_illustration_service.dart';
import 'package:personal_finance/service/notion_health_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('NotionHealthService.normalizeDatabaseId extracts UUID from URL', () {
    expect(
      NotionHealthService.normalizeDatabaseId(
        'https://www.notion.so/4377ca6a054a81b88be4f0ddbc948afd?v=123',
      ),
      '4377ca6a054a81b88be4f0ddbc948afd',
    );
    expect(
      NotionHealthService.normalizeDatabaseId(
        '4377ca6a-054a-81b8-8be4-f0ddbc948afd',
      ),
      '4377ca6a-054a-81b8-8be4-f0ddbc948afd',
    );
  });

  test('NotionHealthService.parseExercisePage parses Notion properties', () {
    final ex = NotionHealthService.parseExercisePage({
      'id': 'page-1',
      'icon': {'type': 'emoji', 'emoji': '🔥'},
      'properties': {
        'Name': {
          'type': 'title',
          'title': [
            {'plain_text': 'Plank giữ thân'},
          ],
        },
        'Days': {
          'type': 'multi_select',
          'multi_select': [
            {'name': 'Hằng ngày'},
          ],
        },
        'Muscle': {
          'type': 'select',
          'select': {'name': 'Core'},
        },
        'Sets': {'type': 'number', 'number': 3},
        'Reps': {
          'type': 'rich_text',
          'rich_text': [
            {'plain_text': '45 giây'},
          ],
        },
        'RestSec': {'type': 'number', 'number': 30},
        'Order': {'type': 'number', 'number': 1},
        'Media': {
          'type': 'files',
          'files': [
            {
              'type': 'file',
              'file': {'url': 'https://example.com/plank.gif'},
            },
          ],
        },
        'Notes': {
          'type': 'rich_text',
          'rich_text': [
            {'plain_text': 'Giữ lưng thẳng'},
          ],
        },
        'Active': {'type': 'checkbox', 'checkbox': true},
      },
    });

    expect(ex, isNotNull);
    expect(ex!.name, 'Plank giữ thân');
    expect(ex.muscle, 'Core');
    expect(ex.sets, 3);
    expect(ex.timedSeconds, 45);
    expect(ex.imageUrl, 'https://example.com/plank.gif');
    expect(ex.isScheduledFor(DateTime(2026, 12, 15)), isTrue);
  });

  test('HealthExercise.isScheduledFor matches weekdays correctly', () {
    final mondayEx = HealthExercise.starterExercises.first; // T2, T4, T6
    // 2026-12-14 is Monday (T2), 2026-12-15 is Tuesday (T3)
    expect(mondayEx.isScheduledFor(DateTime(2026, 12, 14)), isTrue);
    expect(mondayEx.isScheduledFor(DateTime(2026, 12, 15)), isFalse);
  });

  test('ExerciseIllustrationService expands 0.jpg to 2 frames and matches Vietnamese names', () async {
    final pair = ExerciseIllustrationService.expandUrlToFrames(
      'https://cdn.jsdelivr.net/gh/yuhonas/free-exercise-db@main/exercises/Pushups/0.jpg',
    );
    expect(pair.length, 2);
    expect(pair[1], endsWith('/Pushups/1.jpg'));

    expect(
      ExerciseIllustrationService.matchShortcutId('Gập bụng cơ bản'),
      'Crunches',
    );
    expect(
      ExerciseIllustrationService.matchShortcutId('Chống đẩy hít đất'),
      'Pushups',
    );
    expect(
      ExerciseIllustrationService.matchShortcutId('Side Plank nghiêng'),
      'Side_Bridge',
    );

    const noImage = HealthExercise(
      id: 'new-notion-row',
      name: 'Kéo xà đơn tại nhà',
      muscle: 'Lưng',
      days: ['T2'],
      sets: 3,
      reps: '8 lần',
      restSec: 60,
      order: 1,
    );
    final enriched = await ExerciseIllustrationService.enrichExercises(
      const [noImage],
      fetchRemoteCatalog: false,
    );
    expect(enriched.single.isAutoIllustrated, isTrue);
    expect(enriched.single.effectiveImages.length, 2);
    expect(enriched.single.effectiveImages.first, contains('Pullups/0.jpg'));
    expect(enriched.single.effectiveImages.last, contains('Pullups/1.jpg'));
  });

  testWidgets('WorkoutPlayerScreen & NotionConfigSheet render cleanly at 347dp', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(347, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      BlocProvider(
        create: (_) => ThemeBloc(),
        child: MaterialApp(
          theme: AppTheme.build(
            seed: const Color(0xFF143628),
            brightness: Brightness.light,
          ),
          home: WorkoutPlayerScreen(
            exercises: HealthExercise.starterExercises.take(2).toList(),
            sessionName: 'Buổi tập T3',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Động tác 1/2'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      BlocProvider(
        create: (_) => ThemeBloc(),
        child: MaterialApp(
          theme: AppTheme.build(
            seed: const Color(0xFF143628),
            brightness: Brightness.light,
          ),
          home: const Scaffold(body: NotionConfigSheet()),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Kết nối Notion Sức khỏe'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
