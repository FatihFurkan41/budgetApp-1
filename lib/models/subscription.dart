class Subscription {
  final String id;
  final String title;
  final double amount;
  final String categoryId;
  final DateTime startDate;
  final int frequency; // 0: Haftalık, 1: Aylık, 2: Yıllık
  final bool isExpense;
  final String? note; // Not alanı eklendi
  final bool isActive;

  Subscription({
    required this.id,
    required this.title,
    required this.amount,
    required this.categoryId,
    required this.startDate,
    required this.frequency,
    required this.isExpense,
    this.note,
    this.isActive = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'categoryId': categoryId,
      'startDate': startDate.toIso8601String(),
      'frequency': frequency,
      'isExpense': isExpense ? 1 : 0,
      'note': note,
      'isActive': isActive ? 1 : 0,
    };
  }

  factory Subscription.fromMap(Map<String, dynamic> map) {
    return Subscription(
      id: map['id'],
      title: map['title'],
      amount: (map['amount'] as num).toDouble(),
      categoryId: map['categoryId'],
      startDate: DateTime.tryParse(map['startDate'] ?? '') ?? DateTime.now(),
      frequency: map['frequency'],
      isExpense: map['isExpense'] == 1,
      note: map['note'],
      isActive: map['isActive'] == 1,
    );
  }
}
