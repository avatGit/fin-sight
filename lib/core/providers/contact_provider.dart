import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../models/contact.dart';

final contactsProvider = StreamProvider<List<Contact>>((ref) {
  final box = Hive.box<Contact>('contacts');
  Stream<List<Contact>> watchContacts() async* {
    yield box.values.toList();
    await for (final _ in box.watch()) {
      yield box.values.toList();
    }
  }
  return watchContacts();
});
