import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import '../models/transaction.dart';
import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';

class SmsParserService {
  static final SmsQuery _query = SmsQuery();

  // Liste des expéditeurs reconnus
  static const List<String> orangeSenders = ['Orange Money BF', 'Orange Money', 'OrangeMoney'];
  static const List<String> moovSenders = ['MOOV Money', 'Moov Africa', 'MOOVMoney', 'MoovMoney'];

  static String? detectOperator(String sender) {
    final String s = sender.toLowerCase();
    for (final os in orangeSenders) {
      if (s.contains(os.toLowerCase())) return 'orange';
    }
    for (final ms in moovSenders) {
      if (s.contains(ms.toLowerCase())) return 'moov';
    }
    return null;
  }

  // Parse amount
  static int parseAmount(String raw, String operator) {
    String cleaned = raw.trim();
    if (operator == 'orange') {
      cleaned = cleaned.replaceAll(',', '');
      cleaned = cleaned.replaceAll(' FCFA', '').trim();
      return (double.parse(cleaned) * 100).round();
    } else {
      // Moov : "1 250,00"
      cleaned = cleaned.replaceAll(' ', '');
      cleaned = cleaned.replaceAll(',', '.');
      cleaned = cleaned.replaceAll('FCFA', '').trim();
      return (double.parse(cleaned) * 100).round();
    }
  }

  static Future<List<Transaction>> scanNewSms() async {
    final messages = await _query.querySms(
      kinds: [SmsQueryKind.inbox],
    );

    final settingsBox = Hive.box('settings');
    final processedIds = settingsBox.get('processed_sms_ids', defaultValue: <String>[]) as List;
    final processedSet = processedIds.cast<String>().toSet();

    List<Transaction> newTransactions = [];

    for (var msg in messages) {
      if (processedSet.contains(msg.id.toString())) continue;
      
      final tx = await parseSms(msg.body ?? '', msg.address ?? '');
      if (tx != null) {
        tx.transactionId ??= msg.id.toString();
        newTransactions.add(tx);
      }
    }
    return newTransactions;
  }

  static Future<Transaction?> parseSms(String body, String sender) async {
    String? operator = detectOperator(sender);
    if (operator == null) return null;

    if (operator == 'orange') {
      return _parseOrangeSms(body);
    } else {
      return _parseMoovSms(body);
    }
  }

  static Future<Transaction?> _parseOrangeSms(String body) async {
    // 1. Envoi d'argent
    final sendReg = RegExp(r'vous avez transfere ([\d,\.]+) FCFA au numero (\d{8}),([^.]+)');
    var match = sendReg.firstMatch(body);
    if (match != null) {
      final name = match.group(3)!.trim();
      return _createTx(
        amount: parseAmount(match.group(1)!, 'orange'),
        type: 'expense',
        categoryId: 'general',
        description: 'Envoi à $name',
        operator: 'orange',
        rawSms: body,
        smsSenderName: name,
        smsSenderPhone: match.group(2)!,
        smsContactType: 'person',
        balanceAfter: _extractOrangeBalance(body),
        transactionId: _extractOrangeTid(body),
      );
    }

    // 2. Réception d'argent
    final receiveReg = RegExp(r'Vous avez recu ([\d,\.]+) FCFA du (\d{8}),([^.]+)');
    match = receiveReg.firstMatch(body);
    if (match != null) {
      final name = match.group(3)!.trim();
      return _createTx(
        amount: parseAmount(match.group(1)!, 'orange'),
        type: 'income',
        categoryId: 'general',
        description: 'Reçu de $name',
        operator: 'orange',
        rawSms: body,
        smsSenderName: name,
        smsSenderPhone: match.group(2)!,
        smsContactType: 'person',
        balanceAfter: _extractOrangeBalance(body),
        transactionId: _extractOrangeTid(body),
      );
    }

    // 3. Dépôt agent
    final depositReg = RegExp(r'Cher client, vous avez recu ([\d,\.]+) FCFA de (\d{7}) ([^.]+)');
    match = depositReg.firstMatch(body);
    if (match != null) {
      final nameAgent = match.group(3)!.trim();
      return _createTx(
        amount: parseAmount(match.group(1)!, 'orange'),
        type: 'income',
        categoryId: 'general',
        description: 'Dépôt agent $nameAgent',
        operator: 'orange',
        rawSms: body,
        smsSenderName: nameAgent,
        smsSenderPhone: match.group(2)!,
        smsContactType: 'agent',
        balanceAfter: _extractOrangeBalance(body),
        transactionId: _extractOrangeTid(body),
      );
    }

    // 4. Retrait agent
    final withdrawalReg = RegExp(r'Vous avez retire ([\d,\.]+) FCFA aupres de l agent (\d+) ([^,]+)');
    match = withdrawalReg.firstMatch(body);
    if (match != null) {
      final nameAgent = match.group(3)!.trim();
      return _createTx(
        amount: parseAmount(match.group(1)!, 'orange'),
        type: 'expense',
        categoryId: 'general',
        description: 'Retrait agent $nameAgent',
        operator: 'orange',
        rawSms: body,
        smsSenderName: nameAgent,
        smsSenderPhone: match.group(2)!,
        smsContactType: 'agent',
        balanceAfter: _extractOrangeBalance(body),
        transactionId: _extractOrangeTid(body),
      );
    }

    // 5. Paiement marchand
    final merchantReg = RegExp(r'Votre paiement de ([\d,\.]+) FCFA a ([^a]+) a ete effectue');
    match = merchantReg.firstMatch(body);
    if (match != null) {
      final nameMerchant = match.group(2)!.trim();
      String cat = 'general';
      if (nameMerchant.contains('SONABEL')) {
        cat = 'electricity';
      } else if (nameMerchant.contains('ONEA')) {
        cat = 'water';
      } else if (nameMerchant.contains('INTOUCH') || nameMerchant.contains('CANAL')) {
        cat = 'entertain';
      }

      return _createTx(
        amount: parseAmount(match.group(1)!, 'orange'),
        type: 'expense',
        categoryId: cat,
        description: 'Paiement $nameMerchant',
        operator: 'orange',
        rawSms: body,
        smsSenderName: nameMerchant,
        smsSenderPhone: null,
        smsContactType: 'merchant',
        balanceAfter: _extractOrangeBalance(body),
        transactionId: _extractOrangeTid(body),
      );
    }

    // 6. Recharge unités
    if (body.contains('recharge') && body.contains('d unites')) {
      final amountReg = RegExp(r'recharge ([\d,\.]+) FCFA');
      match = amountReg.firstMatch(body);
      if (match != null) {
        return _createTx(
          amount: parseAmount(match.group(1)!, 'orange'),
          type: 'expense',
          categoryId: 'telecom',
          description: 'Achat unités Orange',
          operator: 'orange',
          rawSms: body,
          balanceAfter: _extractOrangeBalance(body),
          transactionId: _extractOrangeTid(body),
        );
      }
    }

    // 8 & 9. Coffre Fort
    if (body.contains('Coffre Fort') || body.contains('O\'coffre')) {
      final amountReg = RegExp(r'(transfere|débloqué) ([\d,\.]+) FCFA');
      match = amountReg.firstMatch(body);
      if (match != null) {
        final tx = _createTx(
          amount: parseAmount(match.group(2)!, 'orange'),
          type: 'internal_transfer',
          categoryId: 'internal',
          description: body.contains('transfere') ? 'Vers Coffre Fort' : 'Retrait Coffre Fort',
          operator: 'orange',
          rawSms: body,
          transactionId: _extractOrangeTid(body),
        );
        
        final coffreReg = RegExp(r'Solde Coffre Fort : ([\d,\.]+) FCFA');
        final normalReg = RegExp(r'Solde Normal:([\d,\.]+) FCFA');
        final cMatch = coffreReg.firstMatch(body);
        final nMatch = normalReg.firstMatch(body);
        if (cMatch != null) tx.coffreBalance = parseAmount(cMatch.group(1)!, 'orange');
        if (nMatch != null) tx.balanceAfter = parseAmount(nMatch.group(1)!, 'orange');
        
        return tx;
      }
    }

    return null;
  }

  static Future<Transaction?> _parseMoovSms(String body) async {
    if (body.contains('Transfert National reussi')) {
      final nameReg = RegExp(r'pour ([^.]+)\.');
      final totalReg = RegExp(r'Total: ([\d, ]+) FCFA');
      final feesReg = RegExp(r'Frais: ([\d, ]+) FCFA');
      final phoneReg = RegExp(r'Numéro de mobile: (\d+)');
      
      final nameMatch = nameReg.firstMatch(body);
      final totalMatch = totalReg.firstMatch(body);
      final feesMatch = feesReg.firstMatch(body);
      final phoneMatch = phoneReg.firstMatch(body);

      if (totalMatch != null) {
        final name = nameMatch?.group(1) ?? 'Inconnu';
        return _createTx(
          amount: parseAmount(totalMatch.group(1)!, 'moov'),
          fees: feesMatch != null ? parseAmount(feesMatch.group(1)!, 'moov') : 0,
          type: 'expense',
          categoryId: 'general',
          description: 'Envoi à $name',
          operator: 'moov',
          rawSms: body,
          smsSenderName: name,
          smsSenderPhone: phoneMatch?.group(1),
          smsContactType: 'person',
          balanceAfter: _extractMoovBalance(body),
          transactionId: _extractMoovTid(body),
        );
      }
    }

    final receiveReg = RegExp(r'Vous avez reçu ([\d, ]+) FCFA de ([^.]+)');
    var match = receiveReg.firstMatch(body);
    if (match != null) {
      final name = match.group(2)!.trim();
      final phoneReg = RegExp(r'Numéro: (\d+)');
      final phoneMatch = phoneReg.firstMatch(body);
      
      return _createTx(
        amount: parseAmount(match.group(1)!, 'moov'),
        type: 'income',
        categoryId: 'general',
        description: 'Reçu de $name',
        operator: 'moov',
        rawSms: body,
        smsSenderName: name,
        smsSenderPhone: phoneMatch?.group(1),
        smsContactType: 'person',
        balanceAfter: _extractMoovBalance(body),
        transactionId: _extractMoovTid(body),
      );
    }

    if (body.contains('Retrait d\'argent réussi')) {
       final nameReg = RegExp(r'Agent ([^|]+)');
       final totalReg = RegExp(r'Total: ([\d, ]+) FCFA');
       final matchName = nameReg.firstMatch(body);
       final matchTotal = totalReg.firstMatch(body);

       if (matchTotal != null) {
         final name = matchName?.group(1)?.trim() ?? 'Agent Moov';
         return _createTx(
           amount: parseAmount(matchTotal.group(1)!, 'moov'),
           type: 'expense',
           categoryId: 'general',
           description: 'Retrait agent $name',
           operator: 'moov',
           rawSms: body,
           smsSenderName: name,
           smsSenderPhone: null,
           smsContactType: 'agent',
           balanceAfter: _extractMoovBalance(body),
           transactionId: _extractMoovTid(body),
         );
       }
    }

    if (body.contains('SONABEL Recharge reussie')) {
      final amountReg = RegExp(r'Montant: ([\d, ]+) FCFA');
      match = amountReg.firstMatch(body);
      if (match != null) {
        return _createTx(
          amount: parseAmount(match.group(1)!, 'moov'),
          type: 'expense',
          categoryId: 'electricity',
          description: 'Recharge SONABEL',
          operator: 'moov',
          rawSms: body,
          balanceAfter: _extractMoovBalance(body),
          transactionId: _extractMoovTid(body),
        );
      }
    }

    if (body.contains('recu') && body.contains('credit') && body.contains('via MOOV Money')) {
      final amountReg = RegExp(r'recu ([\d, ]+) FCFA');
      final phoneReg = RegExp(r'du (\d+)');
      final amountMatch = amountReg.firstMatch(body);
      final phoneMatch = phoneReg.firstMatch(body);

      if (amountMatch != null && phoneMatch != null) {
        final amount = parseAmount(amountMatch.group(1)!, 'moov');
        return _createTx(
          amount: amount,
          type: 'expense',
          categoryId: 'telecom',
          description: 'Achat unités Moov',
          operator: 'moov',
          rawSms: body,
          smsSenderPhone: phoneMatch.group(1),
          balanceAfter: _extractMoovBalance(body),
          transactionId: _extractMoovTid(body),
        );
      }
    }

    return null;
  }

  static Transaction _createTx({
    required int amount,
    int fees = 0,
    required String type,
    required String categoryId,
    required String description,
    required String operator,
    required String rawSms,
    String? smsSenderName,
    String? smsSenderPhone,
    String? smsContactType,
    int? balanceAfter,
    String? transactionId,
  }) {
    return Transaction(
      id: const Uuid().v4(),
      amount: amount,
      fees: fees,
      type: type,
      categoryId: categoryId,
      date: DateTime.now(),
      description: description,
      source: 'sms',
      operator: operator,
      rawSms: rawSms,
      smsSenderName: smsSenderName,
      smsSenderPhone: smsSenderPhone,
      smsContactType: smsContactType,
      balanceAfter: balanceAfter,
      transactionId: transactionId,
    );
  }

  static int? _extractOrangeBalance(String body) {
    final reg = RegExp(r'(Votre solde est de |Le solde de votre compte est de )([\d,\.]+) FCFA');
    final m = reg.firstMatch(body);
    if (m != null) return parseAmount(m.group(2)!, 'orange');
    return null;
  }

  static String? _extractOrangeTid(String body) {
    final reg = RegExp(r'(ID Trans|Trans ID|TRANS ID|Trans id): ([A-Z0-9\.]+)');
    final m = reg.firstMatch(body);
    return m?.group(2);
  }

  static int? _extractMoovBalance(String body) {
    final reg = RegExp(r'Solde: ([\d, ]+) FCFA');
    final m = reg.firstMatch(body);
    if (m != null) return parseAmount(m.group(1)!, 'moov');
    return null;
  }

  static String? _extractMoovTid(String body) {
    final reg = RegExp(r'TID: ([A-Z0-9]+)');
    final m = reg.firstMatch(body);
    return m?.group(1);
  }
}
