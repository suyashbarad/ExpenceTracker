import '../../core/constants/app_constants.dart';
import '../db/database_helper.dart';
import '../models/budget_model.dart';

class BudgetRepository {
  final DatabaseHelper _dbHelper;

  BudgetRepository([DatabaseHelper? dbHelper])
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<double?> getOverallLimit(String yearMonth) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT limit_amount FROM budgets
      WHERE category_id IS NULL AND year_month IN (?, ?)
      ORDER BY CASE WHEN year_month = ? THEN 0 ELSE 1 END
      LIMIT 1
      ''',
      [yearMonth, AppConstants.globalBudgetKey, yearMonth],
    );
    if (rows.isEmpty) return null;
    return (rows.first['limit_amount'] as num).toDouble();
  }

  Future<void> setOverallLimit(
    String yearMonth,
    double limitAmount, {
    bool applyGlobally = true,
  }) async {
    final db = await _dbHelper.database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await _upsertBudgetRow(
        txn,
        yearMonth: yearMonth,
        categoryId: null,
        limitAmount: limitAmount,
        updatedAt: now,
      );
      if (applyGlobally) {
        await _upsertBudgetRow(
          txn,
          yearMonth: AppConstants.globalBudgetKey,
          categoryId: null,
          limitAmount: limitAmount,
          updatedAt: now,
        );
      }
    });
  }

  Future<Map<int, double>> getCategoryLimits(String yearMonth) async {
    final db = await _dbHelper.database;
    final globalRows = await db.query(
      'budgets',
      where: 'category_id IS NOT NULL AND year_month = ?',
      whereArgs: [AppConstants.globalBudgetKey],
    );
    final monthRows = await db.query(
      'budgets',
      where: 'category_id IS NOT NULL AND year_month = ?',
      whereArgs: [yearMonth],
    );

    final limits = <int, double>{};
    for (final row in globalRows) {
      final catId = row['category_id'] as int?;
      if (catId != null) {
        limits[catId] = (row['limit_amount'] as num).toDouble();
      }
    }
    for (final row in monthRows) {
      final catId = row['category_id'] as int?;
      if (catId != null) {
        limits[catId] = (row['limit_amount'] as num).toDouble();
      }
    }
    return limits;
  }

  Future<void> setCategoryLimit(
    String yearMonth,
    int categoryId,
    double limitAmount, {
    bool applyGlobally = true,
  }) async {
    final db = await _dbHelper.database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await _upsertBudgetRow(
        txn,
        yearMonth: yearMonth,
        categoryId: categoryId,
        limitAmount: limitAmount,
        updatedAt: now,
      );
      if (applyGlobally) {
        await _upsertBudgetRow(
          txn,
          yearMonth: AppConstants.globalBudgetKey,
          categoryId: categoryId,
          limitAmount: limitAmount,
          updatedAt: now,
        );
      }
    });
  }

  Future<void> removeCategoryLimit(
    String yearMonth,
    int categoryId, {
    bool removeGlobal = true,
  }) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.delete(
        'budgets',
        where: 'year_month = ? AND category_id = ?',
        whereArgs: [yearMonth, categoryId],
      );
      if (removeGlobal) {
        await txn.delete(
          'budgets',
          where: 'year_month = ? AND category_id = ?',
          whereArgs: [AppConstants.globalBudgetKey, categoryId],
        );
      }
    });
  }

  Future<List<BudgetModel>> getAllRaw() async {
    final db = await _dbHelper.database;
    final rows = await db.query('budgets');
    return rows.map(BudgetModel.fromMap).toList();
  }

  Future<void> _upsertBudgetRow(
    dynamic txn, {
    required String yearMonth,
    required int? categoryId,
    required double limitAmount,
    required String updatedAt,
  }) async {
    final existing = categoryId == null
        ? await txn.query(
            'budgets',
            where: 'year_month = ? AND category_id IS NULL',
            whereArgs: [yearMonth],
            limit: 1,
          )
        : await txn.query(
            'budgets',
            where: 'year_month = ? AND category_id = ?',
            whereArgs: [yearMonth, categoryId],
            limit: 1,
          );

    if (existing.isEmpty) {
      await txn.insert('budgets', {
        'year_month': yearMonth,
        'category_id': categoryId,
        'limit_amount': limitAmount,
        'updated_at': updatedAt,
      });
    } else {
      await txn.update(
        'budgets',
        {
          'limit_amount': limitAmount,
          'updated_at': updatedAt,
        },
        where: 'id = ?',
        whereArgs: [existing.first['id']],
      );
    }
  }
}
