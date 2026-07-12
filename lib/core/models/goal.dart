import 'package:hive/hive.dart';

part 'goal.g.dart';

@HiveType(typeId: 2)
class Goal extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name;

  @HiveField(2)
  int targetAmount; // en centimes

  @HiveField(3)
  int savedAmount; // en centimes

  @HiveField(4)
  DateTime deadline;

  @HiveField(5)
  bool isCompleted;

  Goal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.savedAmount,
    required this.deadline,
    this.isCompleted = false,
  });
}
