import 'package:hive/hive.dart';

part 'category.g.dart';

@HiveType(typeId: 1)
class Category extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String name; // e.g., 'Transport', 'Nourriture'

  @HiveField(2)
  String icon; // emoji or icon name

  @HiveField(3)
  String color; // hex string

  Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
  });
}
