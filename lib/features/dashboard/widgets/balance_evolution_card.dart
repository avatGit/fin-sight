import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../../core/models/transaction.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/widgets/app_card.dart';

class BalanceEvolutionCard extends StatelessWidget {
  final List<Transaction> transactions;
  final String filter;

  const BalanceEvolutionCard({
    super.key,
    required this.transactions,
    required this.filter,
  });

  @override
  Widget build(BuildContext context) {
    final operators = filter == 'all' ? ['orange', 'moov'] : [filter];
    final List<LineChartBarData> lines = [];

    double overallMinX = double.maxFinite;
    double overallMaxX = -double.maxFinite;
    double overallMinY = double.maxFinite;
    double overallMaxY = -double.maxFinite;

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

      for (var spot in spots) {
        if (spot.x < overallMinX) overallMinX = spot.x;
        if (spot.x > overallMaxX) overallMaxX = spot.x;
        if (spot.y < overallMinY) overallMinY = spot.y;
        if (spot.y > overallMaxY) overallMaxY = spot.y;
      }

      lines.add(LineChartBarData(
        spots: spots,
        isCurved: true,
        color: op == 'orange' ? AppColors.orangeMoney : AppColors.moovMoney,
        barWidth: 3,
        dotData: const FlDotData(show: false),
        belowBarData: BarAreaData(
          show: true,
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              (op == 'orange' ? AppColors.orangeMoney : AppColors.moovMoney).withValues(alpha: 0.12),
              (op == 'orange' ? AppColors.orangeMoney : AppColors.moovMoney).withValues(alpha: 0.0),
            ],
          ),
        ),
      ));
    }

    if (lines.isEmpty) {
      return const AppCard(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Évolution du Solde', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            SizedBox(height: AppSpacing.md),
            SizedBox(
              height: 160,
              child: Center(
                child: Text(
                  'Pas assez de transactions avec solde connu pour afficher l\'historique',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final double xRange = overallMaxX - overallMinX;
    final double minX = overallMinX - (xRange * 0.05);
    final double maxX = overallMaxX + (xRange * 0.05);

    final double yRange = overallMaxY - overallMinY;
    final double minY = overallMinY - (yRange * 0.1 > 0 ? yRange * 0.1 : 1000);
    final double maxY = overallMaxY + (yRange * 0.1 > 0 ? yRange * 0.1 : 1000);

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Évolution du Solde', style: AppTypography.headingMedium),
              Row(
                children: [
                  if (filter == 'all' || filter == 'orange') ...[
                    _legendIndicator('Orange', AppColors.orangeMoney),
                    const SizedBox(width: 8),
                  ],
                  if (filter == 'all' || filter == 'moov')
                    _legendIndicator('Moov', AppColors.moovMoney),
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 180,
            child: LineChart(
              LineChartData(
                lineBarsData: lines,
                minX: minX,
                maxX: maxX,
                minY: minY < 0 ? 0 : minY,
                maxY: maxY,
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: Colors.white.withValues(alpha: 0.06),
                      strokeWidth: 1.0,
                      dashArray: [5, 5],
                    );
                  },
                ),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  show: true,
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 45,
                      getTitlesWidget: (value, meta) {
                        if (value == meta.min || value == meta.max) {
                          return const SizedBox.shrink();
                        }
                        return SideTitleWidget(
                          axisSide: meta.axisSide,
                          child: Text(
                            _formatShortAmount(value),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 22,
                      interval: xRange > 0 ? xRange / 3.0 : 1.0,
                      getTitlesWidget: (value, meta) {
                        final date = DateTime.fromMillisecondsSinceEpoch(value.toInt());
                        return SideTitleWidget(
                          axisSide: meta.axisSide,
                          child: Text(
                            '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                lineTouchData: LineTouchData(
                  handleBuiltInTouches: true,
                  touchTooltipData: LineTouchTooltipData(
                    getTooltipColor: (_) => AppColors.surfaceLight,
                    tooltipRoundedRadius: 8,
                    getTooltipItems: (touchedSpots) {
                      return touchedSpots.map((spot) {
                        return LineTooltipItem(
                          '${spot.bar.color == AppColors.orangeMoney ? 'Orange' : 'Moov'} : ${Formatters.formatCents((spot.y * 100).toInt())}',
                          const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.bold,
                            fontSize: 11,
                          ),
                        );
                      }).toList();
                    },
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _legendIndicator(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppColors.textSecondary, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  String _formatShortAmount(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}M';
    } else if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(0)}k';
    }
    return value.toStringAsFixed(0);
  }
}
