import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app.dart';
import 'core/services/hive_service.dart';
import 'core/services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialise Hive and register adapters via HiveService
  await HiveService.init();

  // Initialize notifications
  await NotificationService.init();

  // Run the app inside Riverpod ProviderScope
  runApp(const ProviderScope(child: MyApp()));
}