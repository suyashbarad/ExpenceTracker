import 'package:flutter/material.dart';

import '../../core/utils/date_utils_ext.dart';

class MonthYearPicker extends StatelessWidget {
  final String selectedMonth;
  final ValueChanged<String> onMonthChanged;

  const MonthYearPicker({
    super.key,
    required this.selectedMonth,
    required this.onMonthChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final currentYm = DateUtilsExt.toYearMonth(DateTime.now());
    final canGoNext = selectedMonth.compareTo(currentYm) < 0;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: BoxDecoration(
        color: theme.cardTheme.color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Previous month',
            icon: const Icon(Icons.chevron_left_rounded, size: 20),
            onPressed: () =>
                onMonthChanged(DateUtilsExt.previousYearMonth(selectedMonth)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              DateUtilsExt.formatMonthLabel(selectedMonth),
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Next month',
            icon: const Icon(Icons.chevron_right_rounded, size: 20),
            onPressed: canGoNext
                ? () => onMonthChanged(DateUtilsExt.nextYearMonth(selectedMonth))
                : null,
          ),
        ],
      ),
    );
  }
}
