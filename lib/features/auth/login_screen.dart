import 'package:flutter/material.dart';
import 'package:personal_finance/service/auth_service.dart';
import 'package:personal_finance/shared/ui/ui.dart';

/// Nordic Pine & Warm Candlelight welcome & Google sign-in screen.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _signingIn = false;

  Future<void> _signIn() async {
    setState(() => _signingIn = true);
    final success = await AppAuthService.signInWithGoogle();
    if (!mounted) return;
    setState(() => _signingIn = false);
    if (!success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Đăng nhập không thành công. Thử lại nhé.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: GentleSnowfallOverlay(
        height: 260,
        flakeCount: 16,
        child: SafeArea(
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Spacer(flex: 2),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              NordicPalette.pineMid,
                              NordicPalette.pineDeep,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: NordicPalette.champagneGold.withValues(
                              alpha: 0.45,
                            ),
                          ),
                        ),
                        child: const Icon(
                          Icons.savings_rounded,
                          size: 34,
                          color: NordicPalette.champagneLight,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'FinMan',
                      style: theme.textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1.0,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Quản lý tài chính cá nhân ấm áp, rõ ràng & duy trì chuỗi thói quen tích cực mỗi mùa lễ hội.',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 28),
                    AppCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          _FeatureLine(
                            icon: Icons.savings_outlined,
                            color: NordicPalette.pineDeep,
                            text: 'Theo dõi tiết kiệm & giá vàng 9999 trực tuyến',
                          ),
                          const SizedBox(height: 12),
                          _FeatureLine(
                            icon: Icons.insights_rounded,
                            color: NordicPalette.champagneDeep,
                            text: 'Phân tích dòng tiền thu – chi & xuất Excel',
                          ),
                          const SizedBox(height: 12),
                          _FeatureLine(
                            icon: Icons.local_fire_department_rounded,
                            color: NordicPalette.hollyBerry,
                            text: 'Tích chuỗi stack công việc lặp lại mỗi ngày',
                          ),
                        ],
                      ),
                    ),
                    const Spacer(flex: 3),
                    FilledButton.icon(
                      onPressed: _signingIn ? null : _signIn,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 54),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      icon: _signingIn
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFFFAF7F0),
                              ),
                            )
                          : const Icon(Icons.login_rounded),
                      label: Text(
                        _signingIn ? 'Đang đăng nhập…' : 'Tiếp tục với Google',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: NordicFairyLightsStrip(height: 36),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureLine extends StatelessWidget {
  const _FeatureLine({
    required this.icon,
    required this.color,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        IconBadge(
          icon: icon,
          tone: ModuleTone.fromColor(context, color),
          size: 36,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
