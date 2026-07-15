import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/models/wallet_balance.dart';
import '../../../core/models/transaction.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';

class HeroBalanceCard extends StatelessWidget {
  final List<WalletBalance> balances;
  final List<Transaction> transactions;
  final String filter;

  const HeroBalanceCard({
    super.key,
    required this.balances,
    required this.transactions,
    this.filter = 'all',
  });

  @override
  Widget build(BuildContext context) {
    final orangeBalance = balances.firstWhere(
      (b) => b.operator == 'orange',
      orElse: () => WalletBalance(operator: 'orange', normalBalance: 0, lastUpdated: DateTime.now()),
    );
    final moovBalance = balances.firstWhere(
      (b) => b.operator == 'moov',
      orElse: () => WalletBalance(operator: 'moov', normalBalance: 0, lastUpdated: DateTime.now()),
    );

    final totalOrange = orangeBalance.normalBalance + (orangeBalance.coffreBalance ?? 0);
    final totalMoov = moovBalance.normalBalance + (moovBalance.coffreBalance ?? 0);
    final totalConsolidated = totalOrange + totalMoov;

    final int displayedBalance;
    final String balanceLabel;
    if (filter == 'orange') {
      displayedBalance = totalOrange;
      balanceLabel = 'SOLDE ORANGE MONEY';
    } else if (filter == 'moov') {
      displayedBalance = totalMoov;
      balanceLabel = 'SOLDE MOOV MONEY';
    } else if (filter == 'manual') {
      displayedBalance = balances.firstWhere(
        (b) => b.operator == 'manual',
        orElse: () => WalletBalance(operator: 'manual', normalBalance: 0, lastUpdated: DateTime.now()),
      ).normalBalance;
      balanceLabel = 'SOLDE COMPTE MANUEL';
    } else {
      displayedBalance = totalConsolidated;
      balanceLabel = 'SOLDE GLOBAL CONSOLIDÉ';
    }

    final sparklineSpots = _getSparklineSpots();

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppColors.accentLight, AppColors.accent],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.accent.withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.accentLight,
                AppColors.accent,
              ],
            ),
          ),
          child: Stack(
            children: [
              if (sparklineSpots.length >= 2)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 85,
                  child: IgnorePointer(
                    child: LineChart(
                      LineChartData(
                        lineBarsData: [
                          LineChartBarData(
                            spots: sparklineSpots,
                            isCurved: true,
                            color: AppColors.primaryDark.withValues(alpha: 0.35),
                            barWidth: 2.5,
                            dotData: const FlDotData(show: false),
                            belowBarData: BarAreaData(
                              show: true,
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  AppColors.primaryDark.withValues(alpha: 0.12),
                                  AppColors.primaryDark.withValues(alpha: 0.0),
                                ],
                              ),
                            ),
                          ),
                        ],
                        titlesData: const FlTitlesData(show: false),
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        minX: sparklineSpots.first.x,
                        maxX: sparklineSpots.last.x,
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: AppColors.primaryDark,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Flexible(
                                    child: Text(
                                      balanceLabel,
                                      style: AppTypography.bodyRegular.copyWith(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primaryDark.withValues(alpha: 0.75),
                                        letterSpacing: 1.0,
                                      ),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              TweenAnimationBuilder<double>(
                                tween: Tween<double>(
                                  begin: 0,
                                  end: displayedBalance / 100.0,
                                ),
                                duration: 1200.ms,
                                curve: Curves.easeOutCubic,
                                builder: (context, value, _) {
                                  return Text(
                                    Formatters.formatCents((value * 100).round()),
                                    style: AppTypography.amountLarge.copyWith(
                                      fontSize: 30,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primaryDark,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primaryDark.withValues(alpha: 0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.account_balance_wallet,
                            color: AppColors.primaryDark,
                            size: 24,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: _OperatorPill(
                            dotColor: AppColors.orangeMoney,
                            label: 'Orange',
                            amount: totalOrange,
                            detail: orangeBalance.coffreBalance != null && orangeBalance.coffreBalance! > 0
                                ? 'Ppl : ${Formatters.formatCents(orangeBalance.normalBalance)} | Coffre : ${Formatters.formatCents(orangeBalance.coffreBalance!)}'
                                : null,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _OperatorPill(
                            dotColor: AppColors.moovMoney,
                            label: 'Moov',
                            amount: totalMoov,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<FlSpot> _getSparklineSpots() {
    if (transactions.isEmpty) return [];

    final sortedTx = List<Transaction>.from(transactions)
      ..sort((a, b) => a.date.compareTo(b.date));

    final now = DateTime.now();
    final List<FlSpot> spots = [];

    for (int i = 6; i >= 0; i--) {
      final dayLimit = DateTime(now.year, now.month, now.day)
          .subtract(Duration(days: i))
          .add(const Duration(hours: 23, minutes: 59, seconds: 59));

      double balanceValue = 0;
      if (filter == 'all') {
        final orangeTxIndex = sortedTx.lastIndexWhere(
          (t) => t.operator == 'orange' && t.balanceAfter != null && t.date.isBefore(dayLimit),
        );
        final orangeVal = orangeTxIndex != -1 ? sortedTx[orangeTxIndex].balanceAfter! : 0;

        final moovTxIndex = sortedTx.lastIndexWhere(
          (t) => t.operator == 'moov' && t.balanceAfter != null && t.date.isBefore(dayLimit),
        );
        final moovVal = moovTxIndex != -1 ? sortedTx[moovTxIndex].balanceAfter! : 0;
        balanceValue = (orangeVal + moovVal) / 100.0;
      } else {
        final txIndex = sortedTx.lastIndexWhere(
          (t) => t.operator == filter && t.balanceAfter != null && t.date.isBefore(dayLimit),
        );
        final val = txIndex != -1 ? sortedTx[txIndex].balanceAfter! : 0;
        balanceValue = val / 100.0;
      }

      spots.add(FlSpot((6 - i).toDouble(), balanceValue));
    }

    return spots;
  }
}

class _OperatorPill extends StatelessWidget {
  final Color dotColor;
  final String label;
  final int amount;
  final String? detail;

  const _OperatorPill({
    required this.dotColor,
    required this.label,
    required this.amount,
    this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primaryDark.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.primaryDark.withValues(alpha: 0.15),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  style: AppTypography.bodyRegular.copyWith(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDark,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            Formatters.formatCents(amount),
            style: AppTypography.amountSmall.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.primaryDark,
            ),
          ),
          if (detail != null) ...[
            const SizedBox(height: 2),
            Text(
              detail!,
              style: AppTypography.bodyRegular.copyWith(
                fontSize: 8,
                color: AppColors.primaryDark.withValues(alpha: 0.65),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}
