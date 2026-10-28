import 'dart:async';
import 'package:flutter/foundation.dart' hide Category;
import 'package:sqflite_sqlcipher/sqflite.dart' hide Transaction;
import 'package:path/path.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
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

  // UI'ı yenilemek için StreamController (Riverpod dinleyecek)
  final StreamController<void> syncUpdateStreamController = StreamController<void>.broadcast();
  Stream<void> get syncUpdateStream => syncUpdateStreamController.stream;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('butce.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    // SQLCipher için şifreleme anahtarını al veya oluştur
    final key = await _getDatabaseKey();

    try {
      return await openDatabase(
        path, 
        version: 12, // Version 12'ye yükseltildi (Yatırımlar eklendi)
        password: key, // Veritabanını şifrele
        onCreate: _createDB,
        onUpgrade: _upgradeDB,
      );
    } catch (e) {
      debugPrint("Veritabanı açma hatası (Şifreleme uyumsuzluğu olabilir): $e");
      
      // Eğer şifreli bir veritabanı açılmaya çalışırken hata alınıyorsa, 
      // eski (şifresiz) dosya kalmış olabilir. Bu durumda dosyayı siliyoruz.
      // Not: Veriler Firebase'den tekrar çekileceği için veri kaybı riskini göze alıyoruz.
      try {
        final file = File(path);
        if (await file.exists()) {
          debugPrint("Eski (şifresiz) veritabanı dosyası tespit edildi, siliniyor...");
          await file.delete();
          
          // Silme sonrası tekrar açmayı dene
          return await openDatabase(
            path, 
            version: 12,
            password: key,
            onCreate: _createDB,
            onUpgrade: _upgradeDB,
          );
        }
      } catch (deleteError) {
        debugPrint("Veritabanı dosyası silinirken hata oluştu: $deleteError");
      }
      rethrow;
    }
  }

  // Güvenli anahtar yönetimi
  Future<String> _getDatabaseKey() async {
    const storage = FlutterSecureStorage();
    const keyName = 'db_encryption_key';
    
    // Güvenli depodan anahtarı oku
    String? existingKey = await storage.read(key: keyName);
    
    if (existingKey == null) {
      // Eğer yoksa, yeni ve güçlü bir rastgele anahtar oluştur
      final randomStr = DateTime.now().millisecondsSinceEpoch.toString() + "budget_secret_key_salt";
      final bytes = utf8.encode(randomStr);
      final hash = sha256.convert(bytes);
      existingKey = hash.toString();
      
      // Güvenli depoya kaydet
      await storage.write(key: keyName, value: existingKey);
    }
    
    return existingKey;
  }

  // Windows/Linux için FFI kullanılıyorsa, sqlcipher FFI desteklemez
  // Kodu sadece mobil (Android/iOS) veya desteklenen platformlarda kullanmak için ayarladık.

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
    syncUpdateStreamController.add(null);
  }
}
