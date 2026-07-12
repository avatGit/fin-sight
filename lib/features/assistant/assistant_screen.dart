import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../app/bottom_nav_bar.dart';
import '../../app/routes.dart';

class AssistantScreen extends StatelessWidget {
  const AssistantScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.smart_toy_outlined, size: 64, color: AppColors.accent),
              const SizedBox(height: 16),
              Text('Assistant IA', style: AppTypography.headingMedium),
              const SizedBox(height: 8),
              Text('Bientôt disponible...', style: AppTypography.bodyRegular),
            ],
          ),
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentRoute: Routes.assistant),
    );
  }
}
