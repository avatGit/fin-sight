import 'package:flutter_riverpod/flutter_riverpod.dart';

final operatorFilterProvider = StateProvider<String>((ref) => 'all'); // 'all', 'orange', 'moov', 'manual'
final transactionTypeFilterProvider = StateProvider<String>((ref) => 'all'); // 'all', 'income', 'expense'
