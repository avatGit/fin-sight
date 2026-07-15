import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/finance_utils.dart';
import '../../core/providers/transaction_provider.dart';
import '../../core/providers/balance_provider.dart';
import '../../core/providers/settings_provider.dart';
import '../../core/providers/sms_provider.dart';
import '../../app/bottom_nav_bar.dart';
import '../../app/routes.dart';
import '../../shared/widgets/app_card.dart';
import '../goals/goals_screen.dart';

// Premium widgets
import 'widgets/hero_balance_card.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/quick_stats_row.dart';
import 'widgets/health_score_gauge.dart';
import 'widgets/expense_bars_card.dart';
import 'widgets/budget_preview_card.dart';
import 'widgets/goals_preview_card.dart';
import 'widgets/balance_evolution_card.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    _ensurePermissions();
  }

  Future<void> _ensurePermissions() async {
    final sms = await Permission.sms.status;
    final notif = await Permission.notification.status;
    if (sms.isDenied) await Permission.sms.request();
    if (notif.isDenied) await Permission.notification.request();
  }

  @override
  Widget build(BuildContext context) {
    final ref = this.ref;
    final asyncTransactions = ref.watch(transactionsProvider);
    final asyncBalances = ref.watch(balancesProvider);
    final filter = ref.watch(operatorFilterProvider);
    final pendingSms = ref.watch(pendingSmsProvider);
    final isScanning = ref.watch(smsScannerProvider);
    final asyncGoals = ref.watch(goalsProvider);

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

            final score = FinanceUtils.calculateHealthScore(transactions);
            final hasEnoughHistory = FinanceUtils.hasEnoughHistory(transactions);
            final anomalies = FinanceUtils.detectAnomalies(transactions);

            return RefreshIndicator(
              onRefresh: () => ref.read(smsScannerProvider.notifier).scan(),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildHeader(isScanning),
                    if (pendingSms.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.md),
                      _buildPendingSmsAlert(context, pendingSms.length),
                    ],
                    const SizedBox(height: AppSpacing.md),
                    _buildOperatorFilter(ref, filter),
                    const SizedBox(height: AppSpacing.lg),
                    HeroBalanceCard(
                      balances: asyncBalances.value ?? [],
                      transactions: transactions,
                      filter: filter,
                    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1),
                    const SizedBox(height: AppSpacing.md),
                    QuickStatsRow(
                      totalIncome: totalIncome,
                      totalExpense: totalExpense,
                    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1),
                    const SizedBox(height: AppSpacing.lg),
                    HealthScoreGauge(
                      score: score,
                      hasEnoughHistory: hasEnoughHistory,
                    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1),
                    const SizedBox(height: AppSpacing.lg),
                    BudgetPreviewCard(
                      totalIncome: totalIncome,
                      totalExpense: totalExpense,
                    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1),
                    const SizedBox(height: AppSpacing.lg),
                    asyncGoals.when(
                      data: (goalsList) => GoalsPreviewCard(goals: goalsList)
                          .animate()
                          .fadeIn(duration: 400.ms)
                          .slideY(begin: 0.1),
                      loading: () => const SizedBox.shrink(),
                      error: (_, _) => const SizedBox.shrink(),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    BalanceEvolutionCard(
                      transactions: transactions,
                      filter: filter,
                    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1),
                    const SizedBox(height: AppSpacing.lg),
                    ExpenseBarsCard(
                      transactions: monthTransactions,
                    ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.1),
                    if (anomalies.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.lg),
                      _buildAnomalyAlert(context, anomalies)
                          .animate()
                          .fadeIn(duration: 400.ms)
                          .slideY(begin: 0.1),
                    ],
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

  Widget _buildHeader(bool isScanning) {
    return DashboardHeader(isScanning: isScanning);
  }

  Widget _buildPendingSmsAlert(BuildContext context, int count) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, Routes.smsConfirmation),
      child: AppCard(
        color: AppColors.accent.withValues(alpha: 0.1),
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

  Widget _buildAnomalyAlert(BuildContext context, List<AnomalyResult> anomalies) {
    return AppCard(
      color: AppColors.warning.withValues(alpha: 0.08),
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.trending_up, color: AppColors.warning, size: 18),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Dépenses inhabituelles détectées',
                  style: AppTypography.bodyRegular.copyWith(
                    color: AppColors.warning,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          ...anomalies.map((a) => Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        a.transaction.description.isNotEmpty
                            ? a.transaction.description
                            : 'Dépense ${a.transaction.categoryId}',
                        style: AppTypography.bodyRegular.copyWith(fontSize: 12, color: AppColors.textPrimary),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          Formatters.formatCents(a.transaction.amount),
                          style: AppTypography.amountSmall.copyWith(fontSize: 12, color: AppColors.warning),
                        ),
                        Text(
                          '${a.ratio.toStringAsFixed(1)}x la moyenne',
                          style: AppTypography.bodyRegular.copyWith(fontSize: 10, color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ],
                ),
              )),
        ],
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
}
