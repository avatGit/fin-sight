import 'package:hive_flutter/hive_flutter.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../models/goal.dart';
import '../models/wallet_balance.dart';
import '../models/contact.dart';

class HiveService {
  static Future<void> init() async {
    await Hive.initFlutter();
    // Register adapters
    Hive.registerAdapter(TransactionAdapter());
    Hive.registerAdapter(CategoryAdapter());
    Hive.registerAdapter(GoalAdapter());
    Hive.registerAdapter(WalletBalanceAdapter());
    Hive.registerAdapter(ContactAdapter());
    // Open boxes
    await Hive.openBox<Transaction>('transactions');
    await Hive.openBox<Category>('categories');
    await Hive.openBox<Goal>('goals');
    await Hive.openBox<WalletBalance>('balances');
    await Hive.openBox<Contact>('contacts');
    await Hive.openBox('settings');
    await Hive.openBox('chats');
    await Hive.openBox('unknown_sms'); // SMS non reconnus par le parser

    await _deduplicateUnknownSms();
    await _seedCategories();
    await _seedBalances();
  }

  static Future<void> _deduplicateUnknownSms() async {
    final box = Hive.box('unknown_sms');
    if (box.isEmpty) return;

    final seen = <String>{};
    final keysToDelete = <dynamic>[];

    for (var key in box.keys) {
      final entry = box.get(key);
      if (entry is Map) {
        final body = entry['body']?.toString() ?? '';
        final sender = entry['sender']?.toString() ?? '';
        final uniqueKey = '$sender|$body';
        if (seen.contains(uniqueKey)) {
          keysToDelete.add(key);
        } else {
          seen.add(uniqueKey);
        }
      }
    }

    for (var key in keysToDelete) {
      await box.delete(key);
    }
  }

  static Future<void> _seedBalances() async {
    final box = Hive.box<WalletBalance>('balances');
    if (box.isEmpty) {
      await box.put('orange', WalletBalance(operator: 'orange', normalBalance: 0, lastUpdated: DateTime.now()));
      await box.put('moov', WalletBalance(operator: 'moov', normalBalance: 0, lastUpdated: DateTime.now()));
    }
  }

  static Future<void> _seedCategories() async {
    final box = Hive.box<Category>('categories');
    if (box.isEmpty) {
      final defaultCategories = [
        Category(id: 'food', name: 'Nourriture', icon: '🍲', color: '#E8A020'),
        Category(id: 'transport', name: 'Transport', icon: '🛵', color: '#58A6FF'),
        Category(id: 'health', name: 'Santé', icon: '💊', color: '#E05252'),
        Category(id: 'housing', name: 'Logement', icon: '🏠', color: '#2EA86A'),
        Category(id: 'telecom', name: 'Télécoms', icon: '📱', color: '#8B949E'),
        Category(id: 'electricity', name: 'Électricité', icon: '⚡', color: '#F5C842'),
        Category(id: 'water', name: 'Eau', icon: '💧', color: '#58A6FF'),
        Category(id: 'entertain', name: 'Divertissement', icon: '🎉', color: '#FF6600'),
        Category(id: 'saving', name: 'Épargne', icon: '🏦', color: '#2EA86A'),
        Category(id: 'general', name: 'Général', icon: '📦', color: '#484F58'),
        Category(id: 'internal', name: 'Transfert interne', icon: '🔄', color: '#484F58'),
      ];
      for (var cat in defaultCategories) {
        await box.put(cat.id, cat);
      }
    }
  }

  static Box<T> getBox<T>(String name) => Hive.box<T>(name);
}
