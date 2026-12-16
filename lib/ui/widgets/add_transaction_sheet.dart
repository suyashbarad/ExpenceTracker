import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/date_utils_ext.dart';
import '../../data/models/category_model.dart';
import '../../data/models/transaction_model.dart';
import '../../providers/app_state_provider.dart';
import 'category_icon_badge.dart';

Future<void> showAddTransactionSheet(
  BuildContext context, {
  TransactionModel? existing,
  String? initialType,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Theme.of(context).scaffoldBackgroundColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) => AddTransactionSheet(
      existing: existing,
      initialType: initialType,
    ),
  );
}

class AddTransactionSheet extends StatefulWidget {
  final TransactionModel? existing;
  final String? initialType;

  const AddTransactionSheet({
    super.key,
    this.existing,
    this.initialType,
  });

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _notesController;

  late String _type;
  late DateTime _selectedDate;
  late String _paymentMethod;
  int? _selectedCategoryId;
  bool _isSaving = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _type = existing?.type ?? widget.initialType ?? 'expense';
    _amountController = TextEditingController(
      text: existing != null ? _formatEditableAmount(existing.amount) : '',
    );
    _descriptionController = TextEditingController(
      text: existing?.description ?? '',
    );
    _notesController = TextEditingController(
      text: existing?.notes ?? '',
    );
    _selectedDate = existing?.dateTime ?? DateTime.now();
    _paymentMethod = existing?.paymentMethod ?? AppConstants.paymentMethods.first;
    _selectedCategoryId = existing?.categoryId;
  }

  String _formatEditableAmount(double amount) {
    if (amount == amount.truncateToDouble()) {
      return amount.toStringAsFixed(0);
    }
    return amount.toStringAsFixed(2);
  }

  @override
  void dispose() {
    _amountController.dispose();
    _descriptionController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  List<CategoryModel> _categoriesForType(AppStateProvider state) {
    if (_type == 'income') return state.incomeCategories;
    return state.expenseCategories;
  }

  CategoryModel? _resolveSelectedCategory(AppStateProvider state) {
    final cats = _categoriesForType(state);
    if (cats.isEmpty) return null;
    if (_selectedCategoryId != null) {
      for (final cat in cats) {
        if (cat.id == _selectedCategoryId) return cat;
      }
    }
    return cats.first;
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;

    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || !amount.isFinite || amount <= 0) {
      return;
    }

    final state = context.read<AppStateProvider>();
    final nowIso = DateTime.now().toIso8601String();
    final dateStr = DateUtilsExt.toIsoDate(_selectedDate);
    final dateMillis = DateTime(
      _selectedDate.year,
      _selectedDate.month,
      _selectedDate.day,
    ).millisecondsSinceEpoch;

    int categoryId = 0;
    String categoryName = 'Account Transfer';
    if (_type != 'transfer') {
      final selectedCat = _resolveSelectedCategory(state);
      if (selectedCat == null || selectedCat.id == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select a category.')),
        );
        return;
      }
      categoryId = selectedCat.id!;
      categoryName = selectedCat.name;
    }

    setState(() => _isSaving = true);
    try {
      final notesText = _notesController.text.trim();
      final tx = TransactionModel(
        id: widget.existing?.id,
        type: _type,
        amount: amount,
        categoryId: categoryId,
        categoryName: categoryName,
        date: dateStr,
        dateMillis: dateMillis,
        paymentMethod: _paymentMethod,
        description: _descriptionController.text.trim(),
        notes: notesText.isEmpty ? null : notesText,
        createdAt: widget.existing?.createdAt ?? nowIso,
        updatedAt: nowIso,
      );

      List<BudgetStatus> warnings;
      if (_isEditing) {
        warnings = await state.updateTransaction(
          tx,
          previousYearMonth: widget.existing!.yearMonth,
        );
      } else {
        warnings = await state.addTransaction(tx);
      }

      if (!mounted) return;
      Navigator.of(context).pop();

      if (_type == 'expense' && warnings.isNotEmpty) {
        final topWarning = warnings.first;
        final isExceeded = topWarning.level == BudgetAlertLevel.exceeded100;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: isExceeded ? AppColors.expense : AppColors.warning,
            content: Text(
              isExceeded
                  ? '${topWarning.label} reached ${topWarning.percentage.toStringAsFixed(0)}% (limit exceeded)'
                  : '${topWarning.label} reached ${topWarning.percentage.toStringAsFixed(0)}% of budget',
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not save transaction: $e')),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteExisting() async {
    final existing = widget.existing;
    if (existing == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Transaction'),
        content: const Text(
          'Are you sure you want to permanently remove this transaction?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.expense),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    await context.read<AppStateProvider>().deleteTransaction(existing);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<AppStateProvider>();
    final categories = _categoriesForType(state);
    final resolvedCat = _resolveSelectedCategory(state);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 12, 20, bottomInset + 20),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isEditing ? 'Edit Transaction' : 'New Transaction',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (_isEditing)
                    IconButton(
                      onPressed: _deleteExisting,
                      tooltip: 'Delete',
                      icon: const Icon(
                        Icons.delete_outline_rounded,
                        color: AppColors.expense,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'expense',
                    label: Text('Expense'),
                    icon: Icon(Icons.arrow_upward_rounded, size: 16),
                  ),
                  ButtonSegment(
                    value: 'income',
                    label: Text('Income'),
                    icon: Icon(Icons.arrow_downward_rounded, size: 16),
                  ),
                  ButtonSegment(
                    value: 'transfer',
                    label: Text('Transfer'),
                    icon: Icon(Icons.swap_horiz_rounded, size: 16),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (selection) {
                  setState(() {
                    _type = selection.first;
                    _selectedCategoryId = null;
                  });
                },
              ),
              if (_type == 'transfer') ...[
                const SizedBox(height: 8),
                Text(
                  'Account transfers are recorded in history but excluded from income, expenses, and savings.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: AppColors.transfer,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              TextFormField(
                controller: _amountController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
                decoration: InputDecoration(
                  labelText: 'Amount',
                  prefixText: '${state.currencySymbol} ',
                  hintText: '0.00',
                ),
                validator: (val) {
                  final parsed = double.tryParse(val?.trim() ?? '');
                  if (parsed == null || !parsed.isFinite || parsed <= 0) {
                    return 'Enter a valid amount greater than 0';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              if (_type != 'transfer') ...[
                Text(
                  'Category',
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 44,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 8),
                    itemBuilder: (context, index) {
                      final cat = categories[index];
                      final isSelected = resolvedCat?.id == cat.id;
                      return ChoiceChip(
                        avatar: CategoryIconBadge(
                          iconCode: cat.iconCode,
                          colorValue: cat.colorValue,
                          size: 24,
                        ),
                        label: Text(cat.name),
                        selected: isSelected,
                        onSelected: (_) {
                          setState(() => _selectedCategoryId = cat.id);
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: _pickDate,
                      borderRadius: BorderRadius.circular(14),
                      child: InputDecorator(
                        decoration: const InputDecoration(
                          labelText: 'Date',
                          prefixIcon: Icon(Icons.calendar_today_rounded, size: 18),
                        ),
                        child: Text(
                          DateUtilsExt.formatDisplayDate(_selectedDate),
                          style: theme.textTheme.bodyMedium,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Payment Method',
                style: theme.textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppConstants.paymentMethods.map((method) {
                  return ChoiceChip(
                    label: Text(method),
                    selected: _paymentMethod == method,
                    onSelected: (_) => setState(() => _paymentMethod = method),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descriptionController,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  hintText: 'e.g., Lunch, Metro pass, Salary',
                ),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesController,
                textCapitalization: TextCapitalization.sentences,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Notes (optional)',
                  hintText: 'Any extra details...',
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: _isSaving ? null : _save,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  _isSaving
                      ? 'Saving...'
                      : (_isEditing ? 'Save Changes' : 'Add Transaction'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
