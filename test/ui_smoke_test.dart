import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:personal_finance/blocs/expense/expense_bloc.dart';
import 'package:personal_finance/blocs/theme/theme_bloc.dart';
import 'package:personal_finance/blocs/theme/theme_event.dart';
import 'package:personal_finance/core/theme/app_theme.dart';
import 'package:personal_finance/features/auth/login_screen.dart';
import 'package:personal_finance/features/home/widgets/quick_add_sheet.dart';
import 'package:personal_finance/features/income/income_form_screen.dart';
import 'package:personal_finance/features/income/widgets/add_income_sheet.dart';
import 'package:personal_finance/features/spending/widgets/add_expense_sheet.dart';
import 'package:personal_finance/features/spending/widgets/expense_export_sheet.dart';
import 'package:personal_finance/features/tasks/widgets/habit_stack_deck.dart';
import 'package:personal_finance/features/tasks/widgets/streak_hero_banner.dart';
import 'package:personal_finance/models/task_item.dart';
import 'package:personal_finance/shared/ui/ui.dart';

Widget _harness(Widget child, {Brightness brightness = Brightness.light}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => ThemeBloc()),
      BlocProvider(create: (_) => ExpenseBloc()),
    ],
    child: MaterialApp(
      theme: AppTheme.build(
        seed: const Color(0xFF143628),
        brightness: brightness,
      ),
      home: child,
    ),
  );
}

void main() {
  testWidgets('QuickAddSheet renders without border/layout exceptions at 347dp', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(347, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _harness(
        Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showCosmicBottomSheet<void>(
                context: context,
                builder: (_) => const QuickAddSheet(),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();

    expect(find.text('Thêm mới'), findsOneWidget);
    expect(find.text('Chi tiêu'), findsOneWidget);
    expect(find.text('Thu nhập'), findsOneWidget);
    expect(find.text('Chuỗi thói quen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AddExpenseSheet and ExpenseExportSheet render cleanly at 347dp', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(347, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _harness(const Scaffold(body: AddExpenseSheet())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Thêm chi tiêu mới'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _harness(const Scaffold(body: AddIncomeSheet())),
    );
    await tester.pumpAndSettle();
    expect(find.text('Thêm thu nhập mới'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _harness(
        const Scaffold(
          body: ExpenseExportSheet(initialMonth: 12, initialYear: 2026),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Xuất dữ liệu chi tiêu'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Nordic UI screens and Habit Stack render cleanly at 347dp', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(347, 720);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final now = DateTime(2026, 12, 15, 9, 0);
    final task = TaskItem(
      id: 't1',
      title: 'Học tiếng Anh 30 phút',
      note: '',
      startAt: now,
      repeat: TaskRepeat.daily,
      doneDays: const {'2026-12-14', '2026-12-13'},
      bestStreak: 5,
    );
    final item = (task: task, streak: task.streakInfo(now), next: now);

    await tester.pumpWidget(
      _harness(
        ModuleScaffold(
          title: 'Kiểm thử',
          showFestiveLights: true,
          children: [
            const StreakHeroBanner(
              totalActiveStack: 8,
              activeChainCount: 2,
              bestOverall: 12,
              totalDoneAll: 25,
              doneToday: 1,
              dueToday: 2,
              atRisk: 1,
            ),
            HabitStackDeck(
              items: [item],
              onComplete: (_) {},
              onEdit: (_) {},
            ),
            SizedBox(
              height: 170,
              child: HabitBentoTile(item: item, onToggle: () {}, onTap: () {}),
            ),
          ],
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(_harness(const IncomeFormScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Thêm thu nhập'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(
      _harness(const LoginScreen(), brightness: Brightness.dark),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('FinMan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Toggling festiveEffects off preserves child state with 0 errors', (
    tester,
  ) async {
    final themeBloc = ThemeBloc();
    addTearDown(themeBloc.close);

    var mountCount = 0;

    await tester.pumpWidget(
      BlocProvider.value(
        value: themeBloc,
        child: MaterialApp(
          theme: AppTheme.build(
            seed: const Color(0xFF143628),
            brightness: Brightness.light,
          ),
          home: Scaffold(
            body: GentleSnowfallOverlay(
              child: Stack(
                children: [
                  _MountCounter(onMount: () => mountCount++),
                  const Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    child: NordicFairyLightsStrip(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(mountCount, 1);

    themeBloc.add(ToggleFestiveEffects(false));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(mountCount, 1);
    expect(tester.takeException(), isNull);

    themeBloc.add(ToggleFestiveEffects(true));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(mountCount, 1);
    expect(tester.takeException(), isNull);
  });
}

class _MountCounter extends StatefulWidget {
  const _MountCounter({required this.onMount});
  final VoidCallback onMount;

  @override
  State<_MountCounter> createState() => _MountCounterState();
}

class _MountCounterState extends State<_MountCounter> {
  @override
  void initState() {
    super.initState();
    widget.onMount();
  }

  @override
  Widget build(BuildContext context) => const Text('Alive');
}
