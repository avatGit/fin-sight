import 'package:hive/hive.dart';

part 'wallet_balance.g.dart';

@HiveType(typeId: 3)
class WalletBalance extends HiveObject {
  @HiveField(0)
  String operator; // 'orange' | 'moov'

  @HiveField(1)
  int normalBalance; // Solde principal en centimes

  @HiveField(2)
  int? coffreBalance; // Solde Coffre Fort Orange (null si inconnu)

  @HiveField(3)
  DateTime lastUpdated;

  WalletBalance({
    required this.operator,
    required this.normalBalance,
    this.coffreBalance,
    required this.lastUpdated,
  });
}
