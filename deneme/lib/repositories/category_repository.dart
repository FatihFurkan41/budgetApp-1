import 'package:sqflite/sqflite.dart';
import '../models/category.dart';
import '../services/database_helper.dart';

class CategoryRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<void> insertCategory(Category category) async {
    final db = await _dbHelper.database;
    await db.insert(
      'categories',
      category.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _dbHelper.onDatabaseChanged?.call();
  }

  Future<List<Category>> getAllCategories({bool? isExpense}) async {
    final db = await _dbHelper.database;
    List<Map<String, dynamic>> result;
    
    if (isExpense != null) {
      result = await db.query(
        'categories',
        where: 'isExpense = ?',
        whereArgs: [isExpense ? 1 : 0],
        orderBy: 'categoryOrder ASC',
      );
    } else {
      result = await db.query('categories', orderBy: 'categoryOrder ASC');
    }

    return result.map((json) => Category.fromMap(json)).toList();
  }

  Future<void> updateCategory(Category category) async {
    final db = await _dbHelper.database;
    await db.update(
      'categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
    _dbHelper.onDatabaseChanged?.call();
  }

  Future<void> updateCategoriesOrder(List<Category> categories) async {
    final db = await _dbHelper.database;
    final batch = db.batch();

    for (var category in categories) {
      batch.update(
        'categories', 
        {'categoryOrder': category.order}, 
        where: 'id = ?', 
        whereArgs: [category.id],
      );
    }

    await batch.commit(noResult: true);
    _dbHelper.onDatabaseChanged?.call();
  }

  Future<void> deleteCategory(String id) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.insert(
        'deleted_items',
        {'id': id, 'collection': 'categories'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.delete('categories', where: 'id = ?', whereArgs: [id]);
    });
    _dbHelper.onDatabaseChanged?.call();
  }
}
