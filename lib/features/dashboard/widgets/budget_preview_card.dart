import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_card.dart';

class BudgetPreviewCard extends StatelessWidget {
  final int totalIncome;
  final int totalExpense;

  const BudgetPreviewCard({
    super.key,
    required this.totalIncome,
    required this.totalExpense,
  });

  @override
  Widget build(BuildContext context) {
    // Standard estimated budget default of 50 000 FCFA (5 000 000 cents), or totalIncome if larger
    final int estimatedBudget = totalIncome > 5000000 ? totalIncome : 5000000;
    final double ratio = totalExpense / estimatedBudget;
    final progress = ratio.clamp(0.0, 1.0);

    Color budgetColor;
    String statusMessage;
    if (ratio < 0.70) {
      budgetColor = AppColors.success;
      statusMessage = 'Budget maîtrisé 👍';
    } else if (ratio < 0.90) {
      budgetColor = AppColors.warning;
      statusMessage = 'Attention, budget presque atteint ⚠️';
    } else {
      budgetColor = AppColors.danger;
      statusMessage = 'Budget dépassé ou critique 🚨';
    }

    final int remaining = estimatedBudget - totalExpense;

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
                  const Icon(Icons.wallet, color: AppColors.primaryLight, size: 22),
                  const SizedBox(width: 8),
                  Text('Budget du Mois', style: AppTypography.headingMedium),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: budgetColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  statusMessage,
                  style: AppTypography.bodyRegular.copyWith(
                    color: budgetColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Budget Estimé',
                    style: AppTypography.bodyRegular.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    Formatters.formatCents(estimatedBudget),
                    style: AppTypography.amountSmall.copyWith(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    remaining >= 0 ? 'Reste à dépenser' : 'Dépassement',
                    style: AppTypography.bodyRegular.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    Formatters.formatCents(remaining.abs()),
                    style: AppTypography.amountSmall.copyWith(
                      color: remaining >= 0 ? AppColors.textPrimary : AppColors.danger,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Stack(
            children: [
              Container(
                height: 8,
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              FractionallySizedBox(
                widthFactor: progress,
                child: Container(
                  height: 8,
                  decoration: BoxDecoration(
                    color: budgetColor,
                    borderRadius: BorderRadius.circular(4),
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
                'Dépensé : ${Formatters.formatCents(totalExpense)}',
                style: AppTypography.bodyRegular.copyWith(fontSize: 11, color: AppColors.textSecondary),
              ),
              Text(
                '${(ratio * 100).toStringAsFixed(0)}% utilisé',
                style: AppTypography.bodyRegular.copyWith(
                  fontSize: 11,
                  color: budgetColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
