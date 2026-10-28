import 'dart:async'; // StreamSubscription için
import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'database_helper.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../models/subscription.dart';
import '../models/investment.dart';
import '../repositories/transaction_repository.dart';
import '../repositories/category_repository.dart';
import '../repositories/subscription_repository.dart';
import '../repositories/investment_repository.dart';
import 'package:flutter/foundation.dart' hide Category;

class SyncService {
  // Singleton Pattern
  static final SyncService _instance = SyncService._internal();
  factory SyncService() => _instance;
  SyncService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  // Sonsuz döngüyü önlemek için flag
  bool _isRestoring = false;
  
  // Realtime listener abonelikleri
  List<StreamSubscription> _subscriptions = [];

  // Tüm verileri buluta yedekle
  Future<void> backupLocalToCloud(String uid) async {
    // Eğer şu an buluttan veri çekiyorsak, yedekleme yapma (Loop'u kır)
    if (_isRestoring) return;

    // 1. Yerel verileri çek
    final userDoc = _firestore.collection('users').doc(uid); 

    final transactionRepository = TransactionRepository();
    final categoryRepository = CategoryRepository();
    final subscriptionRepository = SubscriptionRepository();
    final investmentRepository = InvestmentRepository();

    final transactions = await transactionRepository.getAllTransactions();
    final categories = await categoryRepository.getAllCategories(); // Tüm kategorileri al
    final subscriptions = await subscriptionRepository.getAllSubscriptions();
    final investments = await investmentRepository.getAllInvestments();
    
    // Silinmiş öğeleri çek
    final deletedItems = await DatabaseHelper.instance.getDeletedItems();

    // Listeleri birleştir
    final allDocs = [
      ...transactions.map((e) => {'path': 'transactions/${e.id}', 'data': e.toMap(), 'type': 'set'}),
      ...categories.map((e) => {'path': 'categories/${e.id}', 'data': e.toMap(), 'type': 'set'}),
      ...subscriptions.map((e) => {'path': 'subscriptions/${e.id}', 'data': e.toMap(), 'type': 'set'}),
      ...investments.map((e) => {'path': 'investments/${e.id}', 'data': e.toMap(), 'type': 'set'}),
      ...deletedItems.map((e) => {'path': '${e['collection']}/${e['id']}', 'data': null, 'type': 'delete'}),
    ];

    // Batch limit (500) kontrolü ile yükle
    int batchSize = 500;
    for (int i = 0; i < allDocs.length; i += batchSize) {
      final batch = _firestore.batch();
      final end = (i + batchSize < allDocs.length) ? i + batchSize : allDocs.length;
      final chunk = allDocs.sublist(i, end);

      final processedDeletedIds = <String>[];

      for (var item in chunk) {
        final collectionName = item['path'].toString().split('/')[0];
        final docId = item['path'].toString().split('/')[1];
        final docRef = userDoc.collection(collectionName).doc(docId);
        
        if (item['type'] == 'delete') {
          batch.delete(docRef);
          processedDeletedIds.add(docId);
        } else {
          batch.set(docRef, item['data'] as Map<String, dynamic>);
        }
      }

      // Son chunk ise timestamp güncelle (Ayrıca opening balance ekle)
      if (end == allDocs.length) {
        const storage = FlutterSecureStorage();
        final balanceStr = await storage.read(key: 'opening_balance');
        final openingBalance = balanceStr != null ? double.parse(balanceStr) : 0.0;

        batch.set(userDoc, {
          'last_backup': FieldValue.serverTimestamp(),
          'platform': 'android_ios_flutter',
          'opening_balance': openingBalance,
        }, SetOptions(merge: true));
      }

      await batch.commit();

      // Batch başarılı olursa silinenler listesinden çıkar
      if (processedDeletedIds.isNotEmpty) {
        await DatabaseHelper.instance.clearDeletedItems(processedDeletedIds);
      }
    }
  }

  // Buluttan verileri geri yükle (Restore)
  Future<void> restoreCloudToLocal(String uid) async {
    _isRestoring = true; // Yükleme sırasında backup tetikleme
    try {
      final userDoc = _firestore.collection('users').doc(uid);
      final userDocSnapshot = await userDoc.get();

      if (userDocSnapshot.exists) {
        final data = userDocSnapshot.data() as Map<String, dynamic>;
        if (data.containsKey('opening_balance')) {
          const storage = FlutterSecureStorage();
          await storage.write(key: 'opening_balance', value: data['opening_balance'].toString());
        }
      }

    // 1. Transactions
    final txSnapshot = await userDoc.collection('transactions').get();
    final transactionRepository = TransactionRepository();
    for (var doc in txSnapshot.docs) {
      final tx = Transaction.fromMap(doc.data());
      await transactionRepository.insertTransaction(tx);
    }

    // 2. Categories
    final catSnapshot = await userDoc.collection('categories').get();
    final categoryRepository = CategoryRepository();
    for (var doc in catSnapshot.docs) {
      final cat = Category.fromMap(doc.data());
      await categoryRepository.insertCategory(cat);
    }

    // 3. Subscriptions
    final subSnapshot = await userDoc.collection('subscriptions').get();
    final subscriptionRepository = SubscriptionRepository();
    for (var doc in subSnapshot.docs) {
      final sub = Subscription.fromMap(doc.data());
      await subscriptionRepository.insertSubscription(sub);
    }

    // 4. Investments
    final invSnapshot = await userDoc.collection('investments').get();
    final investmentRepository = InvestmentRepository();
    for (var doc in invSnapshot.docs) {
      final inv = Investment.fromMap(doc.data());
      await investmentRepository.insertInvestment(inv);
    }
    } finally {
      _isRestoring = false;
      // UI'i guncellemeye zorla
      DatabaseHelper.instance.syncUpdateStreamController.add(null);
    }
  }


  // --- REAL-TIME SYNC ---

  // Bulutu dinlemeye başla
  void startListeningWith(String uid) {
    stopListening(); // Varsa eskileri kapat

    final userDoc = _firestore.collection('users').doc(uid);

    // 1. Transactions Listener
    _subscriptions.add(
      userDoc.collection('transactions').snapshots().listen((snapshot) async {
        // Yerel değişim değilse (yani sunucudan geldiyse)
        // Ancak Firestore local writes için de tetiklenir (hasPendingWrites).
        // Bizim durumumuzda: Biz yazınca da tetiklenir.
        // Ama biz yazınca zaten veritabanında var. "changes" ile farkı bulabiliriz.
        // Basit yöntem: Gelen veriyi her türlü yaz, ama _isRestoring flag'ini aç
        // ki bu yazma işlemi tekrar Cloud'a yedekleme tetiklemesin.
        
        // Metadata: hasPendingWrites true ise, bu değişiklik bizim tarafımızdan yapıldı, ignore et.
        if (snapshot.metadata.hasPendingWrites) return;

        _isRestoring = true;
        try {
          for (var change in snapshot.docChanges) {
             if (change.type == DocumentChangeType.added || change.type == DocumentChangeType.modified) {
            try {
               final tx = Transaction.fromMap(change.doc.data() as Map<String, dynamic>);
               final repo = TransactionRepository();
               await repo.insertTransaction(tx);
            } catch (e) {
              debugPrint("Transaction parse error: $e");
            }
          } else if (change.type == DocumentChangeType.removed) {
             try {
               final repo = TransactionRepository();
               await repo.deleteTransaction(change.doc.id);
             } catch (e) {
               debugPrint("Transaction delete error: $e");
             }
          }
          }
        } finally {
          _isRestoring = false;
          if (snapshot.docChanges.isNotEmpty) {
            DatabaseHelper.instance.syncUpdateStreamController.add(null);
          }
        }
      })
    );

    // 2. Categories Listener
    _subscriptions.add(
      userDoc.collection('categories').snapshots().listen((snapshot) async {
        if (snapshot.metadata.hasPendingWrites) return;

        _isRestoring = true;
        try {
          for (var change in snapshot.docChanges) {
             if (change.type == DocumentChangeType.added || change.type == DocumentChangeType.modified) {
             try {
               final cat = Category.fromMap(change.doc.data() as Map<String, dynamic>);
               final repo = CategoryRepository();
               await repo.insertCategory(cat);
             } catch (e) {
               debugPrint("Category parse error: $e");
             }
          } else if (change.type == DocumentChangeType.removed) {
             try {
               final repo = CategoryRepository();
               await repo.deleteCategory(change.doc.id);
             } catch (e) {
               debugPrint("Category delete error: $e");
             }
          }
          }
        } finally {
          _isRestoring = false;
          if (snapshot.docChanges.isNotEmpty) {
            DatabaseHelper.instance.syncUpdateStreamController.add(null);
          }
        }
      })
    );

    // 3. Subscriptions Listener
    _subscriptions.add(
      userDoc.collection('subscriptions').snapshots().listen((snapshot) async {
        if (snapshot.metadata.hasPendingWrites) return;

        _isRestoring = true;
        try {
          for (var change in snapshot.docChanges) {
             if (change.type == DocumentChangeType.added || change.type == DocumentChangeType.modified) {
             try {
               final sub = Subscription.fromMap(change.doc.data() as Map<String, dynamic>);
               final repo = SubscriptionRepository();
               await repo.insertSubscription(sub);
             } catch (e) {
               debugPrint("Subscription parse error: $e");
             }
          } else if (change.type == DocumentChangeType.removed) {
             try {
               final repo = SubscriptionRepository();
               await repo.deleteSubscription(change.doc.id);
             } catch (e) {
               debugPrint("Subscription delete error: $e");
             }
          }
          }
        } finally {
          _isRestoring = false;
          if (snapshot.docChanges.isNotEmpty) {
            DatabaseHelper.instance.syncUpdateStreamController.add(null);
          }
        }
      })
    );
    // 4. Investments Listener
    _subscriptions.add(
      userDoc.collection('investments').snapshots().listen((snapshot) async {
        if (snapshot.metadata.hasPendingWrites) return;

        _isRestoring = true;
        try {
          for (var change in snapshot.docChanges) {
             if (change.type == DocumentChangeType.added || change.type == DocumentChangeType.modified) {
             try {
               final inv = Investment.fromMap(change.doc.data() as Map<String, dynamic>);
               final repo = InvestmentRepository();
               await repo.insertInvestment(inv);
             } catch (e) {
               debugPrint("Investment parse error: $e");
             }
          } else if (change.type == DocumentChangeType.removed) {
             try {
               final repo = InvestmentRepository();
               await repo.deleteInvestment(change.doc.id);
             } catch (e) {
               debugPrint("Investment delete error: $e");
             }
          }
          }
        } finally {
          _isRestoring = false;
          if (snapshot.docChanges.isNotEmpty) {
            DatabaseHelper.instance.syncUpdateStreamController.add(null);
          }
        }
      })
    );
  }

  // Dinlemeyi durdur (Logout olunca)
  void stopListening() {
    for (var sub in _subscriptions) {
      sub.cancel();
    }
    _subscriptions.clear();
  }
}
