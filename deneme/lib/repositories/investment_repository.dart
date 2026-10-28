import 'package:sqflite/sqflite.dart';
import '../models/investment.dart';
import '../services/database_helper.dart';

class InvestmentRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<void> insertInvestment(Investment investment) async {
    final db = await _dbHelper.database;
    await db.insert(
      'investments',
      investment.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _dbHelper.onDatabaseChanged?.call();
  }

  Future<List<Investment>> getAllInvestments() async {
    final db = await _dbHelper.database;
    final result = await db.query('investments', orderBy: 'name ASC');
    return result.map((json) => Investment.fromMap(json)).toList();
  }

  Future<void> updateInvestment(Investment investment) async {
    final db = await _dbHelper.database;
    await db.update(
      'investments',
      investment.toMap(),
      where: 'id = ?',
      whereArgs: [investment.id],
    );
    _dbHelper.onDatabaseChanged?.call();
  }

  Future<void> deleteInvestment(String id) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.insert(
        'deleted_items',
        {'id': id, 'collection': 'investments'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.delete('investments', where: 'id = ?', whereArgs: [id]);
    });
    _dbHelper.onDatabaseChanged?.call();
  }
}
