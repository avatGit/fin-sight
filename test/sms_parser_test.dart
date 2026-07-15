import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:fin_sight/core/services/sms_parser_service.dart';

void main() {
  setUpAll(() async {
    // Initialise Hive dans un dossier temporaire pour les tests
    final tempDir = Directory.systemTemp.createTempSync('hive_tests');
    Hive.init(tempDir.path);
    await Hive.openBox('unknown_sms');
  });

  group('SmsParserService New Orange Money Formats', () {
    test('Parse SONABEL Cash Power SMS', () async {
      const sms = '''SONABEL
Abonne : DB 0008 0005 0004
Nom : BAKALA A IGNACE
No.Compteur: 37234112060
 Tsdaae: 228.90 FCFA 
 Tde: 146.20 FCFA 
TVA : 0.0F
Cout energie: 5624.9F
Energie payee: 73.1 Kwh
--------------------
CODE: 5535 1484 8916 9559 3075
--------------------
Frais: 150.0 FCFA
TXN ID : MP260708.1551.60778219''';

      final tx = await SmsParserService.parseSms(sms, 'Orange Money');
      
      expect(tx, isNotNull);
      expect(tx!.amount, 600000); // 6000.00 FCFA -> 600000 cents
      expect(tx.fees, 15000); // 150.0 FCFA -> 15000 cents
      expect(tx.type, 'expense');
      expect(tx.categoryId, 'electricity');
      expect(tx.description, contains('Code: 5535 1484 8916 9559 3075'));
      expect(tx.transactionId, 'MP260708.1551.60778219');
    });

    test('Parse Paiement Agent avec Frais et Taxe', () async {
      const sms = 'Votre paiement de 400.00 FCFA, Frais: 3.4783 FCFA, Taxe: 0.5217 FCFA a ACCEPTEUR GD LA NOUVELLE LAITERIE GADEYA FASO LA NOUVELLE LAITERIE GADEYA FASO a ete effectue avec succes. Votre solde est de : 9066.524 FCFA. Trans id: MP260715.1011.60753575.';

      final tx = await SmsParserService.parseSms(sms, 'Orange Money');

      expect(tx, isNotNull);
      expect(tx!.amount, 40000); // 400.00 FCFA
      expect(tx.fees, 348); // 3.4783 * 100 = 348 (rounded)
      expect(tx.type, 'expense');
      expect(tx.categoryId, 'general');
      expect(tx.description, contains('ACCEPTEUR GD LA NOUVELLE LAITERIE GADEYA FASO'));
      expect(tx.balanceAfter, 906652); // 9066.524 * 100
      expect(tx.transactionId, 'MP260715.1011.60753575');
    });

    test('Parse Paiement Agent classique (sans frais)', () async {
      const sms = 'Votre paiement de 900.00 FCFA a harouna kobre a ete effectue avec succes. Votre solde est de : 14989.524 FCFA. Trans id: MP260712.2013.45382333.';

      final tx = await SmsParserService.parseSms(sms, 'Orange Money');

      expect(tx, isNotNull);
      expect(tx!.amount, 90000); // 900.00 FCFA
      expect(tx.fees, 0);
      expect(tx.type, 'expense');
      expect(tx.categoryId, 'general');
      expect(tx.description, contains('harouna kobre'));
      expect(tx.balanceAfter, 1498952); // 14989.524 * 100
      expect(tx.transactionId, 'MP260712.2013.45382333');
    });

    test('Parse Réception d\'argent avec Frais/Taxes vides', () async {
      const sms = 'Vous avez recu 101.0 FCFA, Frais:  FCFA, Taxe:  FCFA du 06265730,ONVIEN JAMAL STEVE. Le solde de votre compte est de 9167.524 FCFA Trans ID: PP260715.1543.71358434. Flashez le QR CODE marchand avec Max it pour plus de facilite : https://onelink.to/nn64xw';

      final tx = await SmsParserService.parseSms(sms, 'Orange Money');

      expect(tx, isNotNull);
      expect(tx!.amount, 10100); // 101.0 FCFA
      expect(tx.fees, 0);
      expect(tx.type, 'income');
      expect(tx.categoryId, 'general');
      expect(tx.smsSenderPhone, '06265730');
      expect(tx.smsSenderName, 'ONVIEN JAMAL STEVE');
      expect(tx.balanceAfter, 916752); // 9167.524 * 100
      expect(tx.transactionId, 'PP260715.1543.71358434');
    });
  });
}
