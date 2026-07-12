import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/transaction.dart';
import '../services/sms_parser_service.dart';
import 'package:permission_handler/permission_handler.dart';

final pendingSmsProvider = StateProvider<List<Transaction>>((ref) => []);

class SmsScannerNotifier extends StateNotifier<bool> {
  SmsScannerNotifier(this.ref) : super(false);
  final Ref ref;

  Future<void> scan() async {
    state = true;
    try {
      final status = await Permission.sms.request();
      if (status.isGranted) {
        final newTxs = await SmsParserService.scanNewSms();
        ref.read(pendingSmsProvider.notifier).state = newTxs;
      }
    } finally {
      state = false;
    }
  }
}

final smsScannerProvider = StateNotifierProvider<SmsScannerNotifier, bool>((ref) {
  return SmsScannerNotifier(ref);
});
