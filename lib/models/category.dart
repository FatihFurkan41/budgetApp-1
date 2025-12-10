class Category {
  final String id;
  final String name;
  final String icon; // Icon adı (örn: 'shopping_cart', 'restaurant')
  final int color; // Renk değeri (Color.value)
  final bool isExpense; // true ise gider kategorisi, false ise gelir kategorisi

  Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.isExpense,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'icon': icon,
      'color': color,
      'isExpense': isExpense ? 1 : 0,
    };
  }

  factory Category.fromMap(Map<String, dynamic> map) {
    return Category(
      id: map['id'],
      name: map['name'],
      icon: map['icon'],
      color: map['color'],
      isExpense: map['isExpense'] == 1,
    );
  }
}
