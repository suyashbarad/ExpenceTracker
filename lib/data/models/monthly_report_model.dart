import 'dart:convert';

class MonthlyReportModel {
  final int? id;
  final String yearMonth; // 'YYYY-MM'
  final double totalIncome;
  final double totalExpenses;
  final double netSavings;
  final String? highestCategory;
  final double highestCategoryAmount;
  final Map<String, double> categoryBreakdown;
  final Map<int, double> dailySpending;
  final double prevMonthExpenses;
  final double prevMonthIncome;
  final String generatedAt;
  final bool isFinalized;

  const MonthlyReportModel({
    this.id,
    required this.yearMonth,
    required this.totalIncome,
    required this.totalExpenses,
    required this.netSavings,
    this.highestCategory,
    required this.highestCategoryAmount,
    required this.categoryBreakdown,
    required this.dailySpending,
    required this.prevMonthExpenses,
    required this.prevMonthIncome,
    required this.generatedAt,
    this.isFinalized = true,
  });

  double get prevMonthSavings => prevMonthIncome - prevMonthExpenses;

  factory MonthlyReportModel.fromMap(Map<String, dynamic> map) {
    final rawCat = jsonDecode(
      map['category_breakdown_json'] as String? ?? '{}',
    ) as Map<String, dynamic>;
    final catMap = rawCat.map(
      (k, v) => MapEntry(k, (v as num).toDouble()),
    );

    final rawDaily = jsonDecode(
      map['daily_spending_json'] as String? ?? '{}',
    ) as Map<String, dynamic>;
    final dailyMap = <int, double>{};
    rawDaily.forEach((k, v) {
      final day = int.tryParse(k);
      if (day != null) {
        dailyMap[day] = (v as num).toDouble();
      }
    });

    return MonthlyReportModel(
      id: map['id'] as int?,
      yearMonth: map['year_month'] as String,
      totalIncome: (map['total_income'] as num).toDouble(),
      totalExpenses: (map['total_expenses'] as num).toDouble(),
      netSavings: (map['net_savings'] as num).toDouble(),
      highestCategory: map['highest_category'] as String?,
      highestCategoryAmount:
          (map['highest_category_amount'] as num? ?? 0).toDouble(),
      categoryBreakdown: catMap,
      dailySpending: dailyMap,
      prevMonthExpenses: (map['prev_month_expenses'] as num? ?? 0).toDouble(),
      prevMonthIncome: (map['prev_month_income'] as num? ?? 0).toDouble(),
      generatedAt: map['generated_at'] as String? ?? '',
      isFinalized: (map['is_finalized'] as int? ?? 1) == 1,
    );
  }

  Map<String, dynamic> toMap() {
    final dailyStringKeyed = dailySpending.map(
      (k, v) => MapEntry(k.toString(), v),
    );
    return {
      if (id != null) 'id': id,
      'year_month': yearMonth,
      'total_income': totalIncome,
      'total_expenses': totalExpenses,
      'net_savings': netSavings,
      'highest_category': highestCategory,
      'highest_category_amount': highestCategoryAmount,
      'category_breakdown_json': jsonEncode(categoryBreakdown),
      'daily_spending_json': jsonEncode(dailyStringKeyed),
      'prev_month_expenses': prevMonthExpenses,
      'prev_month_income': prevMonthIncome,
      'generated_at': generatedAt,
      'is_finalized': isFinalized ? 1 : 0,
    };
  }
}
