class TransactionModel {
  final int? id;
  final String type; // 'expense' | 'income' | 'transfer'
  final double amount;
  final int categoryId;
  final String categoryName;
  final String date; // YYYY-MM-DD
  final int dateMillis;
  final String paymentMethod; // Cash | UPI | Card | Bank
  final String description;
  final String? notes;
  final String createdAt;
  final String updatedAt;

  const TransactionModel({
    this.id,
    required this.type,
    required this.amount,
    required this.categoryId,
    required this.categoryName,
    required this.date,
    required this.dateMillis,
    required this.paymentMethod,
    required this.description,
    this.notes,
    required this.createdAt,
    required this.updatedAt,
  });

  String get yearMonth => date.length >= 7 ? date.substring(0, 7) : date;

  DateTime get dateTime => DateTime.tryParse(date) ?? DateTime.now();

  factory TransactionModel.fromMap(Map<String, dynamic> map) {
    return TransactionModel(
      id: map['id'] as int?,
      type: map['type'] as String,
      amount: (map['amount'] as num).toDouble(),
      categoryId: map['category_id'] as int,
      categoryName: map['category_name'] as String,
      date: map['date'] as String,
      dateMillis: map['date_millis'] as int,
      paymentMethod: map['payment_method'] as String,
      description: map['description'] as String? ?? '',
      notes: map['notes'] as String?,
      createdAt: map['created_at'] as String? ?? '',
      updatedAt: map['updated_at'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'type': type,
      'amount': amount,
      'category_id': categoryId,
      'category_name': categoryName,
      'date': date,
      'date_millis': dateMillis,
      'payment_method': paymentMethod,
      'description': description,
      'notes': notes,
      'created_at': createdAt,
      'updated_at': updatedAt,
    };
  }

  TransactionModel copyWith({
    int? id,
    String? type,
    double? amount,
    int? categoryId,
    String? categoryName,
    String? date,
    int? dateMillis,
    String? paymentMethod,
    String? description,
    String? notes,
    bool clearNotes = false,
    String? createdAt,
    String? updatedAt,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      categoryId: categoryId ?? this.categoryId,
      categoryName: categoryName ?? this.categoryName,
      date: date ?? this.date,
      dateMillis: dateMillis ?? this.dateMillis,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      description: description ?? this.description,
      notes: clearNotes ? null : (notes ?? this.notes),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
