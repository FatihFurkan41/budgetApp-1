class Transaction {
  final String id;
  final String title;    // Örn: "Yemekhane", "Otobüs"
  final double amount;   // Örn: 50.0
  final DateTime date;   // İşlem tarihi
  final bool isExpense;  // true ise gider, false ise gelir
  final String? categoryId; // Kategori ID'si
  final String? note; // Not
  final String? subscriptionId; // Abonelik ID'si (Varsa)

  Transaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.isExpense,
    this.categoryId,
    this.note,
    this.subscriptionId,
  });

  // Veritabanına kaydederken Map'e çevirmemiz gerekecek
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'amount': amount,
      'date': date.toIso8601String(),
      'isExpense': isExpense ? 1 : 0, // SQL boolean sevmez, 1-0 kullanırız
      'categoryId': categoryId,
      'note': note,
      'subscriptionId': subscriptionId,
    };
  }

  // Veritabanından okurken tekrar Nesneye çevirmemiz gerekecek
  factory Transaction.fromMap(Map<String, dynamic> map) {
    return Transaction(
      id: map['id'],
      title: map['title'],
      amount: (map['amount'] as num).toDouble(),
      date: DateTime.tryParse(map['date'] ?? '') ?? DateTime.now(),
      isExpense: map['isExpense'] == 1,
      categoryId: map['categoryId'],
      note: map['note'],
      subscriptionId: map['subscriptionId'],
    );
  }
}