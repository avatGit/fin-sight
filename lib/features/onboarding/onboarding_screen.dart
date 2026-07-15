import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../core/constants/app_spacing.dart';
import '../../shared/widgets/app_button.dart';
import '../../app/routes.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final _phoneController = TextEditingController();
  bool _useOrange = true;
  bool _useMoov = true;

  // Statuts des permissions
  bool _smsPerm = false;
  bool _notifPerm = false;
  bool _isRequestingPerms = false;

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
                physics: const NeverScrollableScrollPhysics(), // navigation via boutons uniquement
                onPageChanged: (i) => setState(() => _currentPage = i),
                children: [
                  _buildWelcome(),
                  _buildPhone(),
                  _buildOperators(),
                  _buildPermissions(),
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
          const Icon(Icons.account_balance_wallet, size: 80, color: AppColors.accent)
              .animate()
              .scale(duration: 600.ms),
          const SizedBox(height: AppSpacing.xl),
          Text(
            'Bienvenue sur FinSight',
            style: AppTypography.displayLarge.copyWith(fontSize: 28),
            textAlign: TextAlign.center,
          ),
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
            "Pour détecter tes achats d'unités Moov Money, nous avons besoin de ton numéro.",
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
          _operatorTile('Orange Money', AppColors.orangeMoney, _useOrange,
              (v) => setState(() => _useOrange = v!)),
          const SizedBox(height: AppSpacing.md),
          _operatorTile('Moov Money', AppColors.moovMoney, _useMoov,
              (v) => setState(() => _useMoov = v!)),
        ],
      ),
    );
  }

  Widget _buildPermissions() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.xxl),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: const Icon(Icons.security, size: 60, color: AppColors.accent)
                .animate()
                .scale(duration: 500.ms),
          ),
          const SizedBox(height: AppSpacing.xl),
          Center(
            child: Text(
              'Autorisations nécessaires',
              style: AppTypography.headingMedium,
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Center(
            child: Text(
              'FinSight a besoin de ces autorisations pour fonctionner.',
              style: AppTypography.bodyRegular.copyWith(color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: AppSpacing.xl),
          _permTile(
            icon: Icons.sms,
            title: 'Lecture des SMS',
            subtitle: 'Pour détecter automatiquement tes transactions Orange Money et Moov Money.',
            granted: _smsPerm,
          ),
          const SizedBox(height: AppSpacing.md),
          _permTile(
            icon: Icons.notifications,
            title: 'Notifications',
            subtitle: 'Pour t\'alerter en cas de dépense inhabituelle ou de solde bas.',
            granted: _notifPerm,
          ),
          const SizedBox(height: AppSpacing.xl),
          SizedBox(
            width: double.infinity,
            child: AppButton(
              text: _isRequestingPerms ? 'En attente...' : 'Accorder les autorisations',
              onPressed: _isRequestingPerms ? null : () { _requestPermissions(); },
              backgroundColor: AppColors.accent,
            ),
          ),
          if (_smsPerm && _notifPerm) ...[
            const SizedBox(height: AppSpacing.md),
            Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle, color: AppColors.success, size: 20),
                  const SizedBox(width: 6),
                  Text(
                    'Tout est prêt !',
                    style: AppTypography.bodyRegular.copyWith(color: AppColors.success),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _permTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool granted,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: granted ? AppColors.success : AppColors.surfaceLight,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: granted ? AppColors.success : AppColors.textSecondary, size: 28),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: AppTypography.bodyRegular.copyWith(
                        color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: AppTypography.bodyRegular.copyWith(
                        color: AppColors.textSecondary, fontSize: 12)),
              ],
            ),
          ),
          Icon(
            granted ? Icons.check_circle : Icons.radio_button_unchecked,
            color: granted ? AppColors.success : AppColors.textMuted,
          ),
        ],
      ),
    );
  }

  Widget _operatorTile(String name, Color color, bool value, Function(bool?) onChanged) {
    return Container(
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(12)),
      child: CheckboxListTile(
        title: Text(name,
            style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary)),
        value: value,
        onChanged: onChanged,
        activeColor: color,
        checkColor: Colors.white,
      ),
    );
  }

  Widget _buildFooter() {
    final bool isLastPage = _currentPage == 3;
    final bool canFinish = isLastPage && _smsPerm;

    return Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (_currentPage > 0)
            TextButton(
              onPressed: () =>
                  _pageController.previousPage(duration: 300.ms, curve: Curves.easeInOut),
              child: const Text('Retour',
                  style: TextStyle(color: AppColors.textSecondary)),
            )
          else
            const SizedBox.shrink(),
          // Indicateurs de pages
          Row(
            children: List.generate(4, (i) => AnimatedContainer(
              duration: 250.ms,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: _currentPage == i ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: _currentPage == i ? AppColors.accent : AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(3),
              ),
            )),
          ),
          AppButton(
            text: isLastPage ? 'Commencer' : 'Suivant',
            isFullWidth: false,
            onPressed: isLastPage
                ? (canFinish ? () { _completeOnboarding(); } : null)
                : () => _pageController.nextPage(duration: 300.ms, curve: Curves.easeInOut),
          ),
        ],
      ),
    );
  }

  Future<void> _requestPermissions() async {
    setState(() => _isRequestingPerms = true);
    try {
      final smsStatus = await Permission.sms.request();
      final notifStatus = await Permission.notification.request();
      setState(() {
        _smsPerm = smsStatus.isGranted;
        _notifPerm = notifStatus.isGranted;
      });
    } finally {
      setState(() => _isRequestingPerms = false);
    }
  }

  void _completeOnboarding() async {
    final sBox = Hive.box('settings');
    await sBox.put('userPhone', _phoneController.text);
    await sBox.put('useOrange', _useOrange);
    await sBox.put('useMoov', _useMoov);
    await sBox.put('onboardingDone', true);

    if (mounted) {
      Navigator.pushReplacementNamed(context, Routes.dashboard);
    }
  }
}
