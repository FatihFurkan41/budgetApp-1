import 'package:flutter/material.dart';
import '../models/item_model.dart';
import '../services/database_service.dart';

class FirestoreExampleWidget extends StatelessWidget {
  final DatabaseService _databaseService = DatabaseService();

  FirestoreExampleWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Firestore Backup & Sync")),
      body: Column(
        children: [
          // Input area (simplified for demo)
          ElevatedButton(
            onPressed: () {
              // Create a dummy item
              final newItem = ItemModel(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                title: "New Item",
                description: "Created at ${DateTime.now()}",
              );
              _databaseService.addItem(newItem);
            },
            child: const Text("Add Dummy Item"),
          ),
          
          Expanded(
            child: StreamBuilder<List<ItemModel>>(
              stream: _databaseService.itemStream,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final items = snapshot.data ?? [];

                if (items.isEmpty) {
                  return const Center(child: Text("No items found."));
                }

                return ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return ListTile(
                      title: Text(item.title),
                      subtitle: Text(item.description),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            icon: const Icon(Icons.edit),
                            onPressed: () {
                              // Update item
                              final updatedItem = ItemModel(
                                id: item.id,
                                title: "${item.title} (Updated)",
                                description: item.description,
                              );
                              _databaseService.updateItem(updatedItem);
                            },
                          ),
                          IconButton(
                            icon: const Icon(Icons.delete),
                            onPressed: () {
                              _databaseService.deleteItem(item.id);
                            },
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
