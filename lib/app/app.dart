import 'package:flutter/material.dart';
import '../core/constants/app_colors.dart';
import 'routes.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'FinSight',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.primary,
          secondary: AppColors.accent,
        ),
        textTheme: const TextTheme(
          displayLarge: TextStyle(), // placeholders – actual styles via AppTypography
        ),
        useMaterial3: true,
      ),
      initialRoute: Routes.dashboard,
      routes: Routes.routes,
    );
  }
}
