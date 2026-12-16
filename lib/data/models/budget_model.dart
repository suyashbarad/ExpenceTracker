class BudgetModel {
  final int? id;
  final String yearMonth; // 'YYYY-MM' or 'GLOBAL'
  final int? categoryId; // null => overall monthly spending limit
  final double limitAmount;
  final String updatedAt;

  const BudgetModel({
    this.id,
    required this.yearMonth,
    this.categoryId,
    required this.limitAmount,
    required this.updatedAt,
  });

  bool get isOverall => categoryId == null;

  factory BudgetModel.fromMap(Map<String, dynamic> map) {
    return BudgetModel(
      id: map['id'] as int?,
      yearMonth: map['year_month'] as String,
      categoryId: map['category_id'] as int?,
      limitAmount: (map['limit_amount'] as num).toDouble(),
      updatedAt: map['updated_at'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'year_month': yearMonth,
      'category_id': categoryId,
      'limit_amount': limitAmount,
      'updated_at': updatedAt,
    };
  }
}
