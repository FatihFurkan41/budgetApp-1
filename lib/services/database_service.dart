import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/item_model.dart';

class DatabaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Helper to get the current user's item collection
  CollectionReference<Map<String, dynamic>>? get _itemsCollection {
    final user = _auth.currentUser;
    if (user == null) {
      return null;
    }
    // Path: users/{uid}/items
    return _firestore.collection('users').doc(user.uid).collection('items');
  }

  // CREATE: Add a new item
  Future<void> addItem(ItemModel item) async {
    try {
      final collection = _itemsCollection;
      if (collection == null) throw Exception("User not logged in");

      // We can let Firestore generate the ID or use the one from the model if provided.
      // If the model has an empty ID, we'll let Firestore generate one.
      if (item.id.isEmpty) {
         await collection.add(item.toMap());
      } else {
         await collection.doc(item.id).set(item.toMap());
      }
    } catch (e) {
      print("Error adding item: $e");
      rethrow;
    }
  }

  // READ: Get items as a Stream (Real-time sync)
  Stream<List<ItemModel>> get itemStream {
    final collection = _itemsCollection;
    if (collection == null) {
      return Stream.value([]); // Return empty list if not logged in
    }

    // Firestore automatically handles offline persistence if enabled in main.dart
    return collection.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return ItemModel.fromMap(doc.data(), doc.id);
      }).toList();
    });
  }

  // UPDATE: Update an existing item
  Future<void> updateItem(ItemModel item) async {
    try {
      final collection = _itemsCollection;
      if (collection == null) throw Exception("User not logged in");

      await collection.doc(item.id).update(item.toMap());
    } catch (e) {
      print("Error updating item: $e");
      rethrow;
    }
  }

  // DELETE: Delete an item
  Future<void> deleteItem(String id) async {
    try {
      final collection = _itemsCollection;
      if (collection == null) throw Exception("User not logged in");

      await collection.doc(id).delete();
    } catch (e) {
      print("Error deleting item: $e");
      rethrow;
    }
  }
}
