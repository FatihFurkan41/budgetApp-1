class Category {
  final String id;
  final String name;
  final String icon; // Icon adı (örn: 'shopping_cart', 'restaurant')
  final int color; // Renk değeri (Color.value)
  final bool isExpense; // true ise gider kategorisi, false ise gelir kategorisi
  final int order; // Sıralama için
  final double budgetLimit; // Bütçe limiti (0 ise limit yok)

  Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.isExpense,
    this.order = 0,
    this.budgetLimit = 0,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'icon': icon,
      'color': color,
      'isExpense': isExpense ? 1 : 0,
      'categoryOrder': order,
      'budgetLimit': budgetLimit,
    };
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'],
      name: map['name'],
      icon: map['icon'],
      color: map['color'],
      isExpense: map['isExpense'] == 1,
      order: map['categoryOrder'] ?? 0,
      budgetLimit: (map['budgetLimit'] as num?)?.toDouble() ?? 0.0,
    );
  }
}
