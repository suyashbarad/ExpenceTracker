import 'package:intl/intl.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static String format(
    double amount, {
    String symbol = '₹',
    bool showSign = false,
    bool compact = false,
  }) {
    final isNegative = amount < 0;
    final absValue = amount.abs();

    String formattedNumber;
    if (compact && absValue >= 100000) {
      if (symbol == '₹') {
        if (absValue >= 10000000) {
          formattedNumber = '${(absValue / 10000000).toStringAsFixed(2)}Cr';
        } else {
          formattedNumber = '${(absValue / 100000).toStringAsFixed(2)}L';
        }
      } else {
        formattedNumber = NumberFormat.compact().format(absValue);
      }
    } else {
      final locale = symbol == '₹' ? 'en_IN' : 'en_US';
      final hasDecimals = (absValue - absValue.truncateToDouble()).abs() > 0.001;
      final pattern = hasDecimals ? '#,##0.00' : '#,##0';
      formattedNumber = NumberFormat(pattern, locale).format(absValue);
    }

    final prefix = isNegative
        ? '-'
        : (showSign && absValue > 0 ? '+' : '');
    return '$prefix$symbol$formattedNumber';
  }
}
