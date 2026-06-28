import 'package:hive/hive.dart';

part 'transaction.g.dart';

@HiveType(typeId: 0)
class Transaction extends HiveObject {
  @HiveField(0)
  String id; // UUID

  @HiveField(1)
  double amount; // FCFA

  @HiveField(2)
  String type; // 'income' | 'expense' | 'transfer'

  @HiveField(3)
  String categoryId; // reference to Category

  @HiveField(4)
  DateTime date;

  @HiveField(5)
  String description;

  @HiveField(6)
  String source; // 'manual' | 'sms'

  @HiveField(7)
  String? rawSms; // original SMS if source == 'sms'

  Transaction({
    required this.id,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.date,
    required this.description,
    required this.source,
    this.rawSms,
  });
}
