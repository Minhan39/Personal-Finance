import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/task_item.dart';
import '../../navigator/navigator.dart';
import '../../service/fcm_service.dart';
import '../../service/task_notification_service.dart';
import '../../service/task_service.dart';
import '../../shared/ui/ui.dart';
import '../ai_report/financial_ai_report_screen.dart';
import 'tabs/overview_tab.dart';
import 'tabs/profile_tab.dart';
import 'tabs/transactions_tab.dart';
import 'widgets/quick_add_sheet.dart';

/// Signed-in shell featuring the floating Deep Scandinavian Pine navigation
/// pill dock and a warm Champagne Gold central "+" button.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _overview = 0;
  static const _transactions = 1;
  static const _add = 2;
  static const _report = 3;
  static const _profile = 4;

  int _index = _overview;

  final _refreshTicks = [0, 0];
  StreamSubscription<User?>? _authSubscription;
  StreamSubscription<List<TaskItem>>? _taskSubscription;
  StreamSubscription<String>? _reminderTapSubscription;

  @override
  void initState() {
    super.initState();
    _authSubscription = FirebaseAuth.instance.authStateChanges().listen((
      user,
    ) async {
      if (user == null) return;
      final token = await FcmService.getFcmToken();
      await FcmService.addLog(
        deviceType: 'android',
        fcmToken: token ?? '',
        userId: user.uid,
      );
    });

    _taskSubscription = TaskService.watch().listen(
      TaskNotificationService.sync,
      onError: (Object error) => debugPrint('Task sync stopped: $error'),
    );

    _reminderTapSubscription = TaskNotificationService.taps.listen(
      (_) => _openTasks(),
    );
    TaskNotificationService.launchPayload().then((payload) {
      if (payload != null) _openTasks();
    });
  }

  void _openTasks() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      appNavigatorKey.currentState?.pushNamed('/tasks');
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _taskSubscription?.cancel();
    _reminderTapSubscription?.cancel();
    super.dispose();
  }

  Future<void> _onDestinationSelected(int index) async {
    HapticFeedback.selectionClick();
    if (index == _add) {
      await QuickAddSheet.show(context);
      if (mounted) {
        setState(() {
          _refreshTicks[_overview]++;
          _refreshTicks[_transactions]++;
        });
      }
      return;
    }
    setState(() {
      _index = index;
      if (index < _refreshTicks.length) _refreshTicks[index]++;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: IndexedStack(
        index: _index > _add ? _index - 1 : _index,
        children: [
          OverviewTab(
            refreshTick: _refreshTicks[_overview],
            onOpenReport: () => _onDestinationSelected(_report),
            onOpenTransactions: () => _onDestinationSelected(_transactions),
          ),
          TransactionsTab(refreshTick: _refreshTicks[_transactions]),
          const FinancialAiReportScreen(embedded: true),
          const ProfileTab(),
        ],
      ),
      bottomNavigationBar: _NordicPineDock(
        selectedIndex: _index,
        onSelected: _onDestinationSelected,
        onAddTap: () => _onDestinationSelected(_add),
        items: const [
          (
            index: _overview,
            icon: Icons.home_outlined,
            activeIcon: Icons.home_rounded,
            label: 'Trang chủ',
          ),
          (
            index: _transactions,
            icon: Icons.receipt_long_outlined,
            activeIcon: Icons.receipt_long_rounded,
            label: 'Giao dịch',
          ),
          (
            index: _report,
            icon: Icons.insights_outlined,
            activeIcon: Icons.insights_rounded,
            label: 'Báo cáo',
          ),
          (
            index: _profile,
            icon: Icons.person_outline_rounded,
            activeIcon: Icons.person_rounded,
            label: 'Tài khoản',
          ),
        ],
      ),
    );
  }
}

typedef _NavItem = ({
  int index,
  IconData icon,
  IconData activeIcon,
  String label,
});

/// Floating Deep Scandinavian Pine pill dock modeled directly on Concept 1,
/// with a brushed Champagne Gold central "+" button.
class _NordicPineDock extends StatelessWidget {
  const _NordicPineDock({
    required this.selectedIndex,
    required this.onSelected,
    required this.items,
    required this.onAddTap,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<_NavItem> items;
  final VoidCallback onAddTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = CosmicTokens.isDark(context);

    Widget navButton(_NavItem item) {
      final selected = selectedIndex == item.index;
      final activeColor = const Color(0xFFFAF7F0);
      final inactiveColor = const Color(0xFFFAF7F0).withValues(alpha: 0.52);

      return Expanded(
        child: GestureDetector(
          onTap: () => onSelected(item.index),
          behavior: HitTestBehavior.opaque,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(vertical: 7),
            decoration: BoxDecoration(
              color: selected
                  ? Colors.white.withValues(alpha: 0.12)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  selected ? item.activeIcon : item.icon,
                  size: 21,
                  color: selected
                      ? NordicPalette.champagneLight
                      : inactiveColor,
                ),
                const SizedBox(height: 2),
                Text(
                  item.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontSize: 9.8,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? activeColor : inactiveColor,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: isDark
                  ? const [Color(0xFF1A3428), Color(0xFF11231B)]
                  : const [Color(0xFF1A4231), NordicPalette.pineDeep],
            ),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: NordicPalette.champagneGold.withValues(alpha: 0.28),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: NordicPalette.pineDeep.withValues(
                  alpha: isDark ? 0.55 : 0.28,
                ),
                blurRadius: 22,
                offset: const Offset(0, 10),
                spreadRadius: -4,
              ),
            ],
          ),
          child: Row(
            children: [
              navButton(items[0]),
              navButton(items[1]),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: onAddTap,
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      width: 46,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            NordicPalette.champagneLight,
                            NordicPalette.champagneGold,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: NordicPalette.champagneGold.withValues(
                              alpha: 0.38,
                            ),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.add_rounded,
                        color: NordicPalette.pineDeep,
                        size: 26,
                      ),
                    ),
                  ),
                ),
              ),
              navButton(items[2]),
              navButton(items[3]),
            ],
          ),
        ),
      ),
    );
  }
}
