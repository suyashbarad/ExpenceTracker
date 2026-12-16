import 'package:sqflite/sqflite.dart';

import '../db/database_helper.dart';
import '../models/category_model.dart';

class CategoryRepository {
  final DatabaseHelper _dbHelper;

  CategoryRepository([DatabaseHelper? dbHelper])
      : _dbHelper = dbHelper ?? DatabaseHelper.instance;

  Future<List<CategoryModel>> getAll({String? type}) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'categories',
      where: type != null ? 'type = ?' : null,
      whereArgs: type != null ? [type] : null,
      orderBy: 'is_default DESC, name ASC',
    );
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<CategoryModel?> getById(int id) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return CategoryModel.fromMap(rows.first);
  }

  Future<int> insert(CategoryModel category) async {
    final db = await _dbHelper.database;
    final existing = await db.query(
      'categories',
      where: 'LOWER(name) = LOWER(?) AND type = ?',
      whereArgs: [category.name.trim(), category.type],
      limit: 1,
    );
    if (existing.isNotEmpty) {
      throw ArgumentError(
        'Category "${category.name.trim()}" already exists for ${category.type}.',
      );
    }
    return db.insert(
      'categories',
      category.copyWith(name: category.name.trim()).toMap(),
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<void> update(CategoryModel category) async {
    if (category.id == null) {
      throw ArgumentError('Cannot update a category without an id.');
    }
    final db = await _dbHelper.database;
    final trimmedName = category.name.trim();
    await db.transaction((txn) async {
      await txn.update(
        'categories',
        category.copyWith(name: trimmedName).toMap(),
        where: 'id = ?',
        whereArgs: [category.id],
      );
      await txn.update(
        'transactions',
        {'category_name': trimmedName},
        where: 'category_id = ?',
        whereArgs: [category.id],
      );
    });
  }

  Future<void> delete(int id) async {
    final db = await _dbHelper.database;
    final rows = await db.query(
      'categories',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return;
    final cat = CategoryModel.fromMap(rows.first);
    if (cat.isDefault) {
      throw StateError('Default categories cannot be deleted.');
    }
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }
}
