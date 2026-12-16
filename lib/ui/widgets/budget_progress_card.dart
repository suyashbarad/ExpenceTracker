import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../providers/app_state_provider.dart';

class BudgetProgressCard extends StatelessWidget {
  final BudgetStatus status;
  final String currencySymbol;
  final VoidCallback? onTap;
  final Widget? trailing;

  const BudgetProgressCard({
    super.key,
    required this.status,
    required this.currencySymbol,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final progress = status.ratio.clamp(0.0, 1.0);
    final barColor = switch (status.level) {
      BudgetAlertLevel.exceeded100 => AppColors.expense,
      BudgetAlertLevel.warning80 => AppColors.warning,
      BudgetAlertLevel.ok => theme.colorScheme.primary,
    };

    final statusBadge = switch (status.level) {
      BudgetAlertLevel.exceeded100 => '100% Limit Reached',
      BudgetAlertLevel.warning80 => '80% Budget Warning',
      BudgetAlertLevel.ok => '${status.percentage.toStringAsFixed(0)}% used',
    };

    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      status.label,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: barColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      statusBadge,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: barColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (trailing != null) ...[
                    const SizedBox(width: 4),
                    trailing!,
                  ],
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: progress),
                  duration: const Duration(milliseconds: 450),
                  curve: Curves.easeOutCubic,
                  builder: (context, value, _) {
                    return LinearProgressIndicator(
                      value: value,
                      minHeight: 8,
                      backgroundColor:
                          theme.colorScheme.onSurface.withValues(alpha: 0.08),
                      valueColor: AlwaysStoppedAnimation<Color>(barColor),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Spent ${CurrencyFormatter.format(status.spent, symbol: currencySymbol)} of ${CurrencyFormatter.format(status.limit, symbol: currencySymbol)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    status.remaining >= 0
                        ? '${CurrencyFormatter.format(status.remaining, symbol: currencySymbol)} left'
                        : '${CurrencyFormatter.format(status.remaining.abs(), symbol: currencySymbol)} over',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: status.remaining >= 0
                          ? theme.colorScheme.onSurface
                          : AppColors.expense,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
