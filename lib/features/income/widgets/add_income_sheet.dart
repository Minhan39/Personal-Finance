import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/income/income_bloc.dart';
import '../../../blocs/income/income_event.dart';
import '../../../models/income_model.dart';
import '../../../shared/helpers/income_formatter.dart';
import '../../../shared/ui/ui.dart';
import '../../spending/widgets/sheet_header.dart';

/// Bottom-sheet popup for adding or editing an income, styled identically to
/// [AddExpenseSheet] in the Nordic Pine & Warm Candlelight design system.
class AddIncomeSheet extends StatefulWidget {
  const AddIncomeSheet({super.key, this.income});

  final IncomeModel? income;

  static Future<bool?> show(BuildContext context, {IncomeModel? income}) {
    return showCosmicBottomSheet<bool>(
      context: context,
      builder: (_) => AddIncomeSheet(income: income),
    );
  }

  @override
  State<AddIncomeSheet> createState() => _AddIncomeSheetState();
}

class _AddIncomeSheetState extends State<AddIncomeSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;
  late final TextEditingController _dateController;
  late IncomeType _selectedType;
  late DateTime _selectedDate;

  bool get _isEditing => widget.income != null;

  @override
  void initState() {
    super.initState();
    _selectedType = widget.income?.type ?? IncomeType.salary;
    _selectedDate = widget.income?.date ?? DateTime.now();
    _amountController = TextEditingController(
      text: widget.income == null ? '' : _formatInput(widget.income!.amount),
    );
    _noteController = TextEditingController(text: widget.income?.note ?? '');
    _dateController = TextEditingController();
    _syncDateText();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  void _syncDateText() {
    _dateController.text =
        '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}';
  }

  Future<void> _pickDate() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (pickedDate == null || pickedDate == _selectedDate) return;
    setState(() {
      _selectedDate = pickedDate;
      _syncDateText();
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;

    final income = IncomeModel(
      id: widget.income?.id ?? '',
      type: _selectedType,
      amount: parseVnd(_amountController.text),
      note: _noteController.text.trim(),
      date: _selectedDate,
      month: _selectedDate.month,
      year: _selectedDate.year,
      createdAt: widget.income?.createdAt,
      updatedAt: DateTime.now(),
      userId: widget.income?.userId ?? '',
    );

    if (_isEditing) {
      context.read<IncomeBloc>().add(IncomeUpdated(income));
    } else {
      context.read<IncomeBloc>().add(IncomeAdded(income));
    }

    Navigator.pop(context, true);
  }

  String _formatInput(double amount) {
    return formatVnd(amount).replaceAll('₫', '').trim();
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
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
                  child: SheetHeader(
                    title: _isEditing
                        ? 'Chỉnh sửa thu nhập'
                        : 'Thêm thu nhập mới',
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Nguồn thu',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<IncomeType>(
                          style: const ButtonStyle(
                            padding: WidgetStatePropertyAll(
                              EdgeInsets.symmetric(horizontal: 6),
                            ),
                            visualDensity: VisualDensity.compact,
                          ),
                          selected: {_selectedType},
                          showSelectedIcon: false,
                          segments: IncomeType.values
                              .map(
                                (type) => ButtonSegment<IncomeType>(
                                  value: type,
                                  icon: Icon(type.icon, size: 16),
                                  label: Text(
                                    type.label,
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              )
                              .toList(),
                          onSelectionChanged: (selection) {
                            setState(() => _selectedType = selection.first);
                          },
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _amountController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          _ThousandsSeparatorFormatter(),
                        ],
                        decoration: const InputDecoration(
                          labelText: 'Số tiền',
                          suffixText: 'VND',
                        ),
                        validator: (value) {
                          if (parseVnd(value ?? '') <= 0) {
                            return 'Vui lòng nhập số tiền hợp lệ';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _noteController,
                        decoration: const InputDecoration(
                          labelText: 'Ghi chú',
                          hintText: 'Nhập mô tả khoản thu (tuỳ chọn)',
                        ),
                        maxLines: 3,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _dateController,
                        readOnly: true,
                        decoration: const InputDecoration(
                          labelText: 'Ngày ghi nhận',
                          suffixIcon: Icon(Icons.calendar_today),
                        ),
                        onTap: _pickDate,
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Hủy'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: FilledButton(
                              onPressed: _submit,
                              child: Text(_isEditing ? 'Cập nhật' : 'Lưu'),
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
}

class _ThousandsSeparatorFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digitsOnly.isEmpty) {
      return const TextEditingValue();
    }

    final formatted = digitsOnly.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}
