import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../models/wallet_balance.dart';

final balancesProvider = StreamProvider<List<WalletBalance>>((ref) {
  final box = Hive.box<WalletBalance>('balances');
  Stream<List<WalletBalance>> watchBalances() async* {
    yield box.values.toList();
    await for (final _ in box.watch()) {
      yield box.values.toList();
    }
  }
  return watchBalances();
});
