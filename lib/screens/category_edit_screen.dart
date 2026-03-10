import 'package:flutter/material.dart';
import '../models/category.dart';
import '../repositories/category_repository.dart';
import 'add_category_screen.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class CategoryEditScreen extends ConsumerStatefulWidget {
  const CategoryEditScreen({super.key});

  @override
  ConsumerState<CategoryEditScreen> createState() => _CategoryEditScreenState();
}

class _CategoryEditScreenState extends ConsumerState<CategoryEditScreen> {
  bool _isExpense = true;
  List<Category> _categories = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCategories();
  }

  Future<void> _loadCategories() async {
    setState(() => _isLoading = true);
    final repo = CategoryRepository();
    final categories = await repo.getAllCategories(
      isExpense: _isExpense,
    );
    setState(() {
      _categories = categories;
      _isLoading = false;
    });
  }

  Future<void> _deleteCategory(Category category) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kategoriyi Sil'),
        content: Text('${category.name} kategorisini silmek istediğinize emin misiniz?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Sil', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      try {
        final repo = CategoryRepository();
        await repo.deleteCategory(category.id);
        if (mounted) {
          _loadCategories();
        }
      } catch (e) {
        // Handle error
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Kategori silinirken bir hata oluştu: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Kategori Düzenleme'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Column(
        children: [
          // Gelir/Gider Toggle
          Container(
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey[200],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _isExpense = true;
                      });
                      _loadCategories();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _isExpense ? Colors.green : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Gider',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _isExpense ? Colors.white : Colors.green,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _isExpense = false;
                      });
                      _loadCategories();
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: !_isExpense ? Colors.green : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'Gelir',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: !_isExpense ? Colors.white : Colors.green,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Kategori Ekle Butonu
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: InkWell(
              onTap: () async {
                await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AddCategoryScreen(
                      isExpense: _isExpense,
                    ),
                  ),
                );
                _loadCategories();
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.green),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.add, color: Colors.green),
                    SizedBox(width: 12),
                    Text(
                      'Kategori Ekle',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.green,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: 16),

          // Kategori Listesi
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _categories.isEmpty
                    ? const Center(
                        child: Text('Henüz kategori eklenmemiş'),
                      )
                : ReorderableListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: _categories.length,
                    onReorder: (int oldIndex, int newIndex) async {
                      setState(() {
                        if (oldIndex < newIndex) {
                          newIndex -= 1;
                        }
                        final Category item = _categories.removeAt(oldIndex);
                        _categories.insert(newIndex, item);
                      });

                      // Sıralamayı güncelle ve veritabanına kaydet
                      List<Category> updatedCategories = [];
                      for (int i = 0; i < _categories.length; i++) {
                        // Yeni sırayla yeni nesneler oluştur
                        updatedCategories.add(Category(
                          id: _categories[i].id,
                          name: _categories[i].name,
                          icon: _categories[i].icon,
                          color: _categories[i].color,
                          isExpense: _categories[i].isExpense,
                          order: i, // Yeni sıra
                        ));
                      }
                      
                      // Listeyi güncelle (UI)
                      setState(() {
                         _categories = updatedCategories;
                      });

                      // Veritabanına toplu güncelleme gönder
                      try {
                          final repo = CategoryRepository();
                          await repo.updateCategoriesOrder(updatedCategories);
                          
                          // Refresh provider
                      } catch (e) {
                        // Handle error
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Kategori sıralaması güncellenirken bir hata oluştu: $e')),
                        );
                      }
                    },
                    itemBuilder: (context, index) {
                      final category = _categories[index];
                      // Key zorunludur ReorderableListView için
                      return Card(
                        key: ValueKey(category.id),
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: Color(category.color).withOpacity(0.2),
                            child: Icon(
                              _getIconData(category.icon),
                              color: Color(category.color),
                            ),
                          ),
                          title: Text(category.name),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _deleteCategory(category),
                              ),
                              const Icon(Icons.drag_handle, color: Colors.grey), // Sürükleme ikonu
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  IconData _getIconData(String iconName) {
    switch (iconName) {
      case 'store':
        return Icons.store;
      case 'restaurant':
        return Icons.restaurant;
      case 'shopping_cart':
        return Icons.shopping_cart;
      case 'local_gas_station':
        return Icons.local_gas_station;
      case 'home':
        return Icons.home;
      case 'bolt':
        return Icons.bolt;
      case 'phone_android':
        return Icons.phone_android;
      case 'school':
        return Icons.school;
      case 'credit_card':
        return Icons.credit_card;
      case 'local_grocery_store':
        return Icons.local_grocery_store;
      case 'local_cafe':
        return Icons.local_cafe;
      case 'directions_bus':
        return Icons.directions_bus;
      case 'receipt_long':
        return Icons.receipt_long;
      case 'sports_esports':
        return Icons.sports_esports;
      case 'subscriptions':
        return Icons.subscriptions;
      case 'checkroom':
        return Icons.checkroom;
      case 'more_horiz':
        return Icons.more_horiz;
      case 'directions_car':
        return Icons.directions_car;
      case 'flight':
        return Icons.flight;
      case 'local_hospital':
        return Icons.local_hospital;
      case 'fitness_center':
        return Icons.fitness_center;
      case 'movie':
        return Icons.movie;
      case 'music_note':
        return Icons.music_note;
      case 'pets':
        return Icons.pets;
      case 'child_care':
        return Icons.child_care;
      case 'work':
        return Icons.work;
      case 'account_balance':
        return Icons.account_balance;
      case 'attach_money':
        return Icons.attach_money;
      case 'savings':
        return Icons.savings;
      case 'payments':
        return Icons.payments;
      case 'wallet':
        return Icons.wallet;
      default:
        return Icons.category;
    }
  }
}
