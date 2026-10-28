import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/category.dart';
import '../services/database_helper.dart';
import '../repositories/category_repository.dart';

final categoryRepository = CategoryRepository();

final categoryProvider =
    AsyncNotifierProvider<CategoryNotifier, List<Category>>(
        CategoryNotifier.new);

class CategoryNotifier extends AsyncNotifier<List<Category>> {
  @override
  Future<List<Category>> build() async {
    final sub = DatabaseHelper.instance.syncUpdateStream.listen((_) {
      ref.invalidateSelf();
    });
    ref.onDispose(() => sub.cancel());

    return categoryRepository.getAllCategories();
  }

  Future<void> addCategory(Category category) async {
    await categoryRepository.insertCategory(category);
    ref.invalidateSelf();
  }

  Future<void> updateCategory(Category category) async {
    await categoryRepository.updateCategory(category);
    ref.invalidateSelf();
  }

  Future<void> deleteCategory(String id) async {
    await categoryRepository.deleteCategory(id);
    ref.invalidateSelf();
  }
}

// Helpers for specific categories
final expenseCategoriesProvider = Provider<List<Category>>((ref) {
  final categoriesAsync = ref.watch(categoryProvider);
  return categoriesAsync.value?.where((c) => c.isExpense).toList() ?? [];
});

final incomeCategoriesProvider = Provider<List<Category>>((ref) {
  final categoriesAsync = ref.watch(categoryProvider);
  return categoriesAsync.value?.where((c) => !c.isExpense).toList() ?? [];
});

