import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../models/saving_plan.dart';
import '../../service/expense_service.dart';
import '../../service/savings_repository.dart';
import '../../shared/helpers/number_helper.dart';
import '../../shared/ui/ui.dart';
import '../home/widgets/activity_tile.dart';

enum _PlanFilter { all, banks, gold }

/// Nordic Pine & Warm Candlelight Savings Screen (Concept 1 center mockup):
/// - Draped golden fairy lights & gentle snowfall header
/// - Asymmetric 2-column Bento grid:
///   * Left tall Deep Pine card: Emergency Fund with Champagne Gold circular ring
///   * Right top Brushed Champagne Gold card: Vàng 9999 with sparkles
///   * Right bottom Warm Ivory card: Ngân hàng & Ví summary
/// - Compact total portfolio summary strip (Hiện có / Vốn / Lãi / Đáo hạn)
/// - Filter pills & structured warm-ivory savings plan cards
class SaveScreen extends StatefulWidget {
  const SaveScreen({super.key});

  @override
  State<SaveScreen> createState() => _SaveScreenState();
}

class _SaveScreenState extends State<SaveScreen> {
  static const _emergencyTargetMonths = 6;

  SavingsOverview? _overview;
  double? _averageMonthlyExpense;
  String? _error;
  bool _loading = true;
  bool _amountsVisible = false;
  _PlanFilter _filter = _PlanFilter.all;

  @override
  void initState() {
    super.initState();
    _load(fromInit: true);
  }

  Future<void> _load({bool fromInit = false}) async {
    if (!fromInit) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }

    _loadAverageExpense().then((avg) {
      if (mounted && avg != null) {
        setState(() => _averageMonthlyExpense = avg);
      }
    });

    try {
      final baseOverview = await SavingsRepository.load(
        withGoldPrice: false,
        interactive: true,
      ).timeout(const Duration(seconds: 20));
      if (!mounted) return;
      setState(() {
        _overview = baseOverview;
        _loading = false;
      });

      final enriched = await SavingsRepository.enrichWithGoldPrice(
        baseOverview,
      );
      if (!mounted) return;
      setState(() => _overview = enriched);
    } catch (error) {
      debugPrint('Savings load failed: $error');
      if (!mounted) return;
      setState(() {
        _error = 'Không tải được dữ liệu tiết kiệm.';
        _loading = false;
      });
    }
  }

  Future<double?> _loadAverageExpense() async {
    try {
      final now = DateTime.now();
      final expenses = await ExpenseService.getExpensesByRange(
        startMonth: DateTime(now.year, now.month - 6),
        endMonth: DateTime(now.year, now.month - 1),
      ).timeout(const Duration(seconds: 15));
      final total = expenses.fold<double>(0, (acc, e) => acc + e.amount);
      return total <= 0 ? null : total / 6;
    } catch (error) {
      debugPrint('Average expense unavailable: $error');
      return null;
    }
  }

  String _money(double value, {bool compact = false}) {
    if (!_amountsVisible) return hiddenAmount;
    return compact
        ? NumberHelper.formatCompact(value)
        : NumberHelper.formatCurrency(value);
  }

  @override
  Widget build(BuildContext context) {
    final overview = _overview;
    final subtitle = overview == null
        ? 'Mùa lễ hội · Quỹ tích lũy cá nhân'
        : '${_money(overview.currentTotal, compact: true)} · ${overview.plans.length} khoản';

    return ModuleScaffold(
      title: 'Tiết kiệm',
      subtitle: subtitle,
      showFestiveLights: true,
      onRefresh: _load,
      actions: [
        IconButton(
          onPressed: () => setState(() => _amountsVisible = !_amountsVisible),
          tooltip: _amountsVisible ? 'Ẩn số tiền' : 'Hiện số tiền',
          icon: Icon(
            _amountsVisible
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
        ),
      ],
      children: [
        if (overview == null && _loading)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (overview == null)
          AppCard(
            child: Column(
              children: [
                EmptyState(
                  icon: Icons.cloud_off_outlined,
                  title: _error ?? 'Không có dữ liệu',
                  message:
                      'Cần cấp quyền xem Google Sheets cho tài khoản Google của bạn.',
                ),
                FilledButton.icon(
                  onPressed: _load,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('Cấp quyền & thử lại'),
                ),
              ],
            ),
          )
        else ...[
          _buildAsymmetricNordicBento(context, overview),
          _buildPortfolioSummaryStrip(context, overview),
          PillRow(
            children: [
              PillChip(
                label: 'Tất cả (${overview.plans.length})',
                selected: _filter == _PlanFilter.all,
                onTap: () => setState(() => _filter = _PlanFilter.all),
              ),
              PillChip(
                label: 'Ngân hàng & ví',
                selected: _filter == _PlanFilter.banks,
                onTap: () => setState(() => _filter = _PlanFilter.banks),
              ),
              PillChip(
                label: 'Vàng 9999',
                selected: _filter == _PlanFilter.gold,
                onTap: () => setState(() => _filter = _PlanFilter.gold),
              ),
            ],
          ),
          ..._buildPlans(context, overview.plans),
        ],
      ],
    );
  }

  /// Asymmetric 2-column Nordic Bento modeled directly on Concept 1's center
  /// phone: Tall Deep Pine Emergency Ring card on left; Brushed Champagne Gold
  /// "Vàng 9999" card + Warm Ivory "Ngân hàng & Ví" card stacked on right.
  Widget _buildAsymmetricNordicBento(
    BuildContext context,
    SavingsOverview overview,
  ) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    final bankPlans = overview.plans
        .where((p) => p.kind != SavingProviderKind.gold)
        .toList();
    final goldPlans = overview.plans
        .where((p) => p.kind == SavingProviderKind.gold)
        .toList();

    final bankTotal = bankPlans.fold<double>(
      0,
      (s, p) => s + p.capital + p.profit,
    );
    final goldCapital = goldPlans.fold<double>(0, (s, p) => s + p.capital);
    final goldProfit = goldPlans.fold<double>(0, (s, p) => s + p.profit);
    final goldTotal = goldCapital + goldProfit;
    final goldPct = goldCapital > 0 ? (goldProfit / goldCapital * 100) : 0.0;

    final avg = _averageMonthlyExpense;
    final months = avg != null && avg > 0 ? overview.currentTotal / avg : null;
    final ratio = months != null
        ? (months / _emergencyTargetMonths).clamp(0.0, 1.0)
        : 1.0;
    final reached = months != null && months >= _emergencyTargetMonths;
    final missing = months != null && !reached
        ? (_emergencyTargetMonths - months) * avg!
        : 0.0;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // LEFT: Tall Deep Scandinavian Pine Emergency Fund card
          Expanded(
            flex: 10,
            child: GestureDetector(
              onTap: () => setState(() => _amountsVisible = !_amountsVisible),
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 16, 14, 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [NordicPalette.pineMid, NordicPalette.pineDeep],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: NordicPalette.champagneGold.withValues(alpha: 0.30),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: NordicPalette.pineDeep.withValues(alpha: 0.20),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                      spreadRadius: -4,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Quỹ dự phòng',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: const Color(0xFFFAF7F0).withValues(alpha: 0.85),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _NordicGoldRing(
                      progress: ratio,
                      headline: months != null
                          ? '${months.toStringAsFixed(1).replaceAll('.', ',')}/$_emergencyTargetMonths'
                          : '${overview.plans.length}',
                      sublabel: months != null ? 'tháng' : 'khoản',
                    ),
                    const SizedBox(height: 14),
                    Text(
                      months == null
                          ? 'Đang tính chi tiêu TB'
                          : reached
                          ? '100% hoàn thành'
                          : 'Thiếu ${_money(missing, compact: true)}',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: NordicPalette.champagneLight,
                        fontWeight: FontWeight.w600,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          // RIGHT: Stacked Champagne Gold (Vàng 9999) + Warm Ivory (Ngân hàng & Ví)
          Expanded(
            flex: 11,
            child: Column(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _filter = _PlanFilter.gold),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFFF5E3AC),
                            Color(0xFFE0BF69),
                            Color(0xFFCBA03E),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.55),
                          width: 1,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: NordicPalette.champagneGold.withValues(
                              alpha: 0.24,
                            ),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                            spreadRadius: -4,
                          ),
                        ],
                      ),
                      child: Stack(
                        children: [
                          Positioned(
                            top: 0,
                            right: 0,
                            child: Icon(
                              Icons.auto_awesome_rounded,
                              size: 20,
                              color: Colors.white.withValues(alpha: 0.72),
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Vàng 9999',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: NordicPalette.pineDeep,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    goldPlans.isEmpty
                                        ? 'Chưa có'
                                        : _money(goldTotal, compact: true),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleMedium
                                        ?.copyWith(
                                          color: NordicPalette.pineDeep,
                                          fontWeight: FontWeight.w800,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                  ),
                                  if (goldPlans.isNotEmpty)
                                    Text(
                                      '${goldPct >= 0 ? '+' : ''}${goldPct.toStringAsFixed(1)}% · ${goldPlans.length} khoản',
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(
                                            color: NordicPalette.pineDeep
                                                .withValues(alpha: 0.78),
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: AppCard(
                    onTap: () => setState(() => _filter = _PlanFilter.banks),
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                'Ngân hàng & Ví',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.account_balance_outlined,
                              size: 16,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _money(bankTotal, compact: true),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            Text(
                              '${bankPlans.length} khoản đang gửi',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Compact 3-column summary card preserving Vốn gốc, Lãi tích lũy, Đáo hạn.
  Widget _buildPortfolioSummaryStrip(
    BuildContext context,
    SavingsOverview overview,
  ) {
    final profitColor = overview.totalProfit < 0
        ? CosmicTokens.negative(context)
        : CosmicTokens.positive(context);

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      child: Row(
        children: [
          Expanded(
            child: StatColumn(
              label: 'Vốn gốc',
              value: _money(overview.totalCapital, compact: true),
            ),
          ),
          Expanded(
            child: StatColumn(
              label: 'Lãi tích lũy',
              value: _amountsVisible
                  ? '${overview.totalProfit >= 0 ? '+' : ''}${NumberHelper.formatCompact(overview.totalProfit)}'
                  : hiddenAmount,
              valueColor: profitColor,
            ),
          ),
          Expanded(
            child: StatColumn(
              label: 'Đáo hạn',
              value: _money(overview.futureTotal, compact: true),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildPlans(BuildContext context, List<SavingPlan> all) {
    final plans = all.where((plan) {
      return switch (_filter) {
        _PlanFilter.all => true,
        _PlanFilter.gold => plan.kind == SavingProviderKind.gold,
        _PlanFilter.banks => plan.kind != SavingProviderKind.gold,
      };
    }).toList();

    if (plans.isEmpty) {
      return const [
        AppCard(
          child: EmptyState(
            icon: Icons.savings_outlined,
            title: 'Không có khoản tiết kiệm nào',
          ),
        ),
      ];
    }

    return [for (final plan in plans) _PlanCard(plan: plan, money: _money)];
  }
}

/// Circular Champagne Gold progress ring inside the tall Deep Pine Bento tile.
class _NordicGoldRing extends StatelessWidget {
  const _NordicGoldRing({
    required this.progress,
    required this.headline,
    required this.sublabel,
  });

  final double progress;
  final String headline;
  final String sublabel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      width: 96,
      height: 96,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: progress),
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) {
          return CustomPaint(
            painter: _GoldRingPainter(progress: value),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    headline,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: const Color(0xFFFFFDF9),
                      fontWeight: FontWeight.w700,
                      fontSize: 18,
                      height: 1.0,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    sublabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: const Color(0xFFFAF7F0).withValues(alpha: 0.72),
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _GoldRingPainter extends CustomPainter {
  const _GoldRingPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const strokeWidth = 7.5;
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.14)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth,
    );

    if (progress <= 0) return;

    final sweep = 2 * math.pi * progress.clamp(0.0, 1.0);
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawArc(
      rect,
      -math.pi / 2,
      sweep,
      false,
      Paint()
        ..shader = const SweepGradient(
          transform: GradientRotation(-math.pi / 2),
          colors: [
            NordicPalette.champagneGold,
            NordicPalette.champagneLight,
            NordicPalette.champagneGold,
          ],
        ).createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _GoldRingPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.plan, required this.money});

  final SavingPlan plan;
  final String Function(double value, {bool compact}) money;

  String? _remainingLabel() {
    final end = plan.endDate;
    if (end == null) return null;
    final now = DateTime.now();
    if (!end.isAfter(now)) return 'Đã đáo hạn';
    final months = (end.year - now.year) * 12 + end.month - now.month;
    if (months <= 0) return 'Còn ${end.difference(now).inDays} ngày';
    return 'Còn $months tháng';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isGold = plan.kind == SavingProviderKind.gold;
    final accent = isGold
        ? NordicPalette.champagneGold
        : (CosmicTokens.isDark(context)
              ? const Color(0xFF52B788)
              : NordicPalette.pineDeep);
    final tone = ModuleTone.fromColor(context, accent);
    final hasTerm =
        !isGold && plan.endLabel.isNotEmpty && plan.endLabel != plan.startLabel;
    final progress = hasTerm ? plan.termProgress : null;
    final profitColor = plan.profit < 0
        ? CosmicTokens.negative(context)
        : CosmicTokens.positive(context);

    final String footer;
    if (hasTerm) {
      final dates = [
        plan.startLabel,
        plan.endLabel,
      ].where((label) => label.isNotEmpty).join(' → ');
      footer = [if (dates.isNotEmpty) dates, ?_remainingLabel()].join(' · ');
    } else {
      footer = plan.startLabel.isEmpty
          ? ''
          : '${isGold ? 'Mua ngày' : 'Từ'} ${plan.startLabel}';
    }

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconBadge(icon: plan.icon, tone: tone, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      plan.providerName,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (plan.percentLabel.isNotEmpty)
                      Text(
                        isGold
                            ? 'Giá vàng BTMC · ${plan.percentLabel}'
                            : 'Lãi suất ${plan.percentLabel}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (plan.status.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(
                      alpha: CosmicTokens.isDark(context) ? 0.20 : 0.11,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    plan.status,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: accent,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.surfaceContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: StatColumn(
                    label: 'Vốn gốc',
                    value: money(plan.capital),
                  ),
                ),
                StatColumn(
                  label: 'Lãi tạm tính',
                  value: money(plan.profit),
                  valueColor: profitColor,
                ),
              ],
            ),
          ),
          if (progress != null) ...[
            const SizedBox(height: 12),
            SpectrumBar(value: progress, color: accent, height: 5.5),
          ],
          if (footer.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              footer,
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
