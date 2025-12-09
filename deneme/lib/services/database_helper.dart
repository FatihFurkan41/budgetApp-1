import 'package:sqflite/sqflite.dart' hide Transaction ;
import 'package:path/path.dart';
import '../models/transaction.dart';

class DatabaseHelper {
  // Singleton Pattern: Bu sınıftan sadece bir tane nesne üretilmesini sağlar.
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  // Veritabanı bağlantısını getir, yoksa oluştur.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('butce.db');
    return _database!;
  }

  // Veritabanı dosyasını oluşturma ve tabloyu kurma
  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path, 
      version: 1, 
      onCreate: _createDB,
    );
  }

  // Tablo oluşturma SQL sorgusu
  Future _createDB(Database db, int version) async {
    // Boolean türü SQLite'da yok, o yüzden INTEGER (0 veya 1) kullanıyoruz.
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
        isExpense $boolType
      )
    ''');
  }

  // EKLEME (CREATE)
  Future<void> insertTransaction(Transaction transaction) async {
    final db = await instance.database;
    // Modeldeki toMap() fonksiyonunu burada kullanıyoruz
    await db.insert(
      'transactions',
      transaction.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace, // Aynı ID varsa üzerine yaz
    );
  }

  // LİSTELEME (READ)
  Future<List<Transaction>> getAllTransactions() async {
    final db = await instance.database;
    
    // Tarihe göre sıralı getir (En yeni en üstte)
    final result = await db.query('transactions', orderBy: 'date DESC');

    // Gelen Map listesini Transaction objesi listesine çevir
    return result.map((json) => Transaction.fromMap(json)).toList();
  }

  // SİLME (DELETE)
  Future<void> deleteTransaction(String id) async {
    final db = await instance.database;
    await db.delete(
      'transactions',
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}