import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/models/goal.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../app/routes.dart';

class GoalsPreviewCard extends StatelessWidget {
  final List<Goal> goals;

  const GoalsPreviewCard({
    super.key,
    required this.goals,
  });

  @override
  Widget build(BuildContext context) {
    final incompleteGoals = goals.where((g) => !g.isCompleted).toList();

    if (incompleteGoals.isEmpty) {
      return AppCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.track_changes, color: AppColors.accent, size: 22),
                const SizedBox(width: 8),
                Text('Objectif d\'Épargne', style: AppTypography.headingMedium),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Aucun objectif actif. Définis un projet d\'épargne (moto, commerce, imprévus) pour rester motivé !',
              style: AppTypography.bodyRegular.copyWith(fontSize: 13),
            ),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton(
              onPressed: () => Navigator.pushNamed(context, Routes.goals),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.accent),
                foregroundColor: AppColors.accent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(vertical: 12),
              ),
              child: const Text('Créer mon premier objectif'),
            ),
          ],
        ),
      );
    }

    // Sort incomplete goals by percentage of completion descending
    incompleteGoals.sort((a, b) {
      final pctA = a.savedAmount / a.targetAmount;
      final pctB = b.savedAmount / b.targetAmount;
      return pctB.compareTo(pctA);
    });

    final targetGoal = incompleteGoals.first;
    final progress = (targetGoal.savedAmount / targetGoal.targetAmount).clamp(0.0, 1.0);
    final percentageString = '${(progress * 100).toStringAsFixed(0)}%';

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.track_changes, color: AppColors.accent, size: 22),
                  const SizedBox(width: 8),
                  Text('Objectif d\'Épargne', style: AppTypography.headingMedium),
                ],
              ),
              InkWell(
                onTap: () => Navigator.pushNamed(context, Routes.goals),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Gérer',
                      style: AppTypography.bodyRegular.copyWith(
                        color: AppColors.accent,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.accent, size: 16),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      targetGoal.name,
                      style: AppTypography.bodyRegular.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Objectif le plus proche',
                      style: AppTypography.bodyRegular.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                percentageString,
                style: AppTypography.amountSmall.copyWith(
                  color: AppColors.accent,
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Stack(
            children: [
              Container(
                height: 10,
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(5),
                ),
              ),
              FractionallySizedBox(
                widthFactor: progress,
                child: Container(
                  height: 10,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppColors.accent, AppColors.accentLight],
                    ),
                    borderRadius: BorderRadius.circular(5),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.accent.withValues(alpha: 0.3),
                        blurRadius: 4,
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ).animate().fadeIn(duration: 1000.ms).slideX(begin: -0.1),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Épargné : ${Formatters.formatCents(targetGoal.savedAmount)}',
                style: AppTypography.bodyRegular.copyWith(fontSize: 12, color: AppColors.textSecondary),
              ),
              Text(
                'Cible : ${Formatters.formatCents(targetGoal.targetAmount)}',
                style: AppTypography.bodyRegular.copyWith(fontSize: 12, color: AppColors.textSecondary),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
