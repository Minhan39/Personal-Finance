import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../blocs/expense/expense_bloc.dart';
import '../../../blocs/expense/expense_event.dart';
import '../../../blocs/expense/expense_state.dart';
import '../../../models/expense.dart';
import '../../../shared/ui/ui.dart';
import 'sheet_header.dart';

/// Form for adding an expense in a frosted Cosmic Glass sheet.
class AddExpenseSheet extends StatefulWidget {
  const AddExpenseSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showCosmicBottomSheet<void>(
      context: context,
      builder: (_) => const AddExpenseSheet(),
    );
  }

  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  final _dateController = TextEditingController();

  String _selectedCategory = ExpenseCategory.allKeys.first;
  DateTime _selectedDate = DateTime.now();
  double _amount = 0;

  @override
  void initState() {
    super.initState();
    _syncDateText();
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  void _syncDateText() {
    _dateController.text =
        '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}';
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked == null || picked == _selectedDate) return;
    setState(() {
      _selectedDate = picked;
      _syncDateText();
    });
  }

  void _applySuggestion(String suggestion) {
    _descriptionController
      ..text = suggestion
      ..selection = TextSelection.collapsed(offset: suggestion.length);
  }

  void _submit() {
    final form = _formKey.currentState!;
    if (!form.validate()) return;
    form.save();
    context.read<ExpenseBloc>().add(
      AddExpenseEvent(
        category: _selectedCategory,
        amount: _amount,
        description: _descriptionController.text,
        date: _selectedDate,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final category = ExpenseCategory.fromKey(_selectedCategory);
    final suggestions = category.quickSuggestions;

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
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 14, 20, 16),
                  child: SheetHeader(title: 'Thêm chi tiêu mới'),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: _selectedCategory,
                          isExpanded: true,
                          decoration: InputDecoration(labelText: 'Danh mục'),
                          items: ExpenseCategory.values
                              .map(
                                (category) => DropdownMenuItem(
                                  value: category.key,
                                  child: Text(category.displayName),
                                ),
                              )
                              .toList(),
                          onChanged: (value) {
                            if (value == null) return;
                            setState(() => _selectedCategory = value);
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          decoration: InputDecoration(
                            labelText: 'Số tiền',
                            suffixText: 'VND',
                          ),
                          keyboardType: TextInputType.number,
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return 'Vui lòng nhập số tiền';
                            }
                            final parsed = double.tryParse(value);
                            if (parsed == null || parsed <= 0) {
                              return 'Vui lòng nhập số tiền hợp lệ';
                            }
                            return null;
                          },
                          onSaved: (value) =>
                              _amount = double.tryParse(value ?? '') ?? 0,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _descriptionController,
                          decoration: InputDecoration(
                            labelText: 'Mô tả',
                            hintText: 'Nhập chữ hoặc chọn gợi ý nhanh',
                          ),
                          maxLines: 3,
                        ),
                        if (suggestions.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(
                            'Gợi ý nhanh cho ${category.displayName}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: colorScheme.onSurface.withValues(
                                alpha: 0.75,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: suggestions
                                .map(
                                  (suggestion) => ActionChip(
                                    label: Text(suggestion),
                                    onPressed: () =>
                                        _applySuggestion(suggestion),
                                  ),
                                )
                                .toList(),
                          ),
                        ],
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _dateController,
                          readOnly: true,
                          decoration: InputDecoration(
                            labelText: 'Ngày',
                            suffixIcon: const Icon(Icons.calendar_today),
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
                              child: BlocConsumer<ExpenseBloc, ExpenseState>(
                                listener: (context, state) {
                                  if (state is ExpenseAddSuccess) {
                                    Navigator.pop(context);
                                  }
                                },
                                builder: (context, state) {
                                  final isLoading =
                                      state is ExpenseLoading ||
                                      state is ExpenseLoadingData;
                                  return FilledButton(
                                    onPressed: isLoading ? null : _submit,
                                    child: isLoading
                                        ? const SizedBox(
                                            height: 20,
                                            width: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Text('Lưu'),
                                  );
                                },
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
