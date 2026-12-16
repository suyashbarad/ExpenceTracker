import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils_ext.dart';
import '../../providers/app_state_provider.dart';
import '../screens/settings_screen.dart';
import '../widgets/add_transaction_sheet.dart';
import '../widgets/budget_progress_card.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/month_year_picker.dart';
import '../widgets/summary_metric_card.dart';
import '../widgets/transaction_tile.dart';

class DashboardScreen extends StatelessWidget {
  final VoidCallback onNavigateToHistory;
  final VoidCallback onNavigateToBudgets;

  const DashboardScreen({
    super.key,
    required this.onNavigateToHistory,
    required this.onNavigateToBudgets,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.watch<AppStateProvider>();
    final symbol = state.currencySymbol;
    final summary = state.monthSummary;
    final overallBudget = state.overallBudgetStatus;
    final warnings = state.activeBudgetWarnings;

    return Scaffold(
      appBar: AppBar(
        title: const Text('PaisaTrack'),
        actions: [
          IconButton(
            tooltip: 'Settings & Backup',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const SettingsScreen(),
                ),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => state.initialize(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
          children: [
            Center(
              child: MonthYearPicker(
                selectedMonth: state.selectedMonth,
                onMonthChanged: state.selectMonth,
              ),
            ),
            const SizedBox(height: 16),

            // Budget 80% / 100% Alert Banner
            if (warnings.isNotEmpty) ...[
              _BudgetWarningBanner(
                warnings: warnings,
                onTap: onNavigateToBudgets,
              ),
              const SizedBox(height: 14),
            ],

            // Hero Balance & Savings Card
            _HeroBalanceCard(
              monthLabel: DateUtilsExt.formatMonthLabel(state.selectedMonth),
              remainingBalance: state.remainingBalance,
              savings: summary.savings,
              hasOverallBudget: overallBudget != null,
              currencySymbol: symbol,
            ),
            const SizedBox(height: 12),

            // Income & Expenses Row
            Row(
              children: [
                Expanded(
                  child: SummaryMetricCard(
                    label: 'Income',
                    amount: summary.income,
                    currencySymbol: symbol,
                    accentColor: AppColors.income,
                    icon: Icons.south_west_rounded,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SummaryMetricCard(
                    label: 'Expenses',
                    amount: summary.expenses,
                    currencySymbol: symbol,
                    accentColor: AppColors.expense,
                    icon: Icons.north_east_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Monthly Expense Progress
            if (overallBudget != null) ...[
              BudgetProgressCard(
                status: overallBudget,
                currencySymbol: symbol,
                onTap: onNavigateToBudgets,
              ),
            ] else ...[
              Card(
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  leading: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.speed_rounded,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  title: const Text(
                    'Set Monthly Spending Limit',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  subtitle: const Text(
                    'Track monthly progress and get 80% & 100% alerts',
                    style: TextStyle(fontSize: 12),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: onNavigateToBudgets,
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Expense Category Breakdown
            _CategoryBreakdownCard(
              breakdown: state.categoryBreakdown,
              totalExpenses: summary.expenses,
              currencySymbol: symbol,
              state: state,
            ),
            const SizedBox(height: 16),

            // Recent Transactions
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Recent Transactions',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                TextButton(
                  onPressed: onNavigateToHistory,
                  child: const Text('See all'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (state.recentTransactions.isEmpty)
              Card(
                child: EmptyStateView(
                  icon: Icons.receipt_long_rounded,
                  title: 'No transactions this month',
                  subtitle:
                      'Tap + below to record your first expense or income offline.',
                  action: FilledButton.icon(
                    onPressed: () => showAddTransactionSheet(context),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Add Transaction'),
                  ),
                ),
              )
            else
              Card(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: state.recentTransactions.length,
                  separatorBuilder: (context, index) =>
                      const Divider(indent: 68),
                  itemBuilder: (context, index) {
                    final tx = state.recentTransactions[index];
                    return TransactionTile(
                      transaction: tx,
                      category: state.findCategoryById(tx.categoryId),
                      currencySymbol: symbol,
                      onTap: () => showAddTransactionSheet(
                        context,
                        existing: tx,
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _HeroBalanceCard extends StatelessWidget {
  final String monthLabel;
  final double remainingBalance;
  final double savings;
  final bool hasOverallBudget;
  final String currencySymbol;

  const _HeroBalanceCard({
    required this.monthLabel,
    required this.remainingBalance,
    required this.savings,
    required this.hasOverallBudget,
    required this.currencySymbol,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final gradientColors = isDark
        ? [const Color(0xFF134E4A), const Color(0xFF0F292E)]
        : [const Color(0xFF136F63), const Color(0xFF0D4F48)];

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                hasOverallBudget ? 'Remaining Budget' : 'Remaining Balance',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  monthLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              CurrencyFormatter.format(
                remainingBalance,
                symbol: currencySymbol,
              ),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 32,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.11),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.savings_rounded,
                  size: 16,
                  color: Colors.white,
                ),
                const SizedBox(width: 8),
                Text(
                  'Net Monthly Savings: ${CurrencyFormatter.format(savings, symbol: currencySymbol)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetWarningBanner extends StatelessWidget {
  final List<BudgetStatus> warnings;
  final VoidCallback onTap;

  const _BudgetWarningBanner({
    required this.warnings,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final top = warnings.first;
    final isExceeded = top.level == BudgetAlertLevel.exceeded100;
    final color = isExceeded ? AppColors.expense : AppColors.warning;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(
              isExceeded
                  ? Icons.error_outline_rounded
                  : Icons.warning_amber_rounded,
              color: color,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                warnings.length == 1
                    ? '${top.label} has reached ${top.percentage.toStringAsFixed(0)}% of its limit.'
                    : '${warnings.length} budgets reached 80%+ (${top.label} at ${top.percentage.toStringAsFixed(0)}%).',
                style: TextStyle(
                  color: color,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: color, size: 18),
          ],
        ),
      ),
    );
  }
}

class _CategoryBreakdownCard extends StatelessWidget {
  final Map<String, double> breakdown;
  final double totalExpenses;
  final String currencySymbol;
  final AppStateProvider state;

  const _CategoryBreakdownCard({
    required this.breakdown,
    required this.totalExpenses,
    required this.currencySymbol,
    required this.state,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final entries = breakdown.entries.toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Expense Breakdown',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            if (entries.isEmpty || totalExpenses <= 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'No expense data for this month yet.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color:
                          theme.colorScheme.onSurface.withValues(alpha: 0.55),
                    ),
                  ),
                ),
              )
            else
              Row(
                children: [
                  SizedBox(
                    width: 132,
                    height: 132,
                    child: PieChart(
                      PieChartData(
                        centerSpaceRadius: 36,
                        sectionsSpace: 2,
                        sections: entries.take(6).map((entry) {
                          final cat = state.findCategoryByName(entry.key);
                          final color =
                              Color(cat?.colorValue ?? 0xFF64748B);
                          return PieChartSectionData(
                            value: entry.value,
                            color: color,
                            radius: 22,
                            showTitle: false,
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      children: entries.take(5).map((entry) {
                        final cat = state.findCategoryByName(entry.key);
                        final color = Color(cat?.colorValue ?? 0xFF64748B);
                        final pct = totalExpenses > 0
                            ? (entry.value / totalExpenses * 100)
                            : 0.0;
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Container(
                                width: 9,
                                height: 9,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  entry.key,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodySmall?.copyWith(
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              Text(
                                '${pct.toStringAsFixed(0)}%',
                                style: theme.textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                  color: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.7),
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
