import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../models/transaction.dart';

final transactionsProvider = StreamProvider<List<Transaction>>((ref) {
  final box = Hive.box<Transaction>('transactions');
  
  // Create a stream that emits the current values and then watches for changes
  Stream<List<Transaction>> watchTransactions() async* {
    yield box.values.toList();
    await for (final _ in box.watch()) {
      yield box.values.toList();
    }
  }

  return watchTransactions();
});
