import 'package:flutter_sms_inbox/flutter_sms_inbox.dart';
import '../models/transaction.dart';
import '../services/contact_service.dart';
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

  static int parseOptionalAmount(String? raw, String operator) {
    if (raw == null || raw.trim().isEmpty) return 0;
    return parseAmount(raw, operator);
  }

  static Future<List<Transaction>> scanNewSms() async {
    final messages = await _query.querySms(
      kinds: [SmsQueryKind.inbox],
    );

    final settingsBox = Hive.box('settings');
    final processedIds = settingsBox.get('processed_sms_ids', defaultValue: <String>[]) as List;
    final processedSet = processedIds.cast<String>().toSet();

    List<Transaction> newTransactions = [];
    bool settingsChanged = false;

    for (var msg in messages) {
      final msgIdStr = msg.id.toString();
      if (processedSet.contains(msgIdStr)) continue;
      
      final tx = await parseSms(msg.body ?? '', msg.address ?? '', smsId: msgIdStr);
      if (tx != null) {
        tx.transactionId ??= msgIdStr;
        newTransactions.add(tx);
      } else {
        final operator = detectOperator(msg.address ?? '');
        if (operator != null) {
          processedSet.add(msgIdStr);
          settingsChanged = true;
        }
      }
    }

    if (settingsChanged) {
      await settingsBox.put('processed_sms_ids', processedSet.toList());
    }

    return newTransactions;
  }

  /// Logue un SMS non reconnu dans la box Hive 'unknown_sms'
  static void _logUnknownSms(String body, String sender, {String? smsId}) {
    try {
      final box = Hive.box('unknown_sms');
      // Éviter les doublons par contenu
      final exists = box.values.any((e) {
        if (e is! Map) return false;
        return e['body'] == body && e['sender'] == sender;
      });
      if (exists) return;

      final key = smsId ?? const Uuid().v4();
      box.put(key, {
        'id': key,
        'body': body,
        'sender': sender,
        'timestamp': DateTime.now().toIso8601String(),
      });
    } catch (_) {}
  }

  static Future<Transaction?> parseSms(String body, String sender, {String? smsId}) async {
    String? operator = detectOperator(sender);
    if (operator == null) return null;

    Transaction? tx;
    if (operator == 'orange') {
      tx = await _parseOrangeSms(body);
    } else {
      tx = await _parseMoovSms(body);
    }

    // Si le SMS vient d'un opérateur reconnu mais n'est pas parsé → logger
    if (tx == null) {
      _logUnknownSms(body, sender, smsId: smsId);
    }
    return tx;
  }

  static Future<Transaction?> _parseOrangeSms(String body) async {
    // 0. SONABEL Cash Power
    if (body.contains('SONABEL') && body.contains('No.Compteur:')) {
      final coutMatch = RegExp(r'Cout energie:\s*([\d\.]+)\s*[Ff]', caseSensitive: false).firstMatch(body);
      final tsdaaeMatch = RegExp(r'Tsdaae:\s*([\d\.]+)', caseSensitive: false).firstMatch(body);
      final tdeMatch = RegExp(r'Tde:\s*([\d\.]+)', caseSensitive: false).firstMatch(body);
      final tvaMatch = RegExp(r'TVA\s*:\s*([\d\.]+)', caseSensitive: false).firstMatch(body);
      final fraisMatch = RegExp(r'Frais:\s*([\d\.]+)', caseSensitive: false).firstMatch(body);
      final codeMatch = RegExp(r'CODE\s*:\s*([\d ]+)').firstMatch(body);
      
      double total = 0;
      if (coutMatch != null) total += double.parse(coutMatch.group(1)!);
      if (tsdaaeMatch != null) total += double.parse(tsdaaeMatch.group(1)!);
      if (tdeMatch != null) total += double.parse(tdeMatch.group(1)!);
      if (tvaMatch != null) total += double.parse(tvaMatch.group(1)!);
      
      final int amountCents = (total * 100).round();
      final int feesCents = fraisMatch != null ? (double.parse(fraisMatch.group(1)!) * 100).round() : 0;
      
      final codeStr = codeMatch != null ? ' (Code: ${codeMatch.group(1)!.trim()})' : '';
      
      return _createTx(
        amount: amountCents,
        fees: feesCents,
        type: 'expense',
        categoryId: 'electricity',
        description: 'Achat Électricité SONABEL$codeStr',
        operator: 'orange',
        rawSms: body,
        smsSenderName: 'SONABEL',
        smsContactType: 'merchant',
        transactionId: _extractOrangeTid(body),
      );
    }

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

    // 2. Réception d'argent (avec frais/taxes optionnels, gère aussi le format classique)
    final receiveReg = RegExp(
      r'Vous avez recu ([\d,\.]+) FCFA(?:,\s*Frais:\s*([\d\.]*) FCFA)?(?:,\s*Taxe:\s*([\d\.]*) FCFA)? du (\d{8}),([^.]+)',
      caseSensitive: false,
    );
    match = receiveReg.firstMatch(body);
    if (match != null) {
      final name = match.group(5)!.trim();
      final fees = parseOptionalAmount(match.group(2), 'orange');
      return _createTx(
        amount: parseAmount(match.group(1)!, 'orange'),
        fees: fees,
        type: 'income',
        categoryId: 'general',
        description: 'Reçu de $name',
        operator: 'orange',
        rawSms: body,
        smsSenderName: name,
        smsSenderPhone: match.group(4)!,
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

    // 5. Paiement marchand (avec frais/taxes optionnels, gère aussi le format classique)
    final merchantReg = RegExp(
      r'Votre paiement de ([\d,\.]+) FCFA(?:,\s*Frais:\s*([\d\.]*) FCFA)?(?:,\s*Taxe:\s*([\d\.]*) FCFA)? a (.+?) a ete effectue',
      caseSensitive: false,
    );
    match = merchantReg.firstMatch(body);
    if (match != null) {
      final nameMerchant = match.group(4)!.trim();
      final fees = parseOptionalAmount(match.group(2), 'orange');
      String cat = 'general';
      if (nameMerchant.toUpperCase().contains('SONABEL')) {
        cat = 'electricity';
      } else if (nameMerchant.toUpperCase().contains('ONEA')) {
        cat = 'water';
      } else if (nameMerchant.toUpperCase().contains('INTOUCH') || nameMerchant.toUpperCase().contains('CANAL')) {
        cat = 'entertain';
      }

      return _createTx(
        amount: parseAmount(match.group(1)!, 'orange'),
        fees: fees,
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

    // 7. Forfait internet (plusieurs variantes)
    if (body.contains('Forfait Internet') || body.contains('forfait internet') ||
        body.contains('souscription au forfait') || body.contains('souscription \u00e0 l\'offre')) {
      final amountReg = RegExp(r'(?:paiement de|souscription au forfait|Montant)[:\s]+([\d,\.]+) FCFA', caseSensitive: false);
      match = amountReg.firstMatch(body);
      // fallback : chercher un montant quelconque si le pattern précis échoue
      final fallbackReg = RegExp(r'([\d,\.]+) FCFA');
      final fallbackMatch = match == null ? fallbackReg.firstMatch(body) : null;
      final rawAmount = match?.group(1) ?? fallbackMatch?.group(1);
      if (rawAmount != null) {
        return _createTx(
          amount: parseAmount(rawAmount, 'orange'),
          type: 'expense',
          categoryId: 'telecom',
          description: 'Forfait internet Orange',
          operator: 'orange',
          rawSms: body,
          balanceAfter: _extractOrangeBalance(body),
          transactionId: _extractOrangeTid(body),
        );
      }
    }

    // 7b. Transfert avec code non-abonné (expéditeur)
    // Pattern : "Votre transfert de X FCFA au numéro Y. Le code de retrait est"
    final transferCodeReg = RegExp(r'Votre transfert de ([\d,\.]+) FCFA au num\u00e9ro (\d+)');
    match = transferCodeReg.firstMatch(body);
    if (match != null && body.contains('code de retrait')) {
      final phone = match.group(2)!.trim();
      return _createTx(
        amount: parseAmount(match.group(1)!, 'orange'),
        type: 'expense',
        categoryId: 'general',
        description: 'Transfert code vers $phone',
        operator: 'orange',
        rawSms: body,
        smsSenderPhone: phone,
        smsContactType: 'person',
        balanceAfter: _extractOrangeBalance(body),
        transactionId: _extractOrangeTid(body),
      );
    }

    // 7c. Transfert avec code non-abonné (bénéficiaire)
    // Pattern : "Vous avez reçu un transfert de X FCFA ... Pour retirer votre argent"
    final transferCodeReceiveReg = RegExp(r'Vous avez re\u00e7u un transfert de ([\d,\.]+) FCFA');
    match = transferCodeReceiveReg.firstMatch(body);
    if (match != null && body.contains('Pour retirer')) {
      return _createTx(
        amount: parseAmount(match.group(1)!, 'orange'),
        type: 'income',
        categoryId: 'general',
        description: 'Transfert code reçu',
        operator: 'orange',
        rawSms: body,
        smsContactType: 'person',
        balanceAfter: _extractOrangeBalance(body),
        transactionId: _extractOrangeTid(body),
      );
    }

    // 11. Transfert international reçu
    // Pattern : "Transfert d argent de X FCFA recu du +INDICATIF"
    final intlReg2 = RegExp(r'Transfert d argent de ([\d,\.]+) FCFA recu du \+([\d]+)');
    match = intlReg2.firstMatch(body);
    if (match != null) {
      final phone = '+${match.group(2)!}';
      return _createTx(
        amount: parseAmount(match.group(1)!, 'orange'),
        type: 'income',
        categoryId: 'general',
        description: 'Virement international ($phone)',
        operator: 'orange',
        rawSms: body,
        smsSenderPhone: phone,
        smsContactType: 'person',
        balanceAfter: _extractOrangeBalance(body),
        transactionId: _extractOrangeTid(body),
      );
    }

    // 7 (ancien). Transfert International via service intermédiaire
    final intlReg = RegExp(r'Vous avez recu ([\d,\.]+) FCFA via ([^,]+), venant du numero (\d+)');
    match = intlReg.firstMatch(body);
    if (match != null) {
      final service = match.group(2)!.trim();
      final phone = match.group(3)!.trim();
      return _createTx(
        amount: parseAmount(match.group(1)!, 'orange'),
        type: 'income',
        categoryId: 'general',
        description: 'Réception $service ($phone)',
        operator: 'orange',
        rawSms: body,
        smsSenderName: service,
        smsSenderPhone: phone,
        smsContactType: 'person',
        balanceAfter: _extractOrangeBalance(body),
        transactionId: _extractOrangeTid(body),
      );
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

    // Aucun pattern Orange reconnu — déjà loggé dans parseSms()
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

    // 4. Dépôt par agent
    // Pattern : "Depot d'argent reussi aupres de: NOM_AGENT"
    if (body.contains("Depot d'argent reussi") || body.contains("Dépot d'argent réussi")) {
      final nameReg = RegExp(r'(?:aupres de|auprès de)[:\s]+(.+?)(?:\||\n|$)');
      final amountReg = RegExp(r'Montant: ([\d ,]+) FCFA');
      final matchName = nameReg.firstMatch(body);
      final matchAmount = amountReg.firstMatch(body);
      if (matchAmount != null) {
        final name = matchName?.group(1)?.trim() ?? 'Agent Moov';
        return _createTx(
          amount: parseAmount(matchAmount.group(1)!, 'moov'),
          type: 'income',
          categoryId: 'general',
          description: 'Dépôt agent $name',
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

    // 5. Paiement marchand Moov
    // Pattern : "Paiement reussi aupres du marchand NOM" + ligne "Total:"
    if (body.contains('Paiement reussi aupres du marchand') || body.contains('Paiement réussi auprès du marchand')) {
      final nameReg = RegExp(r'marchand (.+?)(?:\n|\|)');
      final totalReg = RegExp(r'Total: ([\d ,]+) FCFA');
      final feesReg = RegExp(r'Frais: ([\d ,]+) FCFA');
      final matchName = nameReg.firstMatch(body);
      final matchTotal = totalReg.firstMatch(body);
      final matchFees = feesReg.firstMatch(body);
      if (matchTotal != null) {
        final name = matchName?.group(1)?.trim() ?? 'Marchand';
        String cat = 'general';
        final nameUpper = name.toUpperCase();
        if (nameUpper.contains('PHARMACIE') || nameUpper.contains('CLINIQUE') || nameUpper.contains('HOPITAL')) {
          cat = 'health';
        } else if (nameUpper.contains('SONABEL')) {
          cat = 'electricity';
        } else if (nameUpper.contains('ONEA')) {
          cat = 'water';
        }
        return _createTx(
          amount: parseAmount(matchTotal.group(1)!, 'moov'),
          fees: matchFees != null ? parseAmount(matchFees.group(1)!, 'moov') : 0,
          type: 'expense',
          categoryId: cat,
          description: 'Paiement $name',
          operator: 'moov',
          rawSms: body,
          smsSenderName: name,
          smsSenderPhone: null,
          smsContactType: 'merchant',
          balanceAfter: _extractMoovBalance(body),
          transactionId: _extractMoovTid(body),
        );
      }
    }

    // 7. Paiement ONEA Moov
    // Pattern : "Paiement réussi pour la facture ONEA"
    if (body.contains('facture ONEA') || body.contains('Paiement ONEA')) {
      final amountReg = RegExp(r'Montant total[:\s]+([\d ,]+) FCFA');
      final feesReg = RegExp(r'Frais[:\s]+([\d ,]+) FCFA');
      final matchAmount = amountReg.firstMatch(body);
      final matchFees = feesReg.firstMatch(body);
      if (matchAmount != null) {
        return _createTx(
          amount: parseAmount(matchAmount.group(1)!, 'moov'),
          fees: matchFees != null ? parseAmount(matchFees.group(1)!, 'moov') : 0,
          type: 'expense',
          categoryId: 'water',
          description: 'Paiement facture ONEA',
          operator: 'moov',
          rawSms: body,
          balanceAfter: _extractMoovBalance(body),
          transactionId: _extractMoovTid(body),
        );
      }
    }

    if (body.contains('recu') && body.contains('credit') && body.contains('via MOOV Money')) {
      final settingsBox = Hive.box('settings');
      final userPhone = settingsBox.get('userPhone', defaultValue: '') as String;
      final amountReg = RegExp(r'recu ([\d ,]+) FCFA');
      final phoneReg = RegExp(r'du (\d+)');
      final amountMatch = amountReg.firstMatch(body);
      final phoneMatch = phoneReg.firstMatch(body);

      if (amountMatch != null && phoneMatch != null) {
        final senderPhone = ContactService.normalizePhone(phoneMatch.group(1)!);
        final normalizedUser = ContactService.normalizePhone(userPhone);
        // Si le numéro == numéro utilisateur → c'est un achat d'unités pour soi
        final bool isOwnPurchase = userPhone.isNotEmpty && senderPhone == normalizedUser;
        if (userPhone.isEmpty) {
          // Numéro non renseigné : logger comme inconnu
          return null;
        }
        return _createTx(
          amount: parseAmount(amountMatch.group(1)!, 'moov'),
          type: isOwnPurchase ? 'expense' : 'income',
          categoryId: 'telecom',
          description: isOwnPurchase ? 'Achat unités Moov' : 'Crédit reçu Moov',
          operator: 'moov',
          rawSms: body,
          smsSenderPhone: phoneMatch.group(1),
          balanceAfter: _extractMoovBalance(body),
          transactionId: _extractMoovTid(body),
        );
      }
    }

    // Moov Money: Achat de crédit pour soi-même ou autrui (format alternatif)
    final moovCreditReg = RegExp(r'achete ([\d, ]+) FCFA de credit pour le (\d+)');
    match = moovCreditReg.firstMatch(body);
    if (match != null) {
      return _createTx(
        amount: parseAmount(match.group(1)!, 'moov'),
        type: 'expense',
        categoryId: 'telecom',
        description: 'Achat crédit Moov (${match.group(2)})',
        operator: 'moov',
        rawSms: body,
        smsSenderPhone: match.group(2),
        balanceAfter: _extractMoovBalance(body),
        transactionId: _extractMoovTid(body),
      );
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
    final reg = RegExp(
      r'(?:Votre solde est de\s*:?\s*|Le solde de votre compte est de\s*:?\s*|Nouveau solde OM\s*:?\s*)([\d,\.]+)\s*FCFA',
      caseSensitive: false,
    );
    final m = reg.firstMatch(body);
    if (m != null) return parseAmount(m.group(1)!, 'orange');
    return null;
  }

  static String? _extractOrangeTid(String body) {
    final reg = RegExp(
      r'(?:ID Trans|Trans ID|TRANS ID|Trans id|TXN ID|ID)\s*:\s*([A-Z0-9\.]+)',
      caseSensitive: false,
    );
    final m = reg.firstMatch(body);
    if (m == null) return null;
    String tid = m.group(1)!;
    if (tid.endsWith('.')) {
      tid = tid.substring(0, tid.length - 1);
    }
    return tid;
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
