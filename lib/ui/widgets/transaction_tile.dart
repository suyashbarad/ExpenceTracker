import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/currency_formatter.dart';
import '../../core/utils/date_utils_ext.dart';
import '../../data/models/category_model.dart';
import '../../data/models/transaction_model.dart';
import 'category_icon_badge.dart';

class TransactionTile extends StatelessWidget {
  final TransactionModel transaction;
  final CategoryModel? category;
  final String currencySymbol;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const TransactionTile({
    super.key,
    required this.transaction,
    required this.category,
    required this.currencySymbol,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIncome = transaction.type == 'income';
    final isTransfer = transaction.type == 'transfer';

    final amountColor = isIncome
        ? AppColors.income
        : (isTransfer ? AppColors.transfer : theme.colorScheme.onSurface);

    final prefix = isIncome ? '+' : (isTransfer ? '' : '-');
    final formattedAmount =
        '$prefix${CurrencyFormatter.format(transaction.amount, symbol: currencySymbol)}';

    final title = transaction.description.trim().isNotEmpty
        ? transaction.description.trim()
        : transaction.categoryName;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            CategoryIconBadge(
              iconCode: category?.iconCode ?? (isTransfer ? 23 : 9),
              colorValue: category?.colorValue ??
                  (isTransfer ? 0xFF6366F1 : 0xFF64748B),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${transaction.categoryName} • ${transaction.paymentMethod}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurface
                                .withValues(alpha: 0.6),
                          ),
                        ),
                      ),
                      Text(
                        ' • ${DateUtilsExt.formatDisplayDate(transaction.dateTime)}',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  formattedAmount,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: amountColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                if (isTransfer)
                  Text(
                    'Transfer',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: AppColors.transfer,
                      fontSize: 10,
                    ),
                  ),
              ],
            ),
            if (onDelete != null) ...[
              const SizedBox(width: 4),
              IconButton(
                icon: Icon(
                  Icons.delete_outline_rounded,
                  size: 18,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                ),
                tooltip: 'Delete transaction',
                visualDensity: VisualDensity.compact,
                onPressed: onDelete,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
