import 'package:flutter/material.dart';

import '../../../models/saving_plan.dart';
import '../../../models/task_item.dart';
import '../../../service/auth_service.dart';
import '../../../service/month_activity_service.dart';
import '../../../service/savings_repository.dart';
import '../../../service/task_service.dart';
import '../../../shared/helpers/number_helper.dart';
import '../../../shared/ui/ui.dart';
import '../../tasks/widgets/today_tasks_card.dart';
import '../widgets/activity_tile.dart';

/// Nordic Pine & Warm Candlelight Home Tab (Concept 1):
/// - Draped golden fairy lights & gentle drifting snow motes across the top
/// - Deep Scandinavian Pine Hero Wealth Card with pine-branch watermark &
///   Champagne Gold sparkline curve
/// - 4 warm-sand quick action squircles (with holly-red stack badge on Chuỗi)
/// - Snow-dusted "Việc hôm nay" card + warm ivory Cashflow & Recent Activity
class OverviewTab extends StatefulWidget {
  const OverviewTab({
    super.key,
    required this.refreshTick,
    required this.onOpenReport,
    required this.onOpenTransactions,
  });

  final int refreshTick;
  final VoidCallback onOpenReport;
  final VoidCallback onOpenTransactions;

  @override
  State<OverviewTab> createState() => _OverviewTabState();
}

class _OverviewTabState extends State<OverviewTab> {
  SavingsOverview? _savings;
  MonthActivity? _activity;
  bool _loading = true;
  bool _amountsVisible = false;
  late final Stream<List<TaskItem>> _tasks = TaskService.watch();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant OverviewTab oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshTick != widget.refreshTick) _load();
  }

  Future<T?> _safe<T>(Future<T> future) async {
    try {
      return await future;
    } catch (error) {
      debugPrint('Overview load failed: $error');
      return null;
    }
  }

  Future<void> _load() async {
    final now = DateTime.now();
    final results = await Future.wait([
      _safe(SavingsRepository.load(withGoldPrice: false)),
      _safe(MonthActivityService().load(now.month, now.year)),
    ]);
    if (!mounted) return;
    setState(() {
      _savings = results[0] as SavingsOverview? ?? _savings;
      _activity = results[1] as MonthActivity? ?? _activity;
      _loading = false;
    });
  }

  Future<void> _openModule(String route, {Object? arguments}) async {
    await Navigator.pushNamed(context, route, arguments: arguments);
    _load();
  }

  String _money(double value, {bool compact = false}) {
    if (!_amountsVisible) return hiddenAmount;
    return compact
        ? NumberHelper.formatCompact(value)
        : NumberHelper.formatCurrency(value);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final festive = isFestiveEnabled(context);

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: GentleSnowfallOverlay(
        height: 260,
        flakeCount: 18,
        child: SafeArea(
          bottom: false,
          child: Stack(
            children: [
              RefreshIndicator(
                color: scheme.primary,
                backgroundColor: scheme.surfaceContainerLow,
                onRefresh: _load,
                child: StreamBuilder<List<TaskItem>>(
                  stream: _tasks,
                  builder: (context, taskSnap) {
                    final now = DateTime.now();
                    final allTasks = taskSnap.data ?? const <TaskItem>[];
                    final totalStack = allTasks
                        .where((t) => t.isRecurring)
                        .fold<int>(0, (s, t) => s + t.streakInfo(now).current);

                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        16,
                        festive ? 30 : 12,
                        16,
                        120,
                      ),
                      children: [
                        _TopBar(
                          amountsVisible: _amountsVisible,
                          onToggleAmounts: () =>
                              setState(() => _amountsVisible = !_amountsVisible),
                        ),
                        const SizedBox(height: 16),
                        _buildNordicPineHeroCard(context, now),
                        const SizedBox(height: 16),
                        _buildWarmSandQuickActions(context, totalStack),
                        const TodayTasksCard(),
                        const SizedBox(height: 16),
                        _buildCashFlowCard(context, now),
                        const SizedBox(height: 18),
                        SectionHeader(
                          title: 'Giao dịch gần đây',
                          actionLabel: 'Xem tất cả',
                          onAction: widget.onOpenTransactions,
                        ),
                        const SizedBox(height: 8),
                        _buildRecent(context),
                      ],
                    );
                  },
                ),
              ),
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: NordicFairyLightsStrip(height: 34),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Deep Scandinavian Pine Green Hero Wealth Card with pine-branch watermark
  /// and Champagne Gold glowing curve (Concept 1 signature centerpiece).
  Widget _buildNordicPineHeroCard(BuildContext context, DateTime now) {
    final theme = Theme.of(context);
    final activity = _activity;
    final total = _savings?.currentTotal ?? 0;
    final planCount = _savings?.plans.length ?? 0;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [NordicPalette.pineMid, NordicPalette.pineDeep],
        ),
        border: Border.all(
          color: NordicPalette.champagneGold.withValues(alpha: 0.30),
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: NordicPalette.pineDeep.withValues(alpha: 0.22),
            blurRadius: 24,
            offset: const Offset(0, 12),
            spreadRadius: -6,
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _openModule('/save'),
            child: Stack(
              children: [
                // Warm candlelight ambient glow behind top-right
                Positioned(
                  top: -40,
                  right: -30,
                  child: IgnorePointer(
                    child: Container(
                      width: 160,
                      height: 160,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            NordicPalette.champagneGold.withValues(alpha: 0.18),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const Positioned(
                  top: 0,
                  right: 0,
                  child: PineBranchWatermark(size: 100),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Tổng tài sản tiết kiệm',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: const Color(0xFFFAF7F0).withValues(
                                alpha: 0.72,
                              ),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 3.5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.10),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: NordicPalette.champagneLight.withValues(
                                  alpha: 0.22,
                                ),
                                width: 0.7,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  planCount > 0
                                      ? '$planCount khoản'
                                      : 'T${now.month}/${now.year}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: NordicPalette.champagneLight,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 10.5,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                const Icon(
                                  Icons.chevron_right_rounded,
                                  size: 14,
                                  color: NordicPalette.champagneLight,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: () =>
                            setState(() => _amountsVisible = !_amountsVisible),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          layoutBuilder: (currentChild, previousChildren) =>
                              Stack(
                                alignment: Alignment.centerLeft,
                                children: [
                                  ...previousChildren,
                                  ?currentChild,
                                ],
                              ),
                          child: Text(
                            _loading && _savings == null
                                ? 'Đang tải…'
                                : _money(total, compact: false),
                            key: ValueKey('pine-wealth-$_amountsVisible-$total'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.displaySmall?.copyWith(
                              color: const Color(0xFFFFFDF9),
                              fontWeight: FontWeight.w700,
                              fontSize: _amountsVisible ? 31 : 33,
                              letterSpacing: _amountsVisible ? -1.0 : 3.2,
                              height: 1.15,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const GoldenWealthCurve(height: 46),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          _InlineFlowStat(
                            icon: Icons.north_east_rounded,
                            color: const Color(0xFF8BE0B2),
                            text: activity == null
                                ? '…'
                                : '+${_money(activity.totalIncome, compact: true)}',
                          ),
                          const SizedBox(width: 18),
                          _InlineFlowStat(
                            icon: Icons.south_east_rounded,
                            color: const Color(0xFFF39C94),
                            text: activity == null
                                ? '…'
                                : '−${_money(activity.totalExpense, compact: true)}',
                          ),
                          const Spacer(),
                          Text(
                            'Tháng ${now.month}/${now.year}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: const Color(0xFFFAF7F0).withValues(
                                alpha: 0.55,
                              ),
                              fontSize: 10.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// 5 warm-sand quick action squircles giving 1-tap access to Savings,
  /// Spending, Income, Health (Notion), and Habit Stacks.
  Widget _buildWarmSandQuickActions(BuildContext context, int totalStack) {
    return Row(
      children: [
        Expanded(
          child: _NordicQuickTile(
            icon: Icons.savings_outlined,
            label: 'Tiết kiệm',
            onTap: () => _openModule('/save'),
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: _NordicQuickTile(
            icon: Icons.receipt_long_outlined,
            label: 'Chi tiêu',
            onTap: () => _openModule('/spending'),
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: _NordicQuickTile(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Thu nhập',
            onTap: () => _openModule('/income'),
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: _NordicQuickTile(
            icon: Icons.fitness_center_rounded,
            iconColor: CosmicTokens.positive(context),
            label: 'Sức khỏe',
            onTap: () => _openModule('/health'),
          ),
        ),
        const SizedBox(width: 7),
        Expanded(
          child: _NordicQuickTile(
            icon: Icons.local_fire_department_rounded,
            iconColor: NordicPalette.champagneDeep,
            label: 'Chuỗi',
            badge: totalStack > 0 ? 'x$totalStack' : null,
            onTap: () => _openModule('/tasks', arguments: 'recurring'),
          ),
        ),
      ],
    );
  }

  /// Warm ivory monthly cashflow card with Champagne Gold / Pine progress bar.
  Widget _buildCashFlowCard(BuildContext context, DateTime now) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final activity = _activity;
    if (activity == null) return const SizedBox.shrink();

    final income = activity.totalIncome;
    final expense = activity.totalExpense;
    final ratio = income <= 0 ? 0.0 : (expense / income).clamp(0.0, 1.0);
    final overspent = income > 0 && expense > income;

    final Color barColor;
    if (overspent || ratio >= 0.90) {
      barColor = CosmicTokens.negative(context);
    } else if (ratio >= 0.70) {
      barColor = NordicPalette.champagneGold;
    } else {
      barColor = CosmicTokens.positive(context);
    }

    final String statusText;
    if (income <= 0 && expense <= 0) {
      statusText = 'Chưa phát sinh';
    } else if (overspent) {
      statusText = 'Vượt ${_money(expense - income, compact: true)}';
    } else if (income <= 0) {
      statusText = 'Chưa có thu nhập';
    } else {
      statusText = 'Dư ${_money(activity.net, compact: true)}';
    }

    final String caption;
    if (income <= 0 && expense <= 0) {
      caption = 'Ghi nhận khoản thu hoặc chi đầu tiên của tháng ${now.month}.';
    } else if (income <= 0) {
      caption = 'Đã chi ${_money(expense, compact: true)} · chưa ghi thu nhập.';
    } else {
      caption =
          'Đã sử dụng ${(ratio * 100).toStringAsFixed(0)}% tổng thu nhập tháng ${now.month}.';
    }

    return AppCard(
      onTap: widget.onOpenTransactions,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Dòng tiền tháng ${now.month}',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 3.5,
                ),
                decoration: BoxDecoration(
                  color: barColor.withValues(
                    alpha: CosmicTokens.isDark(context) ? 0.20 : 0.11,
                  ),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  statusText,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: barColor,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SpectrumBar(value: ratio, color: barColor, height: 7),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  caption,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: scheme.onSurfaceVariant,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRecent(BuildContext context) {
    final activity = _activity;
    if (activity == null) {
      return _loading
          ? const Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            )
          : const AppCard(
              child: EmptyState(
                icon: Icons.cloud_off_outlined,
                title: 'Không tải được giao dịch',
                message: 'Kéo xuống để thử lại.',
              ),
            );
    }

    final items = activity.items.take(5).toList();
    if (items.isEmpty) {
      return const AppCard(
        child: EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'Chưa có giao dịch tháng này',
          message: 'Bấm nút + vàng bên dưới để thêm khoản đầu tiên.',
        ),
      );
    }

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const Divider(indent: 56),
            ActivityTile(
              item: items[i],
              amountsVisible: _amountsVisible,
              onChanged: _load,
            ),
          ],
        ],
      ),
    );
  }
}

class _InlineFlowStat extends StatelessWidget {
  const _InlineFlowStat({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 4),
        Text(
          text,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _NordicQuickTile extends StatelessWidget {
  const _NordicQuickTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.iconColor,
    this.badge,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? iconColor;
  final String? badge;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = CosmicTokens.isDark(context);

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                width: double.infinity,
                height: 56,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF172B21)
                      : NordicPalette.warmSand,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: scheme.outlineVariant,
                    width: 1,
                  ),
                ),
                child: Center(
                  child: Icon(
                    icon,
                    size: 22,
                    color: iconColor ??
                        (isDark
                            ? NordicPalette.champagneLight
                            : NordicPalette.pineDeep),
                  ),
                ),
              ),
              if (badge != null)
                Positioned(
                  top: -6,
                  right: -4,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6.5,
                      vertical: 2.2,
                    ),
                    decoration: BoxDecoration(
                      color: NordicPalette.hollyBerry,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: theme.scaffoldBackgroundColor,
                        width: 1.6,
                      ),
                    ),
                    child: Text(
                      badge!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.labelSmall?.copyWith(
              color: scheme.onSurface,
              fontWeight: FontWeight.w600,
              fontSize: 11.2,
            ),
          ),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.amountsVisible,
    required this.onToggleAmounts,
  });

  final bool amountsVisible;
  final VoidCallback onToggleAmounts;

  String get _timeOfDay {
    final hour = DateTime.now().hour;
    if (hour < 11) return 'Chào buổi sáng';
    if (hour < 14) return 'Chào buổi trưa';
    if (hour < 18) return 'Chào buổi chiều';
    return 'Chào buổi tối';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final user = AppAuthService.supabaseSession?.user;
    final name =
        user?.userMetadata?['full_name']?.toString() ??
        user?.userMetadata?['name']?.toString() ??
        user?.email ??
        'FinMan';

    return Row(
      children: [
        const UserAvatar(radius: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _timeOfDay,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Material(
          color: scheme.surfaceContainerLow,
          shape: CircleBorder(
            side: BorderSide(color: scheme.outlineVariant, width: 1),
          ),
          child: InkWell(
            onTap: onToggleAmounts,
            customBorder: const CircleBorder(),
            child: Padding(
              padding: const EdgeInsets.all(9),
              child: Icon(
                amountsVisible
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 19,
                color: scheme.onSurface,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Clean circular user avatar framed with a warm Champagne Gold hairline ring.
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, this.radius = 20});

  final double radius;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final user = AppAuthService.supabaseSession?.user;
    final avatarUrl = user?.userMetadata?['avatar_url']?.toString();
    final name =
        user?.userMetadata?['full_name']?.toString() ??
        user?.userMetadata?['name']?.toString() ??
        user?.email ??
        '';
    final initials = name
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .map((part) => part[0])
        .take(2)
        .join()
        .toUpperCase();
    final hasPhoto = avatarUrl != null && avatarUrl.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(1.6),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: NordicPalette.champagneGold.withValues(alpha: 0.55),
          width: 1.3,
        ),
      ),
      child: CircleAvatar(
        radius: radius,
        backgroundColor: scheme.primaryContainer,
        foregroundColor: scheme.onPrimaryContainer,
        backgroundImage: hasPhoto ? NetworkImage(avatarUrl) : null,
        child: hasPhoto
            ? null
            : Text(
                initials.isEmpty ? '?' : initials,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: radius * 0.72,
                ),
              ),
      ),
    );
  }
}
