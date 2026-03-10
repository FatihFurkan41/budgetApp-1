import 'package:sqflite/sqflite.dart';
import '../models/subscription.dart';
import '../services/database_helper.dart';

class SubscriptionRepository {
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  Future<void> insertSubscription(Subscription subscription) async {
    final db = await _dbHelper.database;
    await db.insert(
      'subscriptions',
      subscription.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
    _dbHelper.onDatabaseChanged?.call();
  }

  Future<List<Subscription>> getAllSubscriptions({bool? isActive}) async {
    final db = await _dbHelper.database;
    String? whereClause;
    List<dynamic>? whereArgs;

    if (isActive != null) {
      whereClause = 'isActive = ?';
      whereArgs = [isActive ? 1 : 0];
    }

    final result = await db.query(
      'subscriptions',
      where: whereClause,
      whereArgs: whereArgs,
    );
    return result.map((json) => Subscription.fromMap(json)).toList();
  }

  Future<void> updateSubscription(Subscription subscription) async {
    final db = await _dbHelper.database;
    await db.update(
      'subscriptions',
      subscription.toMap(),
      where: 'id = ?',
      whereArgs: [subscription.id],
    );
    _dbHelper.onDatabaseChanged?.call();
  }

  Future<void> deleteSubscription(String id) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.insert(
        'deleted_items',
        {'id': id, 'collection': 'subscriptions'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.delete('subscriptions', where: 'id = ?', whereArgs: [id]);
    });
    _dbHelper.onDatabaseChanged?.call();
  }
}
