import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:hive/hive.dart';
import '../utils/formatters.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await _notificationsPlugin.initialize(initializationSettings);
  }

  static Future<void> sendNotification({
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'fin_sight_alerts',
      'Alertes FinSight',
      channelDescription: 'Notifications pour solde bas et alertes financières',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
    );
    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);
    await _notificationsPlugin.show(
      0,
      title,
      body,
      platformChannelSpecifics,
    );
  }

  static void checkBalanceAlert(String operator, int newBalance) {
    final settingsBox = Hive.box('settings');
    final bool alertsEnabled = settingsBox.get('alerts_enabled', defaultValue: true);
    if (!alertsEnabled) return;

    final thresholdKey = 'alert_threshold_$operator';
    final threshold = settingsBox.get(thresholdKey, defaultValue: 100000);

    if (newBalance < threshold && newBalance >= 0) {
      sendNotification(
        title: 'Solde bas — ${operator == 'orange' ? 'Orange Money' : 'Moov Money'}',
        body: 'Ton solde est de ${Formatters.formatCents(newBalance)}. Pense à recharger.',
      );
    }
  }
}
