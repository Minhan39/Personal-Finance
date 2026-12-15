import 'package:flutter/material.dart';

import '../../../shared/ui/ui.dart';
import '../../income/widgets/add_income_sheet.dart';
import '../../spending/widgets/add_expense_sheet.dart';

/// Nordic Pine & Warm Candlelight Quick-Add Sheet modeled on Concept 1's right
/// phone: warm ivory surface, gold shimmer rim, festive holly mark, and 3
/// tactile option cards (Berry Red, Deep Pine, Champagne Gold).
class QuickAddSheet extends StatelessWidget {
  const QuickAddSheet({super.key});

  /// Resolves once the chosen form is closed.
  static Future<void> show(BuildContext context) async {
    final choice = await showCosmicBottomSheet<String>(
      context: context,
      builder: (_) => const QuickAddSheet(),
    );
    if (choice == null || !context.mounted) return;

    switch (choice) {
      case 'expense':
        await AddExpenseSheet.show(context);
      case 'health':
        await Navigator.pushNamed(context, '/health');
      case 'task':
        await Navigator.pushNamed(context, '/tasks/edit');
      default:
        await AddIncomeSheet.show(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return CosmicGlassSheet(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: NordicPalette.champagneGold.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Text(
                'Thêm mới',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontSize: 20,
                ),
              ),
              const Spacer(),
              const FestiveHollyMark(size: 30),
            ],
          ),
          const SizedBox(height: 16),
          _NordicSheetOption(
            icon: Icons.receipt_long_rounded,
            badgeBg: NordicPalette.hollyBerry,
            title: 'Chi tiêu',
            subtitle: 'Ghi nhận khoản chi mới',
            onTap: () => Navigator.pop(context, 'expense'),
          ),
          const SizedBox(height: 10),
          _NordicSheetOption(
            icon: Icons.account_balance_wallet_rounded,
            badgeBg: NordicPalette.pineDeep,
            title: 'Thu nhập',
            subtitle: 'Thêm khoản thu nhập vào ví',
            onTap: () => Navigator.pop(context, 'income'),
          ),
          const SizedBox(height: 10),
          _NordicSheetOption(
            icon: Icons.local_fire_department_rounded,
            badgeBg: NordicPalette.champagneGold,
            title: 'Chuỗi thói quen',
            subtitle: 'Việc cần làm hoặc tích chuỗi stack',
            onTap: () => Navigator.pop(context, 'task'),
          ),
          const SizedBox(height: 10),
          _NordicSheetOption(
            icon: Icons.fitness_center_rounded,
            badgeBg: const Color(0xFF286048),
            title: 'Tập luyện Sức khỏe (Notion)',
            subtitle: 'Mở bài tập hôm nay & ghi nhật ký 2 chiều',
            onTap: () => Navigator.pop(context, 'health'),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            style: FilledButton.styleFrom(
              backgroundColor: scheme.surfaceContainer,
              foregroundColor: scheme.onSurface,
            ),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }
}

class _NordicSheetOption extends StatelessWidget {
  const _NordicSheetOption({
    required this.icon,
    required this.badgeBg,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color badgeBg;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = CosmicTokens.isDark(context);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF192E24) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: scheme.outlineVariant, width: 1),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: NordicPalette.pineDeep.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, size: 22, color: const Color(0xFFFFFDF9)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: scheme.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
