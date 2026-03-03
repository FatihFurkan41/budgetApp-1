import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:path/path.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../models/subscription.dart';
import '../models/investment.dart';

class DatabaseHelper {
  // Singleton Pattern
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;
  
  // Veritabanı değişikliği dinleyicisi (Sync için)
  Function? onDatabaseChanged;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('butce.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path, 
      version: 12, // Version 12'ye yükseltildi (Yatırımlar eklendi)
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future _createDB(Database db, int version) async {
    const idType = 'TEXT PRIMARY KEY';
    const textType = 'TEXT NOT NULL';
    const boolType = 'INTEGER NOT NULL';
    const realType = 'REAL NOT NULL';

    await db.execute('''
      CREATE TABLE transactions ( 
        id $idType, 
        title $textType, 
        amount $realType, 
        date $textType,
        isExpense $boolType,
        categoryId $textType,
        note $textType,
        subscriptionId TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE categories ( 
        id $idType, 
        name $textType, 
        icon $textType,
        color $boolType,
        isExpense $boolType,
        categoryOrder INTEGER DEFAULT 0,
        budgetLimit REAL DEFAULT 0
      )
    ''');
    
    await db.execute('''
      CREATE TABLE subscriptions (
        id $idType,
        title $textType,
        amount $realType,
        categoryId $textType,
        startDate $textType,
        frequency INTEGER NOT NULL,
        isExpense $boolType,
        note $textType,
        isActive $boolType
      )
    ''');
    
    await db.execute('''
      CREATE TABLE investments (
        id $idType,
        name $textType,
        symbol $textType,
        amount $realType,
        averageCost $realType
      )
    ''');

    // SİLİNENLER TABLOSU (Sync için)
    await db.execute('''
      CREATE TABLE deleted_items (
        id $idType,
        collection $textType
      )
    ''');

    await _insertDefaultCategories(db);
  }

  Future _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      try {
        await db.execute('ALTER TABLE transactions ADD COLUMN categoryId TEXT');
      } catch (e) { }
      try {
        await db.execute('ALTER TABLE transactions ADD COLUMN note TEXT');
      } catch (e) { }
      try {
        await db.execute('''
          CREATE TABLE categories ( 
            id TEXT PRIMARY KEY, 
            name TEXT NOT NULL, 
            icon TEXT NOT NULL,
            color INTEGER NOT NULL,
            isExpense INTEGER NOT NULL
          )
        ''');
        await _insertDefaultCategories(db);
      } catch (e) { }
    }

    if (oldVersion < 5) {
       await db.execute('DROP TABLE IF EXISTS categories');
       await db.execute('''
        CREATE TABLE categories ( 
          id TEXT PRIMARY KEY, 
          name TEXT NOT NULL, 
          icon TEXT NOT NULL,
          color INTEGER NOT NULL,
          isExpense INTEGER NOT NULL
        )
      ''');
      await _insertDefaultCategories(db);
    }
    
    if (oldVersion < 6) {
      await db.delete('categories');
      await _insertDefaultCategories(db);
    }

    if (oldVersion < 7) {
      await db.execute('''
        CREATE TABLE subscriptions (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          amount REAL NOT NULL,
          categoryId TEXT NOT NULL,
          startDate TEXT NOT NULL,
          frequency INTEGER NOT NULL,
          isExpense INTEGER NOT NULL,
          isActive INTEGER NOT NULL
        )
      ''');

      try {
        await db.execute('ALTER TABLE transactions ADD COLUMN subscriptionId TEXT');
      } catch (e) { }
    }

    if (oldVersion < 8) {
      try {
        await db.execute('ALTER TABLE subscriptions ADD COLUMN note TEXT');
      } catch (e) { }
    }

    if (oldVersion < 9) {
      try {
        await db.execute('ALTER TABLE categories ADD COLUMN categoryOrder INTEGER DEFAULT 0');
      } catch (e) { }
    }

    if (oldVersion < 10) {
      try {
        await db.execute('ALTER TABLE categories ADD COLUMN budgetLimit REAL DEFAULT 0');
      } catch (e) { }
    }

    if (oldVersion < 11) {
      try {
        await db.execute('''
          CREATE TABLE deleted_items (
            id TEXT PRIMARY KEY,
            collection TEXT NOT NULL
          )
        ''');
      } catch (e) { }
    }
    
    if (oldVersion < 12) {
      try {
        await db.execute('''
          CREATE TABLE investments (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            symbol TEXT NOT NULL,
            amount REAL NOT NULL,
            averageCost REAL NOT NULL
          )
        ''');
      } catch (e) { }
    }
  }

  Future<void> _insertDefaultCategories(Database db) async {
    final defaultCategories = [
      // GİDER KATEGORİLERİ
      Category(id: 'cat_1', name: 'Yemek & Market', icon: 'local_grocery_store', color: 0xFFFF9800, isExpense: true, order: 0), 
      Category(id: 'cat_2', name: 'Kahve & Mekan', icon: 'local_cafe', color: 0xFF795548, isExpense: true, order: 1), 
      Category(id: 'cat_3', name: 'Ulaşım', icon: 'directions_bus', color: 0xFF2196F3, isExpense: true, order: 2), 
      Category(id: 'cat_4', name: 'Eğitim & Kırtasiye', icon: 'school', color: 0xFF3F51B5, isExpense: true, order: 3), 
      Category(id: 'cat_5', name: 'Fatura & Yurt', icon: 'receipt_long', color: 0xFFF44336, isExpense: true, order: 4), 
      Category(id: 'cat_6', name: 'Teknoloji & Oyun', icon: 'sports_esports', color: 0xFF673AB7, isExpense: true, order: 5), 
      Category(id: 'cat_7', name: 'Abonelikler', icon: 'subscriptions', color: 0xFF4CAF50, isExpense: true, order: 6), 
      Category(id: 'cat_8', name: 'Giyim & Bakım', icon: 'checkroom', color: 0xFFE91E63, isExpense: true, order: 7), 
      Category(id: 'cat_9', name: 'Diğer', icon: 'more_horiz', color: 0xFF9E9E9E, isExpense: true, order: 8), 

      // GELİR KATEGORİLERİ
      Category(id: 'inc_1', name: 'Harçlık', icon: 'savings', color: 0xFF4CAF50, isExpense: false, order: 0), 
      Category(id: 'inc_2', name: 'KYK Burs', icon: 'account_balance', color: 0xFF2196F3, isExpense: false, order: 1), 
      Category(id: 'inc_3', name: 'Maaş', icon: 'work', color: 0xFFFF9800, isExpense: false, order: 2), 
      Category(id: 'inc_4', name: 'Diğer', icon: 'more_horiz', color: 0xFF9E9E9E, isExpense: false, order: 3), 
    ];

    for (var category in defaultCategories) {
      await db.insert('categories', category.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    }
  }

  // TRANSACTIONS
  Future<void> insertTransaction(Transaction transaction) async {
    final db = await instance.database;
    await db.insert('transactions', transaction.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    onDatabaseChanged?.call(); // Trigger sync
  }

  Future<List<Transaction>> getAllTransactions() async {
    final db = await instance.database;
    final result = await db.query('transactions', orderBy: 'date DESC');
    return result.map((json) => Transaction.fromMap(json)).toList();
  }

  Future<void> updateTransaction(Transaction transaction) async {
    final db = await instance.database;
    await db.update('transactions', transaction.toMap(), where: 'id = ?', whereArgs: [transaction.id]);
    onDatabaseChanged?.call();
  }

  Future<void> deleteTransaction(String id) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      // Önce silinenler tablosuna kaydet
      await txn.insert('deleted_items', {
        'id': id,
        'collection': 'transactions'
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      // Sonra asıl tablodan sil
      await txn.delete('transactions', where: 'id = ?', whereArgs: [id]);
    });
    onDatabaseChanged?.call();
  }

  // CATEGORIES
  Future<void> insertCategory(Category category) async {
    final db = await instance.database;
    await db.insert('categories', category.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    onDatabaseChanged?.call();
  }

  Future<List<Category>> getAllCategories({bool? isExpense}) async {
    final db = await instance.database;
    List<Map<String, dynamic>> result;
    
    if (isExpense != null) {
      result = await db.query('categories', where: 'isExpense = ?', whereArgs: [isExpense ? 1 : 0], orderBy: 'categoryOrder ASC');
    } else {
      result = await db.query('categories', orderBy: 'categoryOrder ASC');
    }

    return result.map((json) => Category.fromMap(json)).toList();
  }

  Future<void> deleteCategory(String id) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      await txn.insert('deleted_items', {
        'id': id,
        'collection': 'categories'
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      await txn.delete('categories', where: 'id = ?', whereArgs: [id]);
    });
    onDatabaseChanged?.call();
  }

  Future<void> updateCategory(Category category) async {
    final db = await instance.database;
    await db.update('categories', category.toMap(), where: 'id = ?', whereArgs: [category.id]);
    onDatabaseChanged?.call();
  }

  Future<void> updateCategoriesOrder(List<Category> categories) async {
    final db = await instance.database;
    final batch = db.batch();

    for (var category in categories) {
       batch.update(
        'categories', 
        {'categoryOrder': category.order}, 
        where: 'id = ?', 
        whereArgs: [category.id]
      );
    }

    await batch.commit(noResult: true);
    onDatabaseChanged?.call();
  }

  // SUBSCRIPTIONS
  Future<void> insertSubscription(Subscription subscription) async {
    final db = await instance.database;
    await db.insert('subscriptions', subscription.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    onDatabaseChanged?.call();
  }

  Future<List<Subscription>> getAllSubscriptions({bool? isActive}) async {
    final db = await instance.database;
    String? whereClause;
    List<dynamic>? whereArgs;

    if (isActive != null) {
      whereClause = 'isActive = ?';
      whereArgs = [isActive ? 1 : 0];
    }

    final result = await db.query('subscriptions', where: whereClause, whereArgs: whereArgs);
    return result.map((json) => Subscription.fromMap(json)).toList();
  }

  Future<void> updateSubscription(Subscription subscription) async {
    final db = await instance.database;
    await db.update('subscriptions', subscription.toMap(), where: 'id = ?', whereArgs: [subscription.id]);
    onDatabaseChanged?.call();
  }

  Future<void> deleteSubscription(String id) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      await txn.insert('deleted_items', {
        'id': id,
        'collection': 'subscriptions'
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      
      await txn.delete('subscriptions', where: 'id = ?', whereArgs: [id]);
    });
    onDatabaseChanged?.call();
  }

  // INVESTMENTS
  Future<void> insertInvestment(Investment investment) async {
    final db = await instance.database;
    await db.insert('investments', investment.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
    onDatabaseChanged?.call();
  }

  Future<List<Investment>> getAllInvestments() async {
    final db = await instance.database;
    final result = await db.query('investments', orderBy: 'name ASC');
    return result.map((json) => Investment.fromMap(json)).toList();
  }

  Future<void> updateInvestment(Investment investment) async {
    final db = await instance.database;
    await db.update('investments', investment.toMap(), where: 'id = ?', whereArgs: [investment.id]);
    onDatabaseChanged?.call();
  }

  Future<void> deleteInvestment(String id) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      await txn.insert('deleted_items', {
        'id': id,
        'collection': 'investments'
      }, conflictAlgorithm: ConflictAlgorithm.replace);
      
      await txn.delete('investments', where: 'id = ?', whereArgs: [id]);
    });
    onDatabaseChanged?.call();
  }

  // DELETED ITEMS (SYNC HELPER)
  Future<List<Map<String, dynamic>>> getDeletedItems() async {
    final db = await instance.database;
    return await db.query('deleted_items');
  }

  Future<void> clearDeletedItems(List<String> ids) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      for (var id in ids) {
        await txn.delete('deleted_items', where: 'id = ?', whereArgs: [id]);
      }
    });
  }

  // UYGULAMA VERILERINI SIFIRLA (ÇIKIŞ YAPILDIĞINDA)
  Future<void> clearAllData() async {
    final db = await instance.database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('subscriptions');
      await txn.delete('investments');
      await txn.delete('deleted_items');
      await txn.delete('categories');
    });
    // Kategorileri tekrar oluştur
    await _insertDefaultCategories(db);
    onDatabaseChanged?.call();
  }
}
