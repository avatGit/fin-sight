import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import '../core/constants/app_colors.dart';
import 'routes.dart';

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final box = Hive.box('settings');
    final onboardingDone = box.get('onboardingDone', defaultValue: false);

    return MaterialApp(
      title: 'FinSight',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: const ColorScheme.dark(
          primary: AppColors.primary,
          secondary: AppColors.accent,
        ),
        useMaterial3: true,
      ),
      initialRoute: onboardingDone ? Routes.dashboard : Routes.onboarding,
      routes: Routes.routes,
    );
  }
}
