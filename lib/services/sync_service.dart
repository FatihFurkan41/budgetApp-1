import 'package:cloud_firestore/cloud_firestore.dart' hide Transaction;
import 'database_helper.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../models/subscription.dart';

class SyncService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Tüm verileri buluta yedekle
  Future<void> backupLocalToCloud(String uid) async {
    // 1. Yerel verileri çek
    final transactions = await DatabaseHelper.instance.getAllTransactions();
    final categories = await DatabaseHelper.instance.getAllCategories(); // Tüm kategorileri al
    final subscriptions = await DatabaseHelper.instance.getAllSubscriptions();

    final WriteBatch batch = _firestore.batch();
    final userDoc = _firestore.collection('users').doc(uid);

    // 2. Transactions
    for (var tx in transactions) {
      final docRef = userDoc.collection('transactions').doc(tx.id);
      batch.set(docRef, tx.toMap());
    }

    // 3. Categories
    for (var cat in categories) {
      final docRef = userDoc.collection('categories').doc(cat.id);
      batch.set(docRef, cat.toMap());
    }

    // 4. Subscriptions
    for (var sub in subscriptions) {
      final docRef = userDoc.collection('subscriptions').doc(sub.id);
      batch.set(docRef, sub.toMap());
    }
    
    // Son Yedekleme Tarihini Kaydet
    batch.set(userDoc, {
      'last_backup': FieldValue.serverTimestamp(),
      'platform': 'android_ios_flutter',
    }, SetOptions(merge: true));

    // 5. Commit
    await batch.commit();
  }

  // Buluttan verileri geri yükle (Restore)
  Future<void> restoreCloudToLocal(String uid) async {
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
  }
}
