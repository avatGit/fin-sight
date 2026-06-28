import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/models/transaction.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/providers/transaction_provider.dart';
import '../../app/bottom_nav_bar.dart';
import '../../app/routes.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncTransactions = ref.watch(transactionsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: asyncTransactions.when(
          data: (transactions) {
            final now = DateTime.now();
            final monthStart = DateTime(now.year, now.month);
            final monthTransactions = transactions.where((t) => t.date.isAfter(monthStart)).toList();

            final totalIncome = monthTransactions
                .where((t) => t.type == 'income')
                .fold(0.0, (sum, t) => sum + t.amount);
            final totalExpense = monthTransactions
                .where((t) => t.type == 'expense')
                .fold(0.0, (sum, t) => sum + t.amount);
            final net = totalIncome - totalExpense;

            return SingleChildScrollView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Résumé du mois', style: AppTypography.headingMedium)
                      .animate()
                      .fadeIn(duration: 300.ms)
                      .slideY(begin: 0.2, end: 0),
                  const SizedBox(height: AppSpacing.md),
                  _summaryCard('Revenus', totalIncome, AppColors.success)
                      .animate()
                      .fadeIn(delay: 100.ms, duration: 300.ms)
                      .slideY(begin: 0.2, end: 0),
                  const SizedBox(height: AppSpacing.sm),
                  _summaryCard('Dépenses', totalExpense, AppColors.danger)
                      .animate()
                      .fadeIn(delay: 200.ms, duration: 300.ms)
                      .slideY(begin: 0.2, end: 0),
                  const SizedBox(height: AppSpacing.sm),
                  _summaryCard('Solde net', net,
                          net >= 0 ? AppColors.success : AppColors.danger)
                      .animate()
                      .fadeIn(delay: 300.ms, duration: 300.ms)
                      .slideY(begin: 0.2, end: 0),
                ],
              ),
            );
          },
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) => Center(child: Text('Erreur: $e')),
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentRoute: Routes.dashboard),
    );
  }

  Widget _summaryCard(String title, double amount, Color color) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Colors.black45,
            blurRadius: 6,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: AppTypography.bodyRegular
                  .copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: AppSpacing.xs),
          Text(
            Formatters.formatCurrency(amount),
            style: AppTypography.amountLarge.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}
