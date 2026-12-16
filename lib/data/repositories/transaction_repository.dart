import '../db/database_helper.dart';
import '../models/transaction_model.dart';

class MonthlySummary {
  final double income;
  final double expenses;
  final double transfers;

  const MonthlySummary({
    required this.income,
    required this.expenses,
    required this.transfers,
  });

  double get savings => income - expenses;
}

class TransactionFilter {
  final int? month; // 1..12
  final int? year;
  final int? categoryId;
  final String? type; // 'expense' | 'income' | 'transfer'
  final String? paymentMethod;
  final String? searchQuery;

  const TransactionFilter({
    this.month,
    this.year,
    this.categoryId,
    this.type,
    this.paymentMethod,
    this.searchQuery,
  });

  bool get hasActiveFilters =>
      month != null ||
      year != null ||
      categoryId != null ||
      type != null ||
      paymentMethod != null ||
      (searchQuery != null && searchQuery!.trim().isNotEmpty);
}

class TransactionRepository {
  final DatabaseHelper _dbHelper;

  TransactionRepository([DatabaseHelper? dbHelper])
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<int> insert(TransactionModel tx) async {
    final db = await _dbHelper.database;
    return db.insert('transactions', tx.toMap());
  }

  Future<int> update(TransactionModel tx) async {
    if (tx.id == null) {
      throw ArgumentError('Cannot update a transaction without an id.');
    }
    final db = await _dbHelper.database;
    return db.update(
      'transactions',
      tx.toMap(),
      where: 'id = ?',
      whereArgs: [tx.id],
    );
  }

  Future<int> delete(int id) async {
    final db = await _dbHelper.database;
    return db.delete(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<TransactionModel>> getAll({int? limit}) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'transactions',
      orderBy: 'date DESC, date_millis DESC, id DESC',
      limit: limit,
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<List<TransactionModel>> getByYearMonth(
    String yearMonth, {
    int? limit,
  }) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'transactions',
      where: 'substr(date, 1, 7) = ?',
      whereArgs: [yearMonth],
      orderBy: 'date DESC, date_millis DESC, id DESC',
      limit: limit,
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<List<TransactionModel>> getFiltered(TransactionFilter filter) async {
    final db = await _dbHelper.database;
    final whereClauses = <String>[];
    final whereArgs = <Object?>[];

    if (filter.year != null) {
      whereClauses.add('substr(date, 1, 4) = ?');
      whereArgs.add(filter.year.toString().padLeft(4, '0'));
    }
    if (filter.month != null) {
      whereClauses.add('substr(date, 6, 2) = ?');
      whereArgs.add(filter.month.toString().padLeft(2, '0'));
    }
    if (filter.categoryId != null) {
      whereClauses.add('category_id = ?');
      whereArgs.add(filter.categoryId);
    }
    if (filter.type != null && filter.type!.isNotEmpty) {
      whereClauses.add('type = ?');
      whereArgs.add(filter.type);
    }
    if (filter.paymentMethod != null && filter.paymentMethod!.isNotEmpty) {
      whereClauses.add('payment_method = ?');
      whereArgs.add(filter.paymentMethod);
    }
    if (filter.searchQuery != null && filter.searchQuery!.trim().isNotEmpty) {
      final q = '%${filter.searchQuery!.trim().toLowerCase()}%';
      whereClauses.add(
        '(LOWER(description) LIKE ? OR LOWER(COALESCE(notes, \'\')) LIKE ? '
        'OR LOWER(category_name) LIKE ? OR LOWER(payment_method) LIKE ? '
        'OR CAST(amount AS TEXT) LIKE ?)',
      );
      whereArgs.addAll([q, q, q, q, q]);
    }

    final rows = await db.query(
      'transactions',
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereArgs.isEmpty ? null : whereArgs,
      orderBy: 'date DESC, date_millis DESC, id DESC',
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<MonthlySummary> getMonthlySummary(String yearMonth) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(CASE WHEN type = 'income' THEN amount ELSE 0 END), 0) AS total_income,
        COALESCE(SUM(CASE WHEN type = 'expense' THEN amount ELSE 0 END), 0) AS total_expenses,
        COALESCE(SUM(CASE WHEN type = 'transfer' THEN amount ELSE 0 END), 0) AS total_transfers
      FROM transactions
      WHERE substr(date, 1, 7) = ?
      ''',
      [yearMonth],
    );
    if (rows.isEmpty) {
      return const MonthlySummary(income: 0, expenses: 0, transfers: 0);
    }
    final row = rows.first;
    return MonthlySummary(
      income: (row['total_income'] as num? ?? 0).toDouble(),
      expenses: (row['total_expenses'] as num? ?? 0).toDouble(),
      transfers: (row['total_transfers'] as num? ?? 0).toDouble(),
    );
  }

  Future<Map<int, double>> getCategoryExpenseById(String yearMonth) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT category_id, COALESCE(SUM(amount), 0) AS total
      FROM transactions
      WHERE type = 'expense' AND substr(date, 1, 7) = ?
      GROUP BY category_id
      ''',
      [yearMonth],
    );
    final result = <int, double>{};
    for (final row in rows) {
      result[row['category_id'] as int] =
          (row['total'] as num? ?? 0).toDouble();
    }
    return result;
  }

  Future<Map<String, double>> getCategoryExpenseBreakdown(
    String yearMonth,
  ) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT category_name, COALESCE(SUM(amount), 0) AS total
      FROM transactions
      WHERE type = 'expense' AND substr(date, 1, 7) = ?
      GROUP BY category_name
      ORDER BY total DESC
      ''',
      [yearMonth],
    );
    final result = <String, double>{};
    for (final row in rows) {
      result[row['category_name'] as String] =
          (row['total'] as num? ?? 0).toDouble();
    }
    return result;
  }

  Future<Map<int, double>> getDailyExpenseTotals(String yearMonth) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT CAST(substr(date, 9, 2) AS INTEGER) AS day_num,
             COALESCE(SUM(amount), 0) AS total
      FROM transactions
      WHERE type = 'expense' AND substr(date, 1, 7) = ?
      GROUP BY day_num
      ORDER BY day_num ASC
      ''',
      [yearMonth],
    );
    final result = <int, double>{};
    for (final row in rows) {
      final day = row['day_num'] as int?;
      if (day != null) {
        result[day] = (row['total'] as num? ?? 0).toDouble();
      }
    }
    return result;
  }

  Future<String?> getEarliestTransactionMonth() async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      'SELECT MIN(substr(date, 1, 7)) AS earliest FROM transactions',
    );
    if (rows.isEmpty) return null;
    return rows.first['earliest'] as String?;
  }

  Future<List<int>> getDistinctYears() async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT DISTINCT CAST(substr(date, 1, 4) AS INTEGER) AS yr
      FROM transactions
      ORDER BY yr DESC
      ''',
    );
    return rows
        .map((r) => r['yr'] as int?)
        .whereType<int>()
        .toList();
  }
}
