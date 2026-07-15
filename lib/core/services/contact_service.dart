import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import 'package:collection/collection.dart';
import '../models/contact.dart';

class ContactService {
  static Box<Contact> get contactsBox => Hive.box<Contact>('contacts');

  // Normaliser un numéro burkinabè vers 8 chiffres
  // "22670123456" → "70123456"
  static String normalizePhone(String raw) {
    String digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('226') && digits.length == 11) {
      return digits.substring(3);
    }
    if (digits.length == 8) return digits;
    return digits; // retourner tel quel si format inconnu
  }

  // Title Case conversion: "DJENEBA DIABATE" → "Djeneba Diabate"
  static String toTitleCase(String text) {
    if (text.isEmpty) return text;
    return text.split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1).toLowerCase();
    }).join(' ');
  }

  // Inférence du type de contact à partir du contexte SMS
  static String inferContactType(String? smsContactType) {
    switch (smsContactType) {
      case 'agent':
        return 'agent';
      case 'merchant':
        return 'merchant';
      case 'person':
      default:
        return 'person';
    }
  }

  // Chercher un contact existant par numéro, créer si absent
  static Future<Contact> findOrCreateContact({
    required String name,
    required String rawNumber,
    required String? smsContactType,
    required String operator,
  }) async {
    final normalized = normalizePhone(rawNumber);
    final contactType = inferContactType(smsContactType);

    // Chercher dans la box contacts si un contact a ce numéro dans knownNumbers
    final existing = contactsBox.values.firstWhereOrNull(
      (c) => c.knownNumbers.contains(normalized),
    );

    if (existing != null) {
      existing.lastSeen = DateTime.now();
      // Ajouter l'opérateur si nouveau
      if (existing.operator != operator && existing.operator != 'both') {
        existing.operator = 'both';
      }
      await existing.save();
      return existing;
    }

    // Créer un nouveau contact
    final contact = Contact(
      id: const Uuid().v4(),
      name: toTitleCase(name),
      knownNumbers: [normalized],
      contactType: contactType,
      operator: operator,
      note: null,
      firstSeen: DateTime.now(),
      lastSeen: DateTime.now(),
      isArchived: false,
    );
    
    await contactsBox.put(contact.id, contact);
    return contact;
  }

  static List<Contact> getContactsByType(String type) {
    return contactsBox.values
        .where((c) => c.contactType == type && !c.isArchived)
        .toList()
      ..sort((a, b) => b.lastSeen.compareTo(a.lastSeen));
  }

  static Future<void> archiveContact(String id) async {
    final contact = contactsBox.get(id);
    if (contact != null) {
      contact.isArchived = true;
      await contact.save();
    }
  }
}
