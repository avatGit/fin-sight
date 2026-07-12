import 'package:hive/hive.dart';

part 'contact.g.dart';

@HiveType(typeId: 4)
class Contact extends HiveObject {
  @HiveField(0)
  String id; // UUID

  @HiveField(1)
  String name; // Nom affiché (normalisé Title Case)

  @HiveField(2)
  List<String> knownNumbers; // Numéros connus, normalisés à 8 chiffres

  @HiveField(3)
  String contactType; // 'person' | 'merchant' | 'agent'

  @HiveField(4)
  String operator; // 'orange' | 'moov' | 'both' | 'unknown'

  @HiveField(5)
  String? note; // Note libre de l'utilisateur

  @HiveField(6)
  DateTime firstSeen; // Date de la première transaction

  @HiveField(7)
  DateTime lastSeen; // Date de la dernière transaction

  @HiveField(8)
  bool isArchived; // Contact archivé par l'utilisateur

  @HiveField(9)
  int settlementOffsetCents; // Offset pour remettre le solde net à zéro

  Contact({
    required this.id,
    required this.name,
    required this.knownNumbers,
    required this.contactType,
    required this.operator,
    this.note,
    required this.firstSeen,
    required this.lastSeen,
    this.isArchived = false,
    this.settlementOffsetCents = 0,
  });
}
