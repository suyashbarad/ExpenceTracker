import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../data/models/category_model.dart';
import '../../providers/app_state_provider.dart';
import '../widgets/budget_progress_card.dart';
import '../widgets/category_icon_badge.dart';
import '../widgets/month_year_picker.dart';

class BudgetsScreen extends StatelessWidget {
  const BudgetsScreen({super.key});

  Future<void> _editOverallBudget(
    BuildContext context,
    AppStateProvider state,
  ) async {
    final controller = TextEditingController(
      text: state.overallBudgetLimit != null
          ? state.overallBudgetLimit!.toStringAsFixed(0)
          : '',
    );
    bool applyGlobally = true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Monthly Spending Limit'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: InputDecoration(
                  labelText: 'Overall monthly limit',
                  prefixText: '${state.currencySymbol} ',
                ),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                value: applyGlobally,
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Apply as default for future months',
                  style: TextStyle(fontSize: 13),
                ),
                onChanged: (v) =>
                    setDialogState(() => applyGlobally = v ?? true),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final val = double.tryParse(controller.text.trim());
                if (val == null || val < 0) return;
                await state.setOverallBudget(val, applyGlobally: applyGlobally);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  Future<void> _editCategoryBudget(
    BuildContext context,
    AppStateProvider state,
    CategoryModel category,
    double? currentLimit,
  ) async {
    final controller = TextEditingController(
      text: currentLimit != null ? currentLimit.toStringAsFixed(0) : '',
    );
    bool applyGlobally = true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text('${category.name} Limit'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
                ],
                decoration: InputDecoration(
                  labelText: 'Monthly category limit',
                  prefixText: '${state.currencySymbol} ',
                ),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                value: applyGlobally,
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Apply as default for future months',
                  style: TextStyle(fontSize: 13),
                ),
                onChanged: (v) =>
                    setDialogState(() => applyGlobally = v ?? true),
              ),
            ],
          ),
          actions: [
            if (currentLimit != null)
              TextButton(
                onPressed: () async {
                  if (category.id != null) {
                    await state.removeCategoryBudget(category.id!);
                  }
                  if (ctx.mounted) Navigator.of(ctx).pop();
                },
                child: const Text(
                  'Remove',
                  style: TextStyle(color: AppColors.expense),
                ),
              ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                final val = double.tryParse(controller.text.trim());
                if (val == null || val <= 0 || category.id == null) return;
                await state.setCategoryBudget(
                  category.id!,
                  val,
                  applyGlobally: applyGlobally,
                );
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<AppStateProvider>();
    final symbol = state.currencySymbol;
    final overall = state.overallBudgetStatus;
    final catLimits = state.categoryBudgetLimits;
    final catStatuses = state.categoryBudgetStatuses;

    final unbudgetedCategories = state.expenseCategories
        .where((c) => c.id != null && !catLimits.containsKey(c.id))
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Budgets')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        children: [
          Center(
            child: MonthYearPicker(
              selectedMonth: state.selectedMonth,
              onMonthChanged: state.selectMonth,
            ),
          ),
          const SizedBox(height: 16),

          // Overall Budget Section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Overall Monthly Budget',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              TextButton.icon(
                onPressed: () => _editOverallBudget(context, state),
                icon: const Icon(Icons.edit_rounded, size: 16),
                label: Text(overall == null ? 'Set Limit' : 'Edit'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (overall != null)
            BudgetProgressCard(
              status: overall,
              currencySymbol: symbol,
              onTap: () => _editOverallBudget(context, state),
            )
          else
            Card(
              child: ListTile(
                title: const Text('No overall monthly limit set'),
                subtitle: const Text(
                  'Tap Set Limit to track monthly spending and 80%/100% alerts.',
                ),
                trailing: const Icon(Icons.add_rounded),
                onTap: () => _editOverallBudget(context, state),
              ),
            ),

          const SizedBox(height: 22),

          // Category Budgets
          Text(
            'Category Limits',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          if (catStatuses.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'No category limits set yet. Choose a category below to add a monthly spending cap.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                  ),
                ),
              ),
            )
          else
            ...catStatuses.map((status) {
              final cat = status.categoryId != null
                  ? state.findCategoryById(status.categoryId!)
                  : null;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: BudgetProgressCard(
                  status: status,
                  currencySymbol: symbol,
                  onTap: cat == null
                      ? null
                      : () => _editCategoryBudget(
                            context,
                            state,
                            cat,
                            status.limit,
                          ),
                ),
              );
            }),

          if (unbudgetedCategories.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Set Limit by Category',
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
              ),
            ),
            const SizedBox(height: 8),
            Card(
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: unbudgetedCategories.length,
                separatorBuilder: (context, index) => const Divider(indent: 64),
                itemBuilder: (context, index) {
                  final cat = unbudgetedCategories[index];
                  final spent =
                      cat.id != null ? (state.categorySpendById[cat.id!] ?? 0) : 0.0;
                  return ListTile(
                    leading: CategoryIconBadge(
                      iconCode: cat.iconCode,
                      colorValue: cat.colorValue,
                      size: 38,
                    ),
                    title: Text(
                      cat.name,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Spent this month: ${CurrencyFormatter.format(spent, symbol: symbol)}',
                      style: theme.textTheme.bodySmall,
                    ),
                    trailing: const Icon(Icons.add_circle_outline_rounded),
                    onTap: () => _editCategoryBudget(context, state, cat, null),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
