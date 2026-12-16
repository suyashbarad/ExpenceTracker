import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/csv_helper.dart';
import '../db/database_helper.dart';
import '../db/database_migrations.dart';
import '../models/transaction_model.dart';
import 'preferences_service.dart';

class BackupService {
  final DatabaseHelper _dbHelper;
  final PreferencesService _prefs;

  BackupService({
    DatabaseHelper? dbHelper,
    required PreferencesService preferencesService,
  })  : _dbHelper = dbHelper ?? DatabaseHelper.instance,
        _prefs = preferencesService;

  Future<String> buildBackupJson() async {
    final db = await _dbHelper.database;
    final categories = await db.query('categories', orderBy: 'id ASC');
    final transactions = await db.query('transactions', orderBy: 'id ASC');
    final budgets = await db.query('budgets', orderBy: 'id ASC');
    final savingsGoals = await db.query('savings_goals', orderBy: 'id ASC');
    final reports = await db.query('monthly_reports', orderBy: 'id ASC');
    final currency = await _prefs.getCurrencySymbol();

    final payload = {
      'app': AppConstants.appName,
      'schema_version': AppConstants.backupSchemaVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'settings': {
        'currency_symbol': currency,
      },
      'data': {
        'categories': categories,
        'transactions': transactions,
        'budgets': budgets,
        'savings_goals': savingsGoals,
        'monthly_reports': reports,
      },
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<File> saveLocalBackupFile() async {
    final jsonContent = await buildBackupJson();
    final dir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(dir.path, 'backups'));
    if (!await backupDir.exists()) {
      await backupDir.create(recursive: true);
    }
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final file = File(p.join(backupDir.path, 'paisatrack_backup_$stamp.json'));
    return file.writeAsString(jsonContent, flush: true);
  }

  Future<List<File>> listLocalBackups() async {
    final dir = await getApplicationDocumentsDirectory();
    final backupDir = Directory(p.join(dir.path, 'backups'));
    if (!await backupDir.exists()) return [];
    final entities = await backupDir.list().toList();
    final files = entities
        .whereType<File>()
        .where((f) => f.path.toLowerCase().endsWith('.json'))
        .toList();
    files.sort((a, b) => b.path.compareTo(a.path));
    return files;
  }

  Future<void> restoreFromJsonString(String rawJson) async {
    final dynamic decoded;
    try {
      decoded = jsonDecode(rawJson);
    } catch (_) {
      throw const FormatException('Invalid JSON file.');
    }

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Backup root must be a JSON object.');
    }
    if (decoded['app'] != AppConstants.appName ||
        decoded['data'] is! Map<String, dynamic>) {
      throw const FormatException(
        'This file is not a valid PaisaTrack backup.',
      );
    }

    final data = decoded['data'] as Map<String, dynamic>;
    final categories = _asRowList(data['categories'], 'categories');
    final transactions = _asRowList(data['transactions'], 'transactions');
    final budgets = _asRowList(data['budgets'], 'budgets');
    final savingsGoals = _asRowList(data['savings_goals'], 'savings_goals');
    final reports = _asRowList(data['monthly_reports'], 'monthly_reports');

    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('budgets');
      await txn.delete('savings_goals');
      await txn.delete('monthly_reports');
      await txn.delete('categories');

      for (final row in categories) {
        await txn.insert(
          'categories',
          _sanitizeRow(row, const [
            'id',
            'name',
            'type',
            'icon_code',
            'color_value',
            'is_default',
            'created_at',
          ]),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      if (categories.isEmpty) {
        await DatabaseMigrations.seedDefaultCategories(txn);
      }

      for (final row in transactions) {
        await txn.insert(
          'transactions',
          _sanitizeRow(row, const [
            'id',
            'type',
            'amount',
            'category_id',
            'category_name',
            'date',
            'date_millis',
            'payment_method',
            'description',
            'notes',
            'created_at',
            'updated_at',
          ]),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      for (final row in budgets) {
        await txn.insert(
          'budgets',
          _sanitizeRow(row, const [
            'id',
            'year_month',
            'category_id',
            'limit_amount',
            'updated_at',
          ]),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      for (final row in savingsGoals) {
        await txn.insert(
          'savings_goals',
          _sanitizeRow(row, const [
            'id',
            'year_month',
            'target_amount',
            'updated_at',
          ]),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      for (final row in reports) {
        await txn.insert(
          'monthly_reports',
          _sanitizeRow(row, const [
            'id',
            'year_month',
            'total_income',
            'total_expenses',
            'net_savings',
            'highest_category',
            'highest_category_amount',
            'category_breakdown_json',
            'daily_spending_json',
            'prev_month_expenses',
            'prev_month_income',
            'generated_at',
            'is_finalized',
          ]),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
    });

    final settings = decoded['settings'];
    if (settings is Map<String, dynamic>) {
      final symbol = settings['currency_symbol'];
      if (symbol is String && symbol.isNotEmpty) {
        await _prefs.setCurrencySymbol(symbol);
      }
    }
  }

  Future<File> exportCsvFile(List<TransactionModel> transactions) async {
    final csv = CsvHelper.transactionsToCsv(transactions);
    final dir = await getApplicationDocumentsDirectory();
    final exportDir = Directory(p.join(dir.path, 'exports'));
    if (!await exportDir.exists()) {
      await exportDir.create(recursive: true);
    }
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final file = File(p.join(exportDir.path, 'paisatrack_transactions_$stamp.csv'));
    return file.writeAsString(csv, flush: true);
  }

  List<Map<String, dynamic>> _asRowList(dynamic value, String key) {
    if (value == null) return [];
    if (value is! List) {
      throw FormatException('Backup field "$key" must be a list.');
    }
    return value.map((item) {
      if (item is! Map<String, dynamic>) {
        throw FormatException('Invalid item in "$key".');
      }
      return item;
    }).toList();
  }

  Map<String, dynamic> _sanitizeRow(
    Map<String, dynamic> row,
    List<String> allowedColumns,
  ) {
    final clean = <String, dynamic>{};
    for (final col in allowedColumns) {
      if (row.containsKey(col)) {
        clean[col] = row[col];
      }
    }
    return clean;
  }
}
