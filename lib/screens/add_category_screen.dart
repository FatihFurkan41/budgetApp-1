import 'package:flutter/material.dart';
import '../models/category.dart';
import '../repositories/category_repository.dart';
import 'package:uuid/uuid.dart';

class AddCategoryScreen extends StatefulWidget {
  final bool isExpense;

  const AddCategoryScreen({
    super.key,
    required this.isExpense,
  });

  @override
  State<AddCategoryScreen> createState() => _AddCategoryScreenState();
}

class _AddCategoryScreenState extends State<AddCategoryScreen> {
  final _nameController = TextEditingController();
  String _selectedIcon = 'category';
  int _selectedColor = 0xFF4CAF50; // Varsayılan yeşil
  final _searchController = TextEditingController();

  final List<Map<String, dynamic>> _availableIcons = [
    {'name': 'store', 'icon': Icons.store},
    {'name': 'restaurant', 'icon': Icons.restaurant},
    {'name': 'shopping_cart', 'icon': Icons.shopping_cart},
    {'name': 'local_gas_station', 'icon': Icons.local_gas_station},
    {'name': 'home', 'icon': Icons.home},
    {'name': 'bolt', 'icon': Icons.bolt},
    {'name': 'phone_android', 'icon': Icons.phone_android},
    {'name': 'school', 'icon': Icons.school},
    {'name': 'credit_card', 'icon': Icons.credit_card},
    {'name': 'directions_car', 'icon': Icons.directions_car},
    {'name': 'flight', 'icon': Icons.flight},
    {'name': 'local_hospital', 'icon': Icons.local_hospital},
    {'name': 'fitness_center', 'icon': Icons.fitness_center},
    {'name': 'movie', 'icon': Icons.movie},
    {'name': 'music_note', 'icon': Icons.music_note},
    {'name': 'sports_esports', 'icon': Icons.sports_esports},
    {'name': 'pets', 'icon': Icons.pets},
    {'name': 'child_care', 'icon': Icons.child_care},
    {'name': 'work', 'icon': Icons.work},
    {'name': 'account_balance', 'icon': Icons.account_balance},
    {'name': 'attach_money', 'icon': Icons.attach_money},
    {'name': 'savings', 'icon': Icons.savings},
    {'name': 'payments', 'icon': Icons.payments},
    {'name': 'wallet', 'icon': Icons.wallet},
  ];

  final List<int> _availableColors = [
    0xFF000000, // Siyah
    0xFF757575, // Gri
    0xFF795548, // Kahverengi
    0xFF9C27B0, // Mor
    0xFF673AB7, // Koyu Mor
    0xFF3F51B5, // İndigo
    0xFF2196F3, // Mavi
    0xFF03A9F4, // Açık Mavi
    0xFF00BCD4, // Cyan
    0xFF009688, // Teal
    0xFF4CAF50, // Yeşil
    0xFF8BC34A, // Açık Yeşil
    0xFFFFEB3B, // Sarı
    0xFFFFC107, // Amber
    0xFFFF9800, // Turuncu
    0xFFFF5722, // Derin Turuncu
    0xFFE91E63, // Pembe
    0xFFF44336, // Kırmızı
  ];

  List<Map<String, dynamic>> get _filteredIcons {
    if (_searchController.text.isEmpty) {
      return _availableIcons;
    }
    return _availableIcons.where((icon) {
      return icon['name'].toString().toLowerCase().contains(
            _searchController.text.toLowerCase(),
          );
    }).toList();
  }

  Future<void> _saveCategory() async {
    if (_nameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen kategori adı giriniz')),
      );
      return;
    }

    final category = Category(
      id: const Uuid().v4(),
      name: _nameController.text.trim(),
      icon: _selectedIcon,
      color: _selectedColor,
      isExpense: widget.isExpense,
    );

    final repo = CategoryRepository();
    await repo.insertCategory(category);
    
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kategori Ekle'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // İsim Alanı
            const Text(
              'Adı',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _nameController,
              decoration: InputDecoration(
                hintText: 'Kategori adını girin',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // İkon Seçimi
            const Text(
              'Simge',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Ara',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 5,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1,
              ),
              itemCount: _filteredIcons.length,
              itemBuilder: (context, index) {
                final iconData = _filteredIcons[index];
                final isSelected = _selectedIcon == iconData['name'];

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedIcon = iconData['name'] as String;
                    });
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: isSelected ? Colors.green : Colors.grey[300]!,
                        width: isSelected ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      color: isSelected
                          ? Colors.green.withOpacity(0.1)
                          : Colors.white,
                    ),
                    child: Icon(
                      iconData['icon'] as IconData,
                      color: isSelected ? Colors.green : Colors.grey[600],
                    ),
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            // Renk Seçimi
            const Text(
              'Renk',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 9,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1,
              ),
              itemCount: _availableColors.length,
              itemBuilder: (context, index) {
                final color = _availableColors[index];
                final isSelected = _selectedColor == color;

                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedColor = color;
                    });
                  },
                  child: Container(
                    decoration: BoxDecoration(
                      color: Color(color),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? Colors.black : Colors.transparent,
                        width: isSelected ? 3 : 0,
                      ),
                    ),
                    child: isSelected
                        ? const Icon(Icons.check, color: Colors.white, size: 20)
                        : null,
                  ),
                );
              },
            ),

            const SizedBox(height: 32),

            // Kaydet Butonu
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _saveCategory,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Kategoriyi Kaydet',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
