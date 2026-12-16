import 'package:sqflite/sqflite.dart';

import '../../core/constants/default_categories.dart';

class DatabaseMigrations {
  DatabaseMigrations._();

  static Future<void> onCreate(Database db, int version) async {
    await _createV1Tables(db);
    await seedDefaultCategories(db);
  }

  static Future<void> onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
  ) async {
    // Future schema migrations go here sequentially:
    // if (oldVersion < 2) { await _migrateV1ToV2(db); }
  }

  static Future<void> _createV1Tables(Database db) async {
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        type TEXT NOT NULL CHECK(type IN ('expense', 'income')),
        icon_code INTEGER NOT NULL,
        color_value INTEGER NOT NULL,
        is_default INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX idx_categories_name_type
      ON categories(LOWER(name), type)
    ''');

    await db.execute('''
      CREATE TABLE transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL CHECK(type IN ('expense', 'income', 'transfer')),
        amount REAL NOT NULL CHECK(amount > 0),
        category_id INTEGER NOT NULL,
        category_name TEXT NOT NULL,
        date TEXT NOT NULL,
        date_millis INTEGER NOT NULL,
        payment_method TEXT NOT NULL,
        description TEXT NOT NULL DEFAULT '',
        notes TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE INDEX idx_transactions_date ON transactions(date)
    ''');
    await db.execute('''
      CREATE INDEX idx_transactions_type_date ON transactions(type, date)
    ''');
    await db.execute('''
      CREATE INDEX idx_transactions_category ON transactions(category_id)
    ''');

    await db.execute('''
      CREATE TABLE budgets (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        year_month TEXT NOT NULL,
        category_id INTEGER,
        limit_amount REAL NOT NULL CHECK(limit_amount >= 0),
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE UNIQUE INDEX idx_budgets_overall
      ON budgets(year_month) WHERE category_id IS NULL
    ''');
    await db.execute('''
      CREATE UNIQUE INDEX idx_budgets_category
      ON budgets(year_month, category_id) WHERE category_id IS NOT NULL
    ''');

    await db.execute('''
      CREATE TABLE savings_goals (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        year_month TEXT NOT NULL UNIQUE,
        target_amount REAL NOT NULL CHECK(target_amount >= 0),
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE monthly_reports (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        year_month TEXT NOT NULL UNIQUE,
        total_income REAL NOT NULL,
        total_expenses REAL NOT NULL,
        net_savings REAL NOT NULL,
        highest_category TEXT,
        highest_category_amount REAL NOT NULL DEFAULT 0,
        category_breakdown_json TEXT NOT NULL,
        daily_spending_json TEXT NOT NULL,
        prev_month_expenses REAL NOT NULL DEFAULT 0,
        prev_month_income REAL NOT NULL DEFAULT 0,
        generated_at TEXT NOT NULL,
        is_finalized INTEGER NOT NULL DEFAULT 1
      )
    ''');
  }

  static Future<void> seedDefaultCategories(DatabaseExecutor db) async {
    final now = DateTime.now().toIso8601String();
    for (final cat in DefaultCategories.all) {
      await db.insert(
        'categories',
        {
          'name': cat.name,
          'type': cat.type,
          'icon_code': cat.iconCode,
          'color_value': cat.colorValue,
          'is_default': 1,
          'created_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }
}
