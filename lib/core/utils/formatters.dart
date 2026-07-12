import 'package:intl/intl.dart';

class Formatters {
  static String formatCents(int cents) {
    final fcfa = cents ~/ 100;
    final formatted = fcfa.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]} ',
    );
    return '$formatted FCFA';
  }

  // For backward compatibility or double if needed (e.g. simulator results)
  static String formatAmount(double amount) {
    final f = NumberFormat('#,##0', 'fr_FR');
    return '${f.format(amount)} FCFA';
  }
}
