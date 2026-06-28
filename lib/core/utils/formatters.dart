import 'package:intl/intl.dart';

class Formatters {
  static String formatCurrency(double amount) {
    final f = NumberFormat('#,##0', 'fr_FR');
    return '${f.format(amount)} FCFA';
  }
}
