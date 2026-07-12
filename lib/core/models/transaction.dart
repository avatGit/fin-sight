import 'package:hive/hive.dart';

part 'transaction.g.dart';

@HiveType(typeId: 0)
class Transaction extends HiveObject {
  @HiveField(0)
  String id; // UUID

  @HiveField(1)
  int amount; // Montant total prélevé en centimes (frais inclus)

  @HiveField(2)
  String type; // 'income' | 'expense' | 'internal_transfer'

  @HiveField(3)
  String categoryId;

  @HiveField(4)
  DateTime date;

  @HiveField(5)
  String description;

  @HiveField(6)
  String source; // 'manual' | 'sms'

  @HiveField(7)
  String? rawSms;

  @HiveField(8)
  String operator; // 'orange' | 'moov' | 'manual'

  @HiveField(9)
  int fees; // Frais en centimes (inclus dans amount)

  @HiveField(10)
  int? balanceAfter; // Solde après transaction en centimes

  @HiveField(11)
  String? transactionId; // ID/référence opérateur (Trans ID, TID)

  @HiveField(12)
  String? contactId; // Référence vers Contact (si applicable)

  // Temporary fields for SMS confirmation (not persisted in Hive)
  String? smsSenderName;
  String? smsSenderPhone;
  String? smsContactType; // 'person' | 'merchant' | 'agent'
  int? coffreBalance; // Orange specific

  Transaction({
    required this.id,
    required this.amount,
    required this.type,
    required this.categoryId,
    required this.date,
    required this.description,
    required this.source,
    this.rawSms,
    required this.operator,
    this.fees = 0,
    this.balanceAfter,
    this.transactionId,
    this.contactId,
    this.smsSenderName,
    this.smsSenderPhone,
    this.smsContactType,
    this.coffreBalance,
  });
}
