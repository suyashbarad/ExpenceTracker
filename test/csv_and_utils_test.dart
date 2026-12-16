import 'package:flutter_test/flutter_test.dart';
import 'package:paisatrack/core/utils/csv_helper.dart';
import 'package:paisatrack/core/utils/currency_formatter.dart';
import 'package:paisatrack/core/utils/date_utils_ext.dart';
import 'package:paisatrack/data/models/transaction_model.dart';

void main() {
  group('CurrencyFormatter', () {
    test('formats INR and USD properly with sign handling', () {
      expect(CurrencyFormatter.format(1250, symbol: '₹'), '₹1,250');
      expect(CurrencyFormatter.format(-500, symbol: '₹'), '-₹500');
      expect(
        CurrencyFormatter.format(500, symbol: '₹', showSign: true),
        '+₹500',
      );
      expect(CurrencyFormatter.format(1234.5, symbol: '\$'), '\$1,234.50');
    });
  });

  group('DateUtilsExt', () {
    test('computes previous/next year-month across year boundaries', () {
      expect(DateUtilsExt.previousYearMonth('2026-01'), '2025-12');
      expect(DateUtilsExt.nextYearMonth('2025-12'), '2026-01');
      expect(DateUtilsExt.daysInMonth('2024-02'), 29);
      expect(DateUtilsExt.daysInMonth('2026-02'), 28);
      expect(
        DateUtilsExt.monthsBetweenInclusive('2026-10', '2026-12'),
        ['2026-10', '2026-11', '2026-12'],
      );
    });
  });

  group('CsvHelper', () {
    test('escapes commas, quotes, and newlines properly', () {
      const tx = TransactionModel(
        id: 1,
        type: 'expense',
        amount: 249.50,
        categoryId: 1,
        categoryName: 'Food',
        date: '2026-12-05',
        dateMillis: 1764892800000,
        paymentMethod: 'UPI',
        description: 'Lunch, "Cafe"',
        notes: 'Line1\nLine2',
        createdAt: '2026-12-05T10:00:00Z',
        updatedAt: '2026-12-05T10:00:00Z',
      );
      final csv = CsvHelper.transactionsToCsv([tx]);
      expect(
        csv,
        contains('1,2026-12-05,expense,Food,249.50,UPI,"Lunch, ""Cafe""","Line1\nLine2"'),
      );
    });
  });
}
