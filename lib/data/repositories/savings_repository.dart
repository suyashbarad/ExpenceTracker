import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../db/database_helper.dart';
import '../models/savings_goal_model.dart';

class SavingsRepository {
  final DatabaseHelper _dbHelper;

  SavingsRepository([DatabaseHelper? dbHelper])
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<double?> getTargetForMonth(String yearMonth) async {
    final db = await _dbHelper.database;
    final rows = await db.rawQuery(
      '''
      SELECT target_amount FROM savings_goals
      WHERE year_month IN (?, ?)
      ORDER BY CASE WHEN year_month = ? THEN 0 ELSE 1 END
      LIMIT 1
      ''',
      [yearMonth, AppConstants.globalBudgetKey, yearMonth],
    );
    if (rows.isEmpty) return null;
    return (rows.first['target_amount'] as num).toDouble();
  }

  Future<void> setTargetForMonth(
    String yearMonth,
    double targetAmount, {
    bool applyGlobally = true,
  }) async {
    final db = await _dbHelper.database;
    final now = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.insert(
        'savings_goals',
        {
          'year_month': yearMonth,
          'target_amount': targetAmount,
          'updated_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      if (applyGlobally) {
        await txn.insert(
          'savings_goals',
          {
            'year_month': AppConstants.globalBudgetKey,
            'target_amount': targetAmount,
            'updated_at': now,
          },
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });
  }

  Future<List<SavingsGoalModel>> getAll() async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'savings_goals',
      orderBy: 'year_month DESC',
    );
    return rows.map(SavingsGoalModel.fromMap).toList();
  }
}
