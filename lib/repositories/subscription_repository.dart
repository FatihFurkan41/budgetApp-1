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
    final now = DateTime.now().toIso8601String();
    
    await db.transaction((txn) async {
      // 1. Aboneliği siliyoruz (Sync için deleted_items'a ekle)
      await txn.insert(
        'deleted_items',
        {'id': id, 'collection': 'subscriptions'},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      await txn.delete('subscriptions', where: 'id = ?', whereArgs: [id]);

      // 2. Bu aboneliğe bağlı GELECEK tarihli işlemleri bulup siliyoruz
      final futureTx = await txn.query(
        'transactions',
        where: 'subscriptionId = ? AND date > ?',
        whereArgs: [id, now],
      );

      for (var tx in futureTx) {
        final txId = tx['id'] as String;
        // Her silinen işlem için sync kaydı oluştur
        await txn.insert(
          'deleted_items',
          {'id': txId, 'collection': 'transactions'},
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }

      await txn.delete(
        'transactions',
        where: 'subscriptionId = ? AND date > ?',
        whereArgs: [id, now],
      );
    });
    _dbHelper.onDatabaseChanged?.call();
  }
}
