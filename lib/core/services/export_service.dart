import 'dart:convert';
import 'dart:io';
import 'package:csv/csv.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/transaction.dart';
import '../models/category.dart';

class ExportService {
  // Générer un CSV de toutes les transactions
  static Future<void> exportTransactions({
    required List<Transaction> transactions,
    required Map<String, Category> categories,
  }) async {
    final rows = <List<dynamic>>[
      // En-tête
      ['Date', 'Type', 'Montant (FCFA)', 'Frais (FCFA)', 'Catégorie',
       'Description', 'Opérateur', 'Solde après', 'ID Transaction'],
    ];

    for (final t in transactions) {
      rows.add([
        DateFormat('dd/MM/yyyy HH:mm').format(t.date),
        t.type == 'income' ? 'Revenu' : t.type == 'expense' ? 'Dépense' : 'Transfert interne',
        (t.amount / 100).toStringAsFixed(0),
        (t.fees / 100).toStringAsFixed(0),
        categories[t.categoryId]?.name ?? '',
        t.description,
        t.operator == 'orange' ? 'Orange Money' : t.operator == 'moov' ? 'Moov Money' : 'Manuel',
        t.balanceAfter != null ? (t.balanceAfter! / 100).toStringAsFixed(0) : '',
        t.transactionId ?? '',
      ]);
    }

    final csvData = const ListToCsvConverter().convert(rows);
    final directory = await getTemporaryDirectory();
    final fileName = 'finsight_export_${DateFormat('yyyyMMdd').format(DateTime.now())}.csv';
    final path = '${directory.path}/$fileName';
    final file = File(path);
    await file.writeAsString(csvData, encoding: utf8);
    
    await Share.shareXFiles([XFile(path)], text: 'Export de mes transactions FinSight');
  }
}
