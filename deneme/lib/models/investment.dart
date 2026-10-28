class Investment {
  final String id;
  final String name; // e.g. "Gram Altın", "Dolar"
  final String symbol; // e.g. "GA", "USD"
  final double amount; // quantity owned
  final double averageCost; // cost per item

  Investment({
    required this.id,
    required this.name,
    required this.symbol,
    required this.amount,
    required this.averageCost,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'symbol': symbol,
      'amount': amount,
      'averageCost': averageCost,
    };
  }

  factory Investment.fromMap(Map<String, dynamic> map) {
    return Investment(
      id: map['id'],
      name: map['name'],
      symbol: map['symbol'],
      amount: (map['amount'] as num).toDouble(),
      averageCost: (map['averageCost'] as num).toDouble(),
    );
  }
}
