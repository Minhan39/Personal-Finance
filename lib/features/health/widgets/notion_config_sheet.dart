import 'package:flutter/material.dart';

import '../../../models/health_exercise.dart';
import '../../../service/notion_health_service.dart';
import '../../../shared/ui/ui.dart';
import '../../spending/widgets/sheet_header.dart';

/// Bottom-sheet popup for configuring the Notion Integration Token and
/// verifying 2-way access to the Exercises & Workout Log databases.
class NotionConfigSheet extends StatefulWidget {
  const NotionConfigSheet({super.key});

  static Future<bool?> show(BuildContext context) {
    return showCosmicBottomSheet<bool>(
      context: context,
      builder: (_) => const NotionConfigSheet(),
    );
  }

  @override
  State<NotionConfigSheet> createState() => _NotionConfigSheetState();
}

class _NotionConfigSheetState extends State<NotionConfigSheet> {
  final _tokenController = TextEditingController();
  final _exerciseDbController = TextEditingController();
  final _logDbController = TextEditingController();

  bool _loading = true;
  bool _testing = false;
  bool _obscureToken = true;
  String? _statusMessage;
  bool _statusSuccess = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final config = await NotionHealthService.loadConfig();
    if (!mounted) return;
    _tokenController.text = config.token;
    _exerciseDbController.text = config.exerciseDatabaseId;
    _logDbController.text = config.logDatabaseId;
    setState(() => _loading = false);
  }

  @override
  void dispose() {
    _tokenController.dispose();
    _exerciseDbController.dispose();
    _logDbController.dispose();
    super.dispose();
  }

  NotionHealthConfig _draftConfig() => NotionHealthConfig(
    token: _tokenController.text.trim(),
    exerciseDatabaseId: _exerciseDbController.text.trim().isEmpty
        ? NotionHealthDefaults.exerciseDatabaseId
        : _exerciseDbController.text.trim(),
    logDatabaseId: _logDbController.text.trim().isEmpty
        ? NotionHealthDefaults.logDatabaseId
        : _logDbController.text.trim(),
  );

  Future<void> _testConnection() async {
    setState(() {
      _testing = true;
      _statusMessage = null;
    });
    try {
      final msg = await NotionHealthService.testConnection(_draftConfig());
      if (!mounted) return;
      setState(() {
        _statusSuccess = true;
        _statusMessage = msg;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _statusSuccess = false;
        _statusMessage = error.toString().replaceFirst('Bad state: ', '');
      });
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _save() async {
    await NotionHealthService.saveConfig(_draftConfig());
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: CosmicGlassSheet(
        padding: EdgeInsets.zero,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 14, 20, 14),
                child: SheetHeader(title: 'Kết nối Notion Sức khỏe'),
              ),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(28),
                  child: CircularProgressIndicator(),
                )
              else
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: scheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: scheme.outlineVariant),
                        ),
                        child: Text(
                          '1. Tạo Integration tại notion.so/my-integrations để lấy Secret Token (ntn_...).\n'
                          '2. Mở trang "FinMan — Sức khỏe & Luyện tập" trên Notion → ••• → Connect to → chọn Integration vừa tạo.\n'
                          '3. Dán Token bên dưới (ID 2 bảng đã được cài sẵn).',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            height: 1.45,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: _tokenController,
                        obscureText: _obscureToken,
                        decoration: InputDecoration(
                          labelText: 'Notion Integration Token',
                          hintText: 'ntn_... hoặc secret_...',
                          suffixIcon: IconButton(
                            onPressed: () =>
                                setState(() => _obscureToken = !_obscureToken),
                            icon: Icon(
                              _obscureToken
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _exerciseDbController,
                        decoration: const InputDecoration(
                          labelText: 'ID bảng Bài tập Sức khỏe',
                          hintText: NotionHealthDefaults.exerciseDatabaseId,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _logDbController,
                        decoration: const InputDecoration(
                          labelText: 'ID bảng Nhật ký tập luyện (2 chiều)',
                          hintText: NotionHealthDefaults.logDatabaseId,
                        ),
                      ),
                      if (_statusMessage != null) ...[
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color:
                                (_statusSuccess
                                        ? CosmicTokens.positive(context)
                                        : CosmicTokens.negative(context))
                                    .withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _statusSuccess
                                    ? Icons.check_circle_rounded
                                    : Icons.error_outline_rounded,
                                size: 18,
                                color: _statusSuccess
                                    ? CosmicTokens.positive(context)
                                    : CosmicTokens.negative(context),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _statusMessage!,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    color: _statusSuccess
                                        ? CosmicTokens.positive(context)
                                        : CosmicTokens.negative(context),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _testing ? null : _testConnection,
                              child: _testing
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Kiểm tra'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: _testing ? null : _save,
                              child: const Text('Lưu & Đồng bộ'),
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
    );
  }
}
