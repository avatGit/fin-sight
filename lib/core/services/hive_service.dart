import 'package:hive/hive.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../models/goal.dart';

class HiveService {
  static Future<void> init() async {
    await Hive.initFlutter();
    // Register adapters
    Hive.registerAdapter(TransactionAdapter());
    Hive.registerAdapter(CategoryAdapter());
    Hive.registerAdapter(GoalAdapter());
    // Open boxes
    await Hive.openBox<Transaction>('transactions');
    await Hive.openBox<Category>('categories');
    await Hive.openBox<Goal>('goals');

    await _seedCategories();
  }

  static Future<void> _seedCategories() async {
    final box = Hive.box<Category>('categories');
    if (box.isEmpty) {
      final defaultCategories = [
        Category(id: 'food', name: 'Nourriture', icon: '🍲', color: '#FF5722'),
        Category(id: 'transport', name: 'Transport', icon: '🚗', color: '#2196F3'),
        Category(id: 'shopping', name: 'Shopping', icon: '🛍️', color: '#E91E63'),
        Category(id: 'health', name: 'Santé', icon: '🏥', color: '#4CAF50'),
        Category(id: 'leisure', name: 'Loisirs', icon: '🎮', color: '#9C27B0'),
        Category(id: 'general', name: 'Général', icon: '📦', color: '#9E9E9E'),
      ];
      for (var cat in defaultCategories) {
        await box.put(cat.id, cat);
      }
    }
  }

  static Box<T> getBox<T>(String name) => Hive.box<T>(name);
}
