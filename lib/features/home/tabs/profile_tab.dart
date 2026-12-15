import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/theme/theme_bloc.dart';
import '../../../blocs/theme/theme_event.dart';
import '../../../blocs/theme/theme_state.dart';
import '../../../service/auth_service.dart';
import '../../../service/task_notification_service.dart';
import '../../../shared/ui/ui.dart';
import '../../health/widgets/notion_config_sheet.dart';
import 'overview_tab.dart';

/// Account info, Neo-Luxe appearance settings and sign-out.
class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  static const _colorNames = {
    AppThemeColor.green: 'Thông xanh',
    AppThemeColor.blue: 'Bắc Âu',
    AppThemeColor.purple: 'Đỏ tầm gửi',
  };

  Future<void> _signOut(BuildContext context) async {
    final scheme = Theme.of(context).colorScheme;
    final isDark = CosmicTokens.isDark(context);
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: isDark ? 0.65 : 0.42),
      builder: (dialogContext) => CosmicGlassDialog(
        icon: Icons.logout_rounded,
        iconColor: scheme.error,
        title: 'Đăng xuất',
        content: const Text('Bạn có muốn đăng xuất khỏi tài khoản này?'),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Huỷ'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Đăng xuất'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    // Reminders belong to this account; don't keep them after sign-out.
    await TaskNotificationService.cancelAll();
    await AppAuthService.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeState = context.watch<ThemeBloc>().state;
    final user = AppAuthService.supabaseSession?.user;
    final name =
        user?.userMetadata?['full_name']?.toString() ??
        user?.userMetadata?['name']?.toString() ??
        '';

    return ModuleScaffold(
      title: 'Tài khoản',
      showBack: false,
      children: [
        // Cosmic Glass profile hero card.
        AppCard(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              const UserAvatar(radius: 30),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (name.isNotEmpty)
                      Text(
                        name,
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    const SizedBox(height: 3),
                    Text(
                      user?.email ?? '',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(title: 'Chế độ hiển thị'),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<ThemeMode>(
                  style: const ButtonStyle(
                    padding: WidgetStatePropertyAll(
                      EdgeInsets.symmetric(horizontal: 6),
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
                  segments: const [
                    ButtonSegment(
                      value: ThemeMode.system,
                      label: Text(
                        'Hệ thống',
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12),
                      ),
                      icon: Icon(Icons.brightness_auto_outlined, size: 16),
                    ),
                    ButtonSegment(
                      value: ThemeMode.light,
                      label: Text(
                        'Sáng',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(fontSize: 12),
                      ),
                      icon: Icon(Icons.light_mode_outlined, size: 16),
                    ),
                    ButtonSegment(
                      value: ThemeMode.dark,
                      label: Text(
                        'Tối',
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(fontSize: 12),
                      ),
                      icon: Icon(Icons.dark_mode_outlined, size: 16),
                    ),
                  ],
                  selected: {themeState.mode},
                  showSelectedIcon: false,
                  onSelectionChanged: (selection) => context
                      .read<ThemeBloc>()
                      .add(ChangeThemeMode(selection.first)),
                ),
              ),
              const SizedBox(height: 22),
              const SectionHeader(title: 'Màu chủ đạo'),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (final color in AppThemeColor.values)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _ColorOption(
                          color: ThemeState(
                            mode: themeState.mode,
                            color: color,
                          ).getColorPrimary,
                          label: _colorNames[color]!,
                          selected: themeState.color == color,
                          onTap: () => context.read<ThemeBloc>().add(
                            ChangeThemeColor(color),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 18),
              const Divider(),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: IconBadge(
                  icon: Icons.ac_unit_rounded,
                  tone: ModuleTone.fromColor(
                    context,
                    NordicPalette.champagneGold,
                  ),
                  size: 38,
                ),
                title: Text(
                  'Hiệu ứng Giáng sinh',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  'Đèn dây vàng ấm, tuyết rơi nhẹ & viền tuyết',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                value: themeState.festiveEffects,
                onChanged: (enabled) => context.read<ThemeBloc>().add(
                  ToggleFestiveEffects(enabled),
                ),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                onTap: () => NotionConfigSheet.show(context),
                leading: IconBadge(
                  icon: Icons.fitness_center_rounded,
                  tone: ModuleTone.fromColor(
                    context,
                    CosmicTokens.positive(context),
                  ),
                  size: 38,
                ),
                title: Text(
                  'Kết nối Notion (Sức khỏe)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                subtitle: Text(
                  'Đồng bộ bài tập & nhật ký tập luyện 2 chiều',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        AppCard(
          padding: EdgeInsets.zero,
          onTap: () => _signOut(context),
          child: ListTile(
            leading: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: theme.colorScheme.error.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(
                Icons.logout_rounded,
                color: theme.colorScheme.error,
                size: 19,
              ),
            ),
            title: Text(
              'Đăng xuất',
              style: TextStyle(
                color: theme.colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
            trailing: Icon(
              Icons.chevron_right_rounded,
              color: theme.colorScheme.error.withValues(alpha: 0.6),
            ),
          ),
        ),
      ],
    );
  }
}

class _ColorOption extends StatelessWidget {
  const _ColorOption({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: selected
              ? color.withValues(alpha: 0.12)
              : scheme.surfaceContainerHighest.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? color : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [color, Color.lerp(color, Colors.white, 0.25)!],
                ),
                shape: BoxShape.circle,
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: color.withValues(alpha: 0.4),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: selected
                  ? const Icon(
                      Icons.check_rounded,
                      color: Colors.white,
                      size: 18,
                    )
                  : null,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
