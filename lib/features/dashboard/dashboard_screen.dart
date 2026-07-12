import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../core/models/transaction.dart';
import '../../core/models/category.dart';
import '../../core/models/wallet_balance.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/finance_utils.dart';
import '../../core/providers/transaction_provider.dart';
import '../../core/providers/balance_provider.dart';
import '../../core/providers/settings_provider.dart';
import '../../app/bottom_nav_bar.dart';
import '../../app/routes.dart';
import '../../shared/widgets/app_card.dart';
import '../../shared/widgets/app_button.dart';

import '../../core/providers/sms_provider.dart';

import '../settings/settings_screen.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncTransactions = ref.watch(transactionsProvider);
    final asyncBalances = ref.watch(balancesProvider);
    final filter = ref.watch(operatorFilterProvider);
    final pendingSms = ref.watch(pendingSmsProvider);
    final isScanning = ref.watch(smsScannerProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: asyncTransactions.when(
          data: (transactions) {
            final filteredTransactions = transactions.where((t) {
              if (filter == 'all') return true;
              return t.operator == filter;
            }).toList();

            final now = DateTime.now();
            final monthStart = DateTime(now.year, now.month);
            final monthTransactions = filteredTransactions.where((t) => t.date.isAfter(monthStart)).toList();

            final int totalIncome = monthTransactions
                .where((t) => t.type == 'income')
                .fold(0, (sum, t) => sum + t.amount);
            final int totalExpense = monthTransactions
                .where((t) => t.type == 'expense')
                .fold(0, (sum, t) => sum + t.amount);
            final int net = totalIncome - totalExpense;

            final score = FinanceUtils.calculateHealthScore(transactions);
            final hasEnoughHistory = FinanceUtils.hasEnoughHistory(transactions);

            return RefreshIndicator(
              onRefresh: () => ref.read(smsScannerProvider.notifier).scan(),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(context, isScanning),
                    if (pendingSms.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      _buildPendingSmsAlert(context, pendingSms.length),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    _buildOperatorFilter(ref, filter),
                    const SizedBox(height: AppSpacing.lg),
                  _buildBalances(asyncBalances, filter),
                  const SizedBox(height: AppSpacing.lg),
                  _buildHealthScore(score, hasEnoughHistory)
                      .animate()
                      .fadeIn(duration: 400.ms)
                      .scale(delay: 100.ms),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    children: [
                      Expanded(child: _summaryCard('Revenus', totalIncome, AppColors.success)),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(child: _summaryCard('Dépenses', totalExpense, AppColors.danger)),
                    ],
                  ).animate().fadeIn(delay: 200.ms).slideY(begin: 0.1),
                  const SizedBox(height: AppSpacing.sm),
                  _summaryCard('Solde net', net, net >= 0 ? AppColors.success : AppColors.danger)
                      .animate()
                      .fadeIn(delay: 250.ms)
                      .slideY(begin: 0.1),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Évolution du solde', style: AppTypography.headingMedium),
                  const SizedBox(height: AppSpacing.md),
                  _buildBalanceChart(transactions, filter),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Répartition des dépenses', style: AppTypography.headingMedium),
                  const SizedBox(height: AppSpacing.md),
                  _buildExpenseChart(monthTransactions)
                      .animate()
                      .fadeIn(delay: 300.ms),
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    text: 'Voir mes objectifs d\'épargne',
                    backgroundColor: AppColors.surface,
                    textColor: AppColors.accent,
                    onPressed: () => Navigator.pushNamed(context, Routes.goals),
                  ).animate().fadeIn(delay: 400.ms),
                  const SizedBox(height: AppSpacing.xxl),
                ],
              ),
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

  Widget _buildHeader(BuildContext context, bool isScanning) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Bonjour,', style: AppTypography.bodyRegular),
            Text('Tableau de bord', style: AppTypography.displayLarge.copyWith(fontSize: 24)),
          ],
        ),
        Row(
          children: [
            if (isScanning)
              const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.accent)),
            IconButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              ),
              icon: const Icon(Icons.settings_outlined, color: AppColors.textPrimary),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPendingSmsAlert(BuildContext context, int count) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, Routes.smsConfirmation),
      child: AppCard(
        color: AppColors.accent.withOpacity(0.1),
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: [
            const Icon(Icons.sms_outlined, color: AppColors.accent),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Text(
                '$count nouveau(x) SMS détecté(s). Appuie pour confirmer.',
                style: AppTypography.bodyRegular.copyWith(color: AppColors.accent, fontWeight: FontWeight.bold),
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.accent),
          ],
        ),
      ),
    );
  }

  Widget _buildOperatorFilter(WidgetRef ref, String currentFilter) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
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

  Widget _buildBalances(AsyncValue<List<WalletBalance>> asyncBalances, String filter) {
    return asyncBalances.when(
      data: (balances) {
        final filtered = balances.where((b) => filter == 'all' || b.operator == filter).toList();
        if (filtered.isEmpty) return const SizedBox.shrink();

        return Column(
          children: filtered.map((b) => _balanceCard(b)).toList(),
        );
      },
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
    );
  }

  Widget _balanceCard(WalletBalance balance) {
    final isOrange = balance.operator == 'orange';
    final hasCoffre = balance.coffreBalance != null && balance.coffreBalance! > 0;
    final total = balance.normalBalance + (balance.coffreBalance ?? 0);

    return AppCard(
      color: isOrange ? AppColors.orangeMoney.withOpacity(0.1) : AppColors.moovMoney.withOpacity(0.1),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isOrange ? 'Orange Money' : 'Moov Money',
                style: AppTypography.headingMedium.copyWith(fontSize: 16),
              ),
              const Icon(Icons.account_balance_wallet_outlined, size: 16),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          if (hasCoffre) ...[
            Text('Solde principal: ${Formatters.formatCents(balance.normalBalance)}', style: AppTypography.bodyRegular),
            Text('Coffre Fort: ${Formatters.formatCents(balance.coffreBalance!)}', style: AppTypography.bodyRegular),
            const Divider(),
            Text('Total: ${Formatters.formatCents(total)}', style: AppTypography.amountSmall.copyWith(color: AppColors.accent)),
          ] else
            Text(Formatters.formatCents(balance.normalBalance), style: AppTypography.amountLarge.copyWith(fontSize: 24)),
        ],
      ),
    );
  }

  Widget _buildHealthScore(int score, bool hasEnoughHistory) {
    if (!hasEnoughHistory) {
      return AppCard(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Santé Financière', style: AppTypography.headingMedium),
                const Icon(Icons.info_outline, color: AppColors.textSecondary, size: 20),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Pas encore assez de données — continue à enregistrer tes transactions, ton score apparaîtra bientôt.',
              textAlign: TextAlign.center,
              style: AppTypography.bodyRegular.copyWith(color: AppColors.textSecondary, fontSize: 14),
            ),
          ],
        ),
      );
    }

    final label = FinanceUtils.getHealthLabel(score);
    Color scoreColor;
    if (score < 40) scoreColor = AppColors.danger;
    else if (score < 70) scoreColor = AppColors.warning;
    else if (score < 90) scoreColor = AppColors.success;
    else scoreColor = AppColors.accent;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Santé Financière', style: AppTypography.headingMedium),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: scoreColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: scoreColor.withOpacity(0.3)),
                ),
                child: Text('$score/100', style: AppTypography.amountSmall.copyWith(color: scoreColor, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LinearProgressIndicator(
            value: score / 100,
            backgroundColor: AppColors.surfaceLight,
            color: scoreColor,
            borderRadius: BorderRadius.circular(4),
            minHeight: 8,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(label, style: AppTypography.bodyRegular.copyWith(color: scoreColor, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildBalanceChart(List<Transaction> transactions, String filter) {
    // AGENTS.md rules for history
    final operators = filter == 'all' ? ['orange', 'moov'] : [filter];
    final List<LineChartBarData> lines = [];

    for (var op in operators) {
      if (op == 'manual') continue;
      final relevant = transactions
          .where((t) => t.operator == op && t.balanceAfter != null)
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));

      if (relevant.length < 2) continue;

      final Map<int, int> dayToBalance = {};
      for (final t in relevant) {
        final dayKey = DateTime(t.date.year, t.date.month, t.date.day).millisecondsSinceEpoch;
        dayToBalance[dayKey] = t.balanceAfter!;
      }

      final spots = dayToBalance.entries
          .map((e) => FlSpot(e.key.toDouble(), e.value / 100))
          .toList()
        ..sort((a, b) => a.x.compareTo(b.x));

      lines.add(LineChartBarData(
        spots: spots,
        isCurved: true,
        color: op == 'orange' ? AppColors.orangeMoney : AppColors.moovMoney,
        barWidth: 3,
        dotData: const FlDotData(show: false),
        belowBarData: BarAreaData(show: true, color: (op == 'orange' ? AppColors.orangeMoney : AppColors.moovMoney).withOpacity(0.1)),
      ));
    }

    if (lines.isEmpty) {
      return const AppCard(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: Text('Pas encore assez de données pour afficher l\'historique', textAlign: TextAlign.center, style: TextStyle(fontSize: 12))),
      );
    }

    return SizedBox(
      height: 200,
      child: LineChart(LineChartData(
        lineBarsData: lines,
        titlesData: const FlTitlesData(show: false),
        gridData: const FlGridData(show: false),
        borderData: FlBorderData(show: false),
      )),
    );
  }

  Widget _buildExpenseChart(List<Transaction> transactions) {
    final expenses = transactions.where((t) => t.type == 'expense').toList();
    if (expenses.isEmpty) return const AppCard(padding: EdgeInsets.all(AppSpacing.xl), child: Center(child: Text('Aucune dépense ce mois-ci')));

    final categoryTotals = <String, int>{};
    for (var t in expenses) {
      categoryTotals[t.categoryId] = (categoryTotals[t.categoryId] ?? 0) + t.amount;
    }

    final box = Hive.box<Category>('categories');
    final sections = categoryTotals.entries.map((e) {
      final cat = box.get(e.key);
      final color = cat != null ? Color(int.parse(cat.color.replaceFirst('#', '0xFF'))) : Colors.grey;
      return PieChartSectionData(value: e.value.toDouble(), title: '', radius: 40, color: color);
    }).toList();

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          SizedBox(height: 140, width: 140, child: PieChart(PieChartData(sections: sections, sectionsSpace: 4, centerSpaceRadius: 30))),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: categoryTotals.entries.take(4).map((e) {
                final cat = box.get(e.key);
                final color = cat != null ? Color(int.parse(cat.color.replaceFirst('#', '0xFF'))) : Colors.grey;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Row(
                    children: [
                      Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
                      const SizedBox(width: 8),
                      Expanded(child: Text(cat?.name ?? 'Autre', style: AppTypography.bodyRegular.copyWith(fontSize: 12), overflow: TextOverflow.ellipsis)),
                      Text(Formatters.formatCents(e.value), style: AppTypography.amountSmall.copyWith(fontSize: 12)),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _summaryCard(String title, int amount, Color color) {
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.bodyRegular.copyWith(fontSize: 12)),
          const SizedBox(height: 4),
          FittedBox(child: Text(Formatters.formatCents(amount), style: AppTypography.amountSmall.copyWith(color: color))),
        ],
      ),
    );
  }
}
