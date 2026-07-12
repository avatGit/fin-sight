import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../core/constants/app_spacing.dart';
import '../../shared/widgets/app_button.dart';
import '../../app/routes.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({Key? key}) : super(key: key);

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final _phoneController = TextEditingController();
  bool _useOrange = true;
  bool _useMoov = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageController,
                onPageChanged: (i) => setState(() => _currentPage = i),
                children: [
                  _buildWelcome(),
                  _buildPhone(),
                  _buildOperators(),
                ],
              ),
            ),
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcome() {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.account_balance_wallet, size: 80, color: AppColors.accent).animate().scale(duration: 600.ms),
          const SizedBox(height: AppSpacing.xl),
          Text('Bienvenue sur FinSight', style: AppTypography.displayLarge.copyWith(fontSize: 28), textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'FinSight suit automatiquement tes transactions Orange Money et Moov Money.\n\nNote : Les paiements en liquide ne sont pas inclus.',
            style: AppTypography.bodyRegular,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPhone() {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.phone_android, size: 60, color: AppColors.moovMoney),
          const SizedBox(height: AppSpacing.xl),
          Text('Ton numéro Moov', style: AppTypography.headingMedium, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Pour détecter tes achats d\'unités Moov Money, nous avons besoin de ton numéro.',
            style: AppTypography.bodyRegular,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.xl),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            maxLength: 8,
            style: AppTypography.amountSmall,
            decoration: const InputDecoration(
              hintText: 'ex: 70XXXXXX',
              counterStyle: TextStyle(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOperators() {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.check_circle_outline, size: 60, color: AppColors.primaryLight),
          const SizedBox(height: AppSpacing.xl),
          Text('Opérateurs utilisés', style: AppTypography.headingMedium),
          const SizedBox(height: AppSpacing.xl),
          _operatorTile('Orange Money', AppColors.orangeMoney, _useOrange, (v) => setState(() => _useOrange = v!)),
          const SizedBox(height: AppSpacing.md),
          _operatorTile('Moov Money', AppColors.moovMoney, _useMoov, (v) => setState(() => _useMoov = v!)),
        ],
      ),
    );
  }

  Widget _operatorTile(String name, Color color, bool value, Function(bool?) onChanged) {
    return Container(
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
      child: CheckboxListTile(
        title: Text(name, style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary)),
        value: value,
        onChanged: onChanged,
        activeColor: color,
        checkColor: Colors.white,
      ),
    );
  }

  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (_currentPage > 0)
            TextButton(
              onPressed: () => _pageController.previousPage(duration: 300.ms, curve: Curves.easeInOut),
              child: const Text('Retour', style: TextStyle(color: AppColors.textSecondary)),
            )
          else
            const SizedBox.shrink(),
          AppButton(
            text: _currentPage == 2 ? 'Commencer' : 'Suivant',
            isFullWidth: false,
            onPressed: () {
              if (_currentPage < 2) {
                _pageController.nextPage(duration: 300.ms, curve: Curves.easeInOut);
              } else {
                _completeOnboarding();
              }
            },
          ),
        ],
      ),
    );
  }

  void _completeOnboarding() async {
    final sBox = Hive.box('settings'); // Generic box for strings/bools
    
    await sBox.put('userPhone', _phoneController.text);
    await sBox.put('useOrange', _useOrange);
    await sBox.put('useMoov', _useMoov);
    await sBox.put('onboardingDone', true);
    
    if (mounted) {
      Navigator.pushReplacementNamed(context, Routes.dashboard);
    }
  }
}
