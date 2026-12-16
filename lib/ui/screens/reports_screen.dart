import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils_ext.dart';
import '../../data/models/monthly_report_model.dart';
import '../../providers/app_state_provider.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/month_year_picker.dart';
import '../widgets/summary_metric_card.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<AppStateProvider>();
    final symbol = state.currencySymbol;
    final report = state.currentReport;

    return Scaffold(
      appBar: AppBar(title: const Text('Monthly Reports')),
      body: report == null
          ? const EmptyStateView(
              icon: Icons.bar_chart_rounded,
              title: 'No report available',
              subtitle: 'Add transactions to generate monthly reports.',
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              children: [
                Center(
                  child: MonthYearPicker(
                    selectedMonth: state.selectedMonth,
                    onMonthChanged: state.selectMonth,
                  ),
                ),
                const SizedBox(height: 10),
                Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: (report.isFinalized
                              ? AppColors.income
                              : theme.colorScheme.primary)
                          .withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      report.isFinalized
                          ? 'Preserved Month-End Report'
                          : 'Live Month-to-Date Report',
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: report.isFinalized
                            ? AppColors.income
                            : theme.colorScheme.primary,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Totals Grid
                Row(
                  children: [
                    Expanded(
                      child: SummaryMetricCard(
                        label: 'Total Income',
                        amount: report.totalIncome,
                        currencySymbol: symbol,
                        accentColor: AppColors.income,
                        icon: Icons.south_west_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SummaryMetricCard(
                        label: 'Total Expenses',
                        amount: report.totalExpenses,
                        currencySymbol: symbol,
                        accentColor: AppColors.expense,
                        icon: Icons.north_east_rounded,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: SummaryMetricCard(
                        label: 'Net Savings',
                        amount: report.netSavings,
                        currencySymbol: symbol,
                        accentColor: report.netSavings >= 0
                            ? AppColors.income
                            : AppColors.expense,
                        icon: Icons.savings_rounded,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      color: AppColors.warning
                                          .withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: const Icon(
                                      Icons.local_fire_department_rounded,
                                      size: 17,
                                      color: AppColors.warning,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      'Top Category',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style:
                                          theme.textTheme.bodySmall?.copyWith(
                                        color: theme.colorScheme.onSurface
                                            .withValues(alpha: 0.65),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text(
                                report.highestCategory ?? 'None',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (report.highestCategory != null)
                                Text(
                                  CurrencyFormatter.format(
                                    report.highestCategoryAmount,
                                    symbol: symbol,
                                  ),
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: 0.6),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Comparison with previous month
                _PreviousMonthComparisonCard(
                  report: report,
                  currencySymbol: symbol,
                ),
                const SizedBox(height: 16),

                // Daily spending chart
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Daily Spending',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          height: 185,
                          child: _DailySpendingChart(report: report),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Category-wise spending chart & list
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Category-wise Spending',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 14),
                        if (report.categoryBreakdown.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            child: Center(
                              child: Text(
                                'No category expenses recorded.',
                                style: theme.textTheme.bodySmall,
                              ),
                            ),
                          )
                        else ...[
                          SizedBox(
                            height: 180,
                            child: PieChart(
                              PieChartData(
                                centerSpaceRadius: 42,
                                sectionsSpace: 2,
                                sections:
                                    report.categoryBreakdown.entries.map((e) {
                                  final cat =
                                      state.findCategoryByName(e.key);
                                  final pct = report.totalExpenses > 0
                                      ? (e.value / report.totalExpenses * 100)
                                      : 0.0;
                                  return PieChartSectionData(
                                    value: e.value,
                                    color:
                                        Color(cat?.colorValue ?? 0xFF64748B),
                                    radius: 34,
                                    title: pct >= 10
                                        ? '${pct.toStringAsFixed(0)}%'
                                        : '',
                                    titleStyle: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          ),
                          const SizedBox(height: 14),
                          ...report.categoryBreakdown.entries.map((e) {
                            final cat = state.findCategoryByName(e.key);
                            final color =
                                Color(cat?.colorValue ?? 0xFF64748B);
                            final pct = report.totalExpenses > 0
                                ? (e.value / report.totalExpenses * 100)
                                : 0.0;
                            return Padding(
                              padding: const EdgeInsets.symmetric(vertical: 5),
                              child: Row(
                                children: [
                                  Container(
                                    width: 10,
                                    height: 10,
                                    decoration: BoxDecoration(
                                      color: color,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      e.key,
                                      style: theme.textTheme.bodyMedium,
                                    ),
                                  ),
                                  Text(
                                    '${pct.toStringAsFixed(1)}%  ',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color: theme.colorScheme.onSurface
                                          .withValues(alpha: 0.55),
                                    ),
                                  ),
                                  Text(
                                    CurrencyFormatter.format(
                                      e.value,
                                      symbol: symbol,
                                    ),
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}

class _PreviousMonthComparisonCard extends StatelessWidget {
  final MonthlyReportModel report;
  final String currencySymbol;

  const _PreviousMonthComparisonCard({
    required this.report,
    required this.currencySymbol,
  });

  String _deltaText(double current, double previous) {
    if (previous <= 0 && current <= 0) return 'No change';
    if (previous <= 0) return 'New vs ${currencySymbol}0';
    final diff = current - previous;
    final pct = (diff / previous) * 100;
    final sign = diff >= 0 ? '+' : '';
    return '$sign${pct.toStringAsFixed(1)}%';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final prevLabel = DateUtilsExt.formatShortMonthLabel(
      DateUtilsExt.previousYearMonth(report.yearMonth),
    );

    final expDiff = report.totalExpenses - report.prevMonthExpenses;
    final incDiff = report.totalIncome - report.prevMonthIncome;
    final savDiff = report.netSavings - report.prevMonthSavings;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Compared to $prevLabel',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            _ComparisonRow(
              label: 'Expenses',
              deltaValue: _deltaText(
                report.totalExpenses,
                report.prevMonthExpenses,
              ),
              subValue:
                  'Prev: ${CurrencyFormatter.format(report.prevMonthExpenses, symbol: currencySymbol)}',
              isPositiveGood: false,
              isPositiveChange: expDiff > 0,
            ),
            const Divider(height: 18),
            _ComparisonRow(
              label: 'Income',
              deltaValue: _deltaText(
                report.totalIncome,
                report.prevMonthIncome,
              ),
              subValue:
                  'Prev: ${CurrencyFormatter.format(report.prevMonthIncome, symbol: currencySymbol)}',
              isPositiveGood: true,
              isPositiveChange: incDiff >= 0,
            ),
            const Divider(height: 18),
            _ComparisonRow(
              label: 'Net Savings',
              deltaValue: CurrencyFormatter.format(
                savDiff,
                symbol: currencySymbol,
                showSign: true,
              ),
              subValue:
                  'Prev: ${CurrencyFormatter.format(report.prevMonthSavings, symbol: currencySymbol)}',
              isPositiveGood: true,
              isPositiveChange: savDiff >= 0,
            ),
          ],
        ),
      ),
    );
  }
}

class _ComparisonRow extends StatelessWidget {
  final String label;
  final String deltaValue;
  final String subValue;
  final bool isPositiveGood;
  final bool isPositiveChange;

  const _ComparisonRow({
    required this.label,
    required this.deltaValue,
    required this.subValue,
    required this.isPositiveGood,
    required this.isPositiveChange,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final good = isPositiveGood ? isPositiveChange : !isPositiveChange;
    final color = good ? AppColors.income : AppColors.expense;

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                subValue,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.55),
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            deltaValue,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 12.5,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _DailySpendingChart extends StatelessWidget {
  final MonthlyReportModel report;

  const _DailySpendingChart({required this.report});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalDays = DateUtilsExt.daysInMonth(report.yearMonth);
    final hasAny = report.dailySpending.values.any((v) => v > 0);
    if (!hasAny) {
      return Center(
        child: Text(
          'No daily spending recorded.',
          style: theme.textTheme.bodySmall,
        ),
      );
    }

    return BarChart(
      BarChartData(
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(
            color: theme.colorScheme.outline.withValues(alpha: 0.35),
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
              reservedSize: 24,
              getTitlesWidget: (value, meta) {
                final day = value.toInt();
                if (day == 1 || day == 10 || day == 20 || day == totalDays) {
                  return SideTitleWidget(
                    axisSide: meta.axisSide,
                    child: Text(
                      '$day',
                      style: theme.textTheme.labelSmall,
                    ),
                  );
                }
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
        barGroups: List.generate(totalDays, (i) {
          final day = i + 1;
          final amount = report.dailySpending[day] ?? 0;
          return BarChartGroupData(
            x: day,
            barRods: [
              BarChartRodData(
                toY: amount,
                width: 6,
                color: theme.colorScheme.primary,
                borderRadius: BorderRadius.circular(3),
              ),
            ],
          );
        }),
      ),
    );
  }
}
