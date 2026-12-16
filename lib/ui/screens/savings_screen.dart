import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils_ext.dart';
import '../../providers/app_state_provider.dart';
import '../widgets/month_year_picker.dart';

class SavingsScreen extends StatelessWidget {
  const SavingsScreen({super.key});

  Future<void> _showTargetDialog(
    BuildContext context,
    AppStateProvider state,
  ) async {
    final controller = TextEditingController(
      text: state.savingsTarget != null
          ? state.savingsTarget!.toStringAsFixed(0)
          : '',
    );
    bool applyGlobally = true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Monthly Savings Target'),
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
                  labelText: 'Target amount',
                  prefixText: '${state.currencySymbol} ',
                ),
              ),
              const SizedBox(height: 12),
              CheckboxListTile(
                value: applyGlobally,
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Use as default for future months',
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
                await state.setSavingsTarget(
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
    final summary = state.monthSummary;
    final actualSavings = summary.savings;
    final target = state.savingsTarget ?? 0;
    final targetProgress =
        target > 0 ? (actualSavings / target).clamp(0.0, 1.5) : 0.0;
    final targetPct = target > 0 ? (actualSavings / target * 100) : 0.0;
    final incomeSavingsRate =
        summary.income > 0 ? (actualSavings / summary.income * 100) : 0.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Savings')),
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

          // Main Savings Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Actual Savings',
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.65),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _showTargetDialog(context, state),
                        icon: const Icon(Icons.edit_rounded, size: 16),
                        label: Text(
                          target > 0 ? 'Edit Target' : 'Set Target',
                        ),
                      ),
                    ],
                  ),
                  Text(
                    CurrencyFormatter.format(actualSavings, symbol: symbol),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: actualSavings >= 0
                          ? AppColors.income
                          : AppColors.expense,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Calculated as Income (${CurrencyFormatter.format(summary.income, symbol: symbol)}) − Expenses (${CurrencyFormatter.format(summary.expenses, symbol: symbol)}). Account transfers excluded.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: _SavingsMiniStat(
                          label: 'Monthly Target',
                          value: target > 0
                              ? CurrencyFormatter.format(target, symbol: symbol)
                              : 'Not set',
                        ),
                      ),
                      Expanded(
                        child: _SavingsMiniStat(
                          label: 'Goal Progress',
                          value: target > 0
                              ? '${targetPct.toStringAsFixed(1)}%'
                              : '—',
                        ),
                      ),
                      Expanded(
                        child: _SavingsMiniStat(
                          label: 'Savings Rate',
                          value: '${incomeSavingsRate.toStringAsFixed(1)}%',
                        ),
                      ),
                    ],
                  ),
                  if (target > 0) ...[
                    const SizedBox(height: 14),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: targetProgress.clamp(0.0, 1.0),
                        minHeight: 9,
                        backgroundColor:
                            theme.colorScheme.onSurface.withValues(alpha: 0.08),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          actualSavings >= target
                              ? AppColors.income
                              : theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Savings History Chart
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Savings Trend (Recent Months)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 190,
                    child: _SavingsHistoryChart(
                      history: state.savingsHistory,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          Text(
            'Savings History',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          ...state.savingsHistory.reversed.map((point) {
            final t = point.targetSavings ?? 0;
            final pct = t > 0 ? (point.actualSavings / t * 100) : null;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                child: ListTile(
                  title: Text(
                    DateUtilsExt.formatMonthLabel(point.yearMonth),
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    t > 0
                        ? 'Target: ${CurrencyFormatter.format(t, symbol: symbol)} • ${pct!.toStringAsFixed(0)}%'
                        : 'Income ${CurrencyFormatter.format(point.income, symbol: symbol)} • Expenses ${CurrencyFormatter.format(point.expenses, symbol: symbol)}',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: Text(
                    CurrencyFormatter.format(
                      point.actualSavings,
                      symbol: symbol,
                      showSign: true,
                    ),
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: point.actualSavings >= 0
                          ? AppColors.income
                          : AppColors.expense,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _SavingsMiniStat extends StatelessWidget {
  final String label;
  final String value;

  const _SavingsMiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _SavingsHistoryChart extends StatelessWidget {
  final List<MonthlySavingsPoint> history;

  const _SavingsHistoryChart({required this.history});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (history.isEmpty) {
      return const Center(child: Text('No savings history yet'));
    }

    return BarChart(
      BarChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: theme.colorScheme.outline.withValues(alpha: 0.4),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= history.length) {
                  return const SizedBox.shrink();
                }
                final label = DateUtilsExt.formatShortMonthLabel(
                  history[idx].yearMonth,
                ).split(' ').first;
                return SideTitleWidget(
                  axisSide: meta.axisSide,
                  child: Text(
                    label,
                    style: theme.textTheme.labelSmall,
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: List.generate(history.length, (i) {
          final val = history[i].actualSavings;
          return BarChartGroupData(
            x: i,
            barRods: [
              BarChartRodData(
                toY: val,
                width: 18,
                color: val >= 0 ? AppColors.income : AppColors.expense,
                borderRadius: BorderRadius.circular(6),
              ),
            ],
          );
        }),
      ),
    );
  }
}
