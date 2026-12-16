class SavingsGoalModel {
  final int? id;
  final String yearMonth; // 'YYYY-MM' or 'GLOBAL'
  final double targetAmount;
  final String updatedAt;

  const SavingsGoalModel({
    this.id,
    required this.yearMonth,
    required this.targetAmount,
    required this.updatedAt,
  });

  factory SavingsGoalModel.fromMap(Map<String, dynamic> map) {
    return SavingsGoalModel(
      id: map['id'] as int?,
      yearMonth: map['year_month'] as String,
      targetAmount: (map['target_amount'] as num).toDouble(),
      updatedAt: map['updated_at'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'year_month': yearMonth,
      'target_amount': targetAmount,
      'updated_at': updatedAt,
    };
  }
}
