import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../app/routes.dart';

class QuickStatsRow extends ConsumerWidget {
  final int totalIncome;
  final int totalExpense;

  const QuickStatsRow({
    super.key,
    required this.totalIncome,
    required this.totalExpense,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final savings = totalIncome - totalExpense;

    return Row(
      children: [
        Expanded(
          child: _StatCard(
            label: 'Revenus',
            amount: totalIncome,
            icon: Icons.trending_up_rounded,
            color: AppColors.success,
            onTap: () {
              ref.read(transactionTypeFilterProvider.notifier).state = 'income';
              Navigator.pushNamed(context, Routes.transactions);
            },
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _StatCard(
            label: 'Dépenses',
            amount: totalExpense,
            icon: Icons.trending_down_rounded,
            color: AppColors.danger,
            onTap: () {
              ref.read(transactionTypeFilterProvider.notifier).state = 'expense';
              Navigator.pushNamed(context, Routes.transactions);
            },
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: _StatCard(
            label: 'Épargne',
            amount: savings,
            icon: Icons.savings_outlined,
            color: AppColors.accent,
            onTap: () => Navigator.pushNamed(context, Routes.goals),
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final int amount;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _StatCard({
    required this.label,
    required this.amount,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.md,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: color.withValues(alpha: 0.15),
              width: 1,
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                label,
                style: AppTypography.bodyRegular.copyWith(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                Formatters.formatCents(amount.abs()),
                style: AppTypography.amountSmall.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: amount < 0 ? AppColors.danger : AppColors.textPrimary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
