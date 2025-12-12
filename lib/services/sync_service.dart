import 'package:cloud_firestore/cloud_firestore.dart';
import 'database_helper.dart';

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

  /* 
  Not: Geri Yükleme (Restore) mantığı şu an istenmedi ("Önce Dene" dendiği için
  ilk aşama yedeklemedir). İleride kullanıcı yeni cihaza geçtiğinde
  cloud -> local sync eklenebilir.
  */
}
