import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_typography.dart';
import 'package:hive/hive.dart';
import '../../core/models/transaction.dart';
import '../../core/models/category.dart';
import '../../core/providers/transaction_provider.dart';
import '../../core/providers/settings_provider.dart';
import '../../core/utils/formatters.dart';
import '../../app/bottom_nav_bar.dart';
import '../../app/routes.dart';
import '../../shared/widgets/app_card.dart';


class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncTransactions = ref.watch(transactionsProvider);
    final filter = ref.watch(operatorFilterProvider);
    final typeFilter = ref.watch(transactionTypeFilterProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, ref, filter, typeFilter),
            _buildOperatorFilter(ref, filter),
            if (typeFilter != 'all') _buildTypeFilterChip(ref, typeFilter),
            Expanded(
              child: asyncTransactions.when(
                data: (transactions) {
                  final filteredTransactions = transactions.where((t) {
                    if (filter != 'all' && t.operator != filter) return false;
                    if (typeFilter == 'income' && t.type != 'income') return false;
                    if (typeFilter == 'expense' && t.type != 'expense') return false;
                    return true;
                  }).toList();

                  if (filteredTransactions.isEmpty) {
                    return const Center(
                      child: Text('Aucune transaction trouvée'),
                    );
                  }

                  // Sort by date descending
                  filteredTransactions.sort((a, b) => b.date.compareTo(a.date));

                  return ListView.separated(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    itemCount: filteredTransactions.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.sm),
                    itemBuilder: (context, index) {
                      final t = filteredTransactions[index];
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

  Widget _buildHeader(BuildContext context, WidgetRef ref, String currentFilter, String typeFilter) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Transactions', style: AppTypography.headingMedium),
        ],
      ),
    );
  }

  Widget _buildTypeFilterChip(WidgetRef ref, String typeFilter) {
    final label = typeFilter == 'income' ? 'Revenus' : 'Dépenses';
    return Padding(
      padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.sm),
      child: Align(
        alignment: Alignment.centerLeft,
        child: InputChip(
          label: Text('Filtre : $label'),
          deleteIcon: const Icon(Icons.close, size: 16),
          onDeleted: () => ref.read(transactionTypeFilterProvider.notifier).state = 'all',
          backgroundColor: AppColors.surface,
          labelStyle: AppTypography.bodyRegular.copyWith(
            color: AppColors.textPrimary,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _buildOperatorFilter(WidgetRef ref, String currentFilter) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      child: Row(
        children: [
          _filterChip(ref, 'Tout', 'all', currentFilter),
          const SizedBox(width: AppSpacing.sm),
          _filterChip(ref, 'Orange', 'orange', currentFilter),
          const SizedBox(width: AppSpacing.sm),
          _filterChip(ref, 'Moov', 'moov', currentFilter),
          const SizedBox(width: AppSpacing.sm),
          _filterChip(ref, 'Manuel', 'manual', currentFilter),
        ],
      ),
    );
  }

  Widget _filterChip(WidgetRef ref, String label, String value, String currentFilter) {
    final isSelected = currentFilter == value;
    return ChoiceChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          ref.read(operatorFilterProvider.notifier).state = value;
        }
      },
      backgroundColor: AppColors.surface,
      selectedColor: AppColors.accent,
      labelStyle: TextStyle(
        color: isSelected ? Colors.black : AppColors.textPrimary,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }
}

class _TransactionItem extends StatelessWidget {
  final Transaction transaction;

  const _TransactionItem({required this.transaction});

  @override
  Widget build(BuildContext context) {
    final isIncome = transaction.type == 'income';
    final box = Hive.box<Category>('categories');
    final category = box.get(transaction.categoryId);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (isIncome ? AppColors.success : AppColors.danger).withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            alignment: Alignment.center,
            child: Text(
              category?.icon ?? (isIncome ? '💰' : '💸'),
              style: const TextStyle(fontSize: 20),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        transaction.description.isEmpty
                            ? (category?.name ?? (isIncome ? 'Revenu' : 'Dépense'))
                            : transaction.description,
                        style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.bold),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    _operatorBadge(transaction.operator),
                  ],
                ),
                Row(
                  children: [
                    if (category != null && transaction.description.isNotEmpty) ...[
                      Text(category.name, style: AppTypography.bodyRegular.copyWith(fontSize: 11, color: AppColors.accent)),
                      const SizedBox(width: 6),
                      Container(width: 3, height: 3, decoration: const BoxDecoration(color: AppColors.textMuted, shape: BoxShape.circle)),
                      const SizedBox(width: 6),
                    ],
                    Text(
                      _formatDate(transaction.date),
                      style: AppTypography.bodyRegular.copyWith(fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${isIncome ? '+' : '-'} ${Formatters.formatCents(transaction.amount)}',
                style: AppTypography.amountSmall.copyWith(
                  color: isIncome ? AppColors.success : AppColors.danger,
                  fontSize: 14,
                ),
              ),
              Icon(
                isIncome ? Icons.arrow_downward : Icons.arrow_upward,
                size: 12,
                color: (isIncome ? AppColors.success : AppColors.danger).withValues(alpha: 0.5),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _operatorBadge(String op) {
    Color color;
    String label;
    if (op == 'orange') {
      color = AppColors.orangeMoney;
      label = 'Orange';
    } else if (op == 'moov') {
      color = AppColors.moovMoney;
      label = 'Moov';
    } else {
      color = AppColors.surfaceLight;
      label = 'Manuel';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: const TextStyle(color: Colors.white, fontSize: 8, fontWeight: FontWeight.bold),
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}
