class ItemModel {
  final String id;
  final String title;
  final String description;

  ItemModel({
    required this.id,
    required this.title,
    required this.description,
  });

  // Convert to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'description': description,
    };
  }

  // Create Object from Map (Firestore)
  factory ItemModel.fromMap(Map<String, dynamic> map, String documentId) {
    return ItemModel(
      id: documentId, // Use document ID as the ID
      title: map['title'] ?? '',
      description: map['description'] ?? '',
    );
  }
}
