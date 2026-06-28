import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app/app.dart';
import 'core/services/hive_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialise Hive and register adapters via HiveService
  await HiveService.init();

  // Run the app inside Riverpod ProviderScope
  runApp(const ProviderScope(child: MyApp()));
}
