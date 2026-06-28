import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_typography.dart';
import '../../core/models/transaction.dart';
import '../../core/providers/transaction_provider.dart';
import '../../core/utils/formatters.dart';
import '../../app/bottom_nav_bar.dart';
import '../../app/routes.dart';
import '../../shared/widgets/app_card.dart';

class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncTransactions = ref.watch(transactionsProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: asyncTransactions.when(
                data: (transactions) {
                  if (transactions.isEmpty) {
                    return const Center(
                      child: Text('Aucune transaction pour le moment'),
                    );
                  }

                  // Sort by date descending
                  final sortedTransactions = [...transactions];
                  sortedTransactions.sort((a, b) => b.date.compareTo(a.date));

                  return ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: sortedTransactions.length,
                    separatorBuilder: (_, __) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final t = sortedTransactions[index];
                      return _TransactionItem(transaction: t)
                          .animate()
                          .fadeIn(delay: (index * 50).ms, duration: 300.ms)
                          .slideX(begin: 0.1, end: 0);
                    },
                  );
                },
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, st) => Center(child: Text('Erreur: $e')),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.pushNamed(context, Routes.addTransaction),
        backgroundColor: AppColors.accent,
        child: const Icon(Icons.add, color: Colors.black),
      ),
      bottomNavigationBar:
          const BottomNavBar(currentRoute: Routes.transactions),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Transactions', style: AppTypography.headingMedium),
          // We could add filters here
        ],
      ),
    );
  }
}

class _TransactionItem extends StatelessWidget {
  final Transaction transaction;

  const _TransactionItem({Key? key, required this.transaction})
      : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.type == 'income';

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.sm),
            decoration: BoxDecoration(
              color: (isIncome ? AppColors.success : AppColors.danger)
                  .withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isIncome ? Icons.arrow_downward : Icons.arrow_upward,
              color: isIncome ? AppColors.success : AppColors.danger,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  transaction.description.isEmpty
                      ? (isIncome ? 'Revenu' : 'Dépense')
                      : transaction.description,
                  style: AppTypography.bodyRegular
                      .copyWith(color: AppColors.textPrimary),
                ),
                Text(
                  _formatDate(transaction.date),
                  style: AppTypography.bodyRegular.copyWith(fontSize: 12),
                ),
              ],
            ),
          ),
          Text(
            '${isIncome ? '+' : '-'} ${Formatters.formatCurrency(transaction.amount)}',
            style: AppTypography.amountSmall.copyWith(
              color: isIncome ? AppColors.success : AppColors.danger,
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    // Simple formatting, could use intl
    return '${date.day}/${date.month}/${date.year}';
  }
}
