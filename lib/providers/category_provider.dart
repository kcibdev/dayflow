import 'package:flutter/foundation.dart' hide Category;
import '../db/app_database.dart';
import '../models/category.dart';

class CategoryProvider extends ChangeNotifier {
  List<Category> _categories = [];
  Map<String, int> _taskCounts = {};
  bool _isLoading = false;

  List<Category> get categories => _categories;
  Map<String, int> get taskCounts => _taskCounts;
  Map<String, Category> get categoryMap => {for (final Category c in _categories) c.id: c};
  bool get isLoading => _isLoading;

  Future<void> loadCategories() async {
    _isLoading = true;
    notifyListeners();

    try {
      final cats = await AppDatabase.instance.getCategories();
      final Map<String, int> counts = {};
      for (final c in cats) {
        counts[c.id] = await AppDatabase.instance.getTaskCountForCategory(c.id);
      }
      _categories = cats;
      _taskCounts = counts;
    } catch (e) {
      debugPrint('Error loading categories: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addCategory(Category category) async {
    await AppDatabase.instance.insertCategory(category);
    await loadCategories();
  }

  Future<void> updateCategory(Category category) async {
    await AppDatabase.instance.updateCategory(category);
    await loadCategories();
  }

  Future<void> deleteCategory(String id, {String? reassignToCategoryId}) async {
    await AppDatabase.instance.deleteCategory(id, reassignToCategoryId: reassignToCategoryId);
    await loadCategories();
  }
}
