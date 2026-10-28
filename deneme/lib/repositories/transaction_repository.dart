import 'package:sqflite/sqflite.dart' hide Transaction;
import '../models/transaction.dart';
import '../services/database_helper.dart';

class TransactionRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<void> insertTransaction(Transaction transaction) async {
    final db = await _dbHelper.database;
    await db.insert(
      'transactions',
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _dbHelper.onDatabaseChanged?.call();
  }

  Future<List<Transaction>> getAllTransactions() async {
    final db = await _dbHelper.database;
    final result = await db.query('transactions', orderBy: 'date DESC');
    return result.map((json) => Transaction.fromMap(json)).toList();
  }

  Future<void> updateTransaction(Transaction transaction) async {
    final db = await _dbHelper.database;
    await db.update(
      'transactions',
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
    _dbHelper.onDatabaseChanged?.call();
  }

  Future<void> deleteTransaction(String id) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.insert(
        'deleted_items',
        {'id': id, 'collection': 'transactions'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.delete('transactions', where: 'id = ?', whereArgs: [id]);
    });
    _dbHelper.onDatabaseChanged?.call();
  }
}
