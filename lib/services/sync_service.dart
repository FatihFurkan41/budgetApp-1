import 'dart:async'; // StreamSubscription için
import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import 'database_helper.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../models/subscription.dart';

class SyncService {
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
    final userDoc = _firestore.collection('users').doc(uid); // Missing definition restored

    final transactions = await DatabaseHelper.instance.getAllTransactions();
    final categories = await DatabaseHelper.instance.getAllCategories(); // Tüm kategorileri al
    final subscriptions = await DatabaseHelper.instance.getAllSubscriptions();

    // Listeleri birleştir
    final allDocs = [
      ...transactions.map((e) => {'path': 'transactions/${e.id}', 'data': e.toMap()}),
      ...categories.map((e) => {'path': 'categories/${e.id}', 'data': e.toMap()}),
      ...subscriptions.map((e) => {'path': 'subscriptions/${e.id}', 'data': e.toMap()}),
    ];

    // Batch limit (500) kontrolü ile yükle
    int batchSize = 500;
    for (int i = 0; i < allDocs.length; i += batchSize) {
      final batch = _firestore.batch();
      final end = (i + batchSize < allDocs.length) ? i + batchSize : allDocs.length;
      final chunk = allDocs.sublist(i, end);

      for (var item in chunk) {
        final docRef = userDoc.collection(item['path'].toString().split('/')[0]).doc(item['path'].toString().split('/')[1]);
        batch.set(docRef, item['data'] as Map<String, dynamic>);
      }

      // Son chunk ise timestamp güncelle
      if (end == allDocs.length) {
        batch.set(userDoc, {
        'last_backup': FieldValue.serverTimestamp(),
        'platform': 'android_ios_flutter',
        }, SetOptions(merge: true));
      }

      await batch.commit();
    }
  }

  // Buluttan verileri geri yükle (Restore)
  Future<void> restoreCloudToLocal(String uid) async {
    _isRestoring = true; // Yükleme sırasında backup tetikleme
    try {
      final userDoc = _firestore.collection('users').doc(uid);

    // 1. Transactions
    final txSnapshot = await userDoc.collection('transactions').get();
    for (var doc in txSnapshot.docs) {
      final tx = Transaction.fromMap(doc.data());
      await DatabaseHelper.instance.insertTransaction(tx);
    }

    // 2. Categories
    final catSnapshot = await userDoc.collection('categories').get();
    for (var doc in catSnapshot.docs) {
      final cat = Category.fromMap(doc.data());
      await DatabaseHelper.instance.insertCategory(cat);
    }

    // 3. Subscriptions
    final subSnapshot = await userDoc.collection('subscriptions').get();
    for (var doc in subSnapshot.docs) {
      final sub = Subscription.fromMap(doc.data());
      await DatabaseHelper.instance.insertSubscription(sub);
    }
    } finally {
      _isRestoring = false;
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
               final tx = Transaction.fromMap(change.doc.data()!);
               await DatabaseHelper.instance.insertTransaction(tx);
             } else if (change.type == DocumentChangeType.removed) {
               await DatabaseHelper.instance.deleteTransaction(change.doc.id);
             }
          }
        } finally {
          _isRestoring = false;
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
               final cat = Category.fromMap(change.doc.data()!);
               await DatabaseHelper.instance.insertCategory(cat);
             } else if (change.type == DocumentChangeType.removed) {
               await DatabaseHelper.instance.deleteCategory(change.doc.id);
             }
          }
        } finally {
          _isRestoring = false;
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
               final sub = Subscription.fromMap(change.doc.data()!);
               await DatabaseHelper.instance.insertSubscription(sub);
             } else if (change.type == DocumentChangeType.removed) {
               await DatabaseHelper.instance.deleteSubscription(change.doc.id);
             }
          }
        } finally {
          _isRestoring = false;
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
