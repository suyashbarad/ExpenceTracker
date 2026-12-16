import 'package:sqflite/sqflite.dart';

import '../db/database_helper.dart';
import '../models/monthly_report_model.dart';

class ReportRepository {
  final DatabaseHelper _dbHelper;

  ReportRepository([DatabaseHelper? dbHelper])
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<MonthlyReportModel?> getByYearMonth(String yearMonth) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'monthly_reports',
      where: 'year_month = ?',
      whereArgs: [yearMonth],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return MonthlyReportModel.fromMap(rows.first);
  }

  Future<void> upsert(MonthlyReportModel report) async {
    final db = await _dbHelper.database;
    final map = report.toMap()..remove('id');
    await db.insert(
      'monthly_reports',
      map,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<MonthlyReportModel>> getAll() async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'monthly_reports',
      orderBy: 'year_month DESC',
    );
    return rows.map(MonthlyReportModel.fromMap).toList();
  }
}
