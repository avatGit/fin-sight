import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_typography.dart';
import '../../../core/constants/app_spacing.dart';
import '../../../core/utils/finance_utils.dart';
import '../../../shared/widgets/app_card.dart';

class HealthScoreGauge extends StatelessWidget {
  final int score;
  final bool hasEnoughHistory;

  const HealthScoreGauge({
    super.key,
    required this.score,
    required this.hasEnoughHistory,
  });

  @override
  Widget build(BuildContext context) {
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
            const SizedBox(height: AppSpacing.lg),
            const Icon(Icons.analytics_outlined, size: 48, color: AppColors.textMuted)
                .animate(onPlay: (controller) => controller.repeat(reverse: true))
                .scale(begin: const Offset(0.9, 0.9), end: const Offset(1.1, 1.1), duration: 2000.ms, curve: Curves.easeInOut),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Pas encore assez de données — continue à enregistrer tes transactions, ton score apparaîtra bientôt.',
              textAlign: TextAlign.center,
              style: AppTypography.bodyRegular.copyWith(color: AppColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
      );
    }

    final label = FinanceUtils.getHealthLabel(score);
    Color scoreColor;
    if (score < 40) {
      scoreColor = AppColors.danger;
    } else if (score < 70) {
      scoreColor = AppColors.warning;
    } else if (score < 90) {
      scoreColor = AppColors.success;
    } else {
      scoreColor = AppColors.accent;
    }

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Santé Financière', style: AppTypography.headingMedium),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: scoreColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: scoreColor.withValues(alpha: 0.2)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      decoration: BoxDecoration(color: scoreColor, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      label,
                      style: AppTypography.bodyRegular.copyWith(
                        color: scoreColor,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0.0, end: score.toDouble()),
            duration: 1500.ms,
            curve: Curves.fastOutSlowIn,
            builder: (context, val, _) {
              final pct = val / 100.0;
              return Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 140,
                    height: 140,
                    child: CustomPaint(
                      painter: _GaugePainter(
                        percentage: pct,
                        color: scoreColor,
                        backgroundColor: AppColors.surfaceLight,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        val.toStringAsFixed(0),
                        style: AppTypography.amountLarge.copyWith(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        'sur 100',
                        style: AppTypography.bodyRegular.copyWith(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Ce score reflète ton taux d\'épargne, ta régularité de revenus et ta maîtrise budgétaire sur les 30 derniers jours.',
            textAlign: TextAlign.center,
            style: AppTypography.bodyRegular.copyWith(fontSize: 12, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  final double percentage;
  final Color color;
  final Color backgroundColor;

  _GaugePainter({
    required this.percentage,
    required this.color,
    required this.backgroundColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width / 2, size.height / 2) - 8;
    const strokeWidth = 12.0;

    // 3/4 Circle: starting at 135 deg (bottom-left) to 45 deg (bottom-right)
    // 135 deg = 3 * pi / 4
    // sweep angle = 270 deg = 3 * pi / 2
    const startAngle = 3 * math.pi / 4;
    const sweepAngle = 3 * math.pi / 2;

    // Background track
    final bgPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      bgPaint,
    );

    // Active track with gradient
    final activePaint = Paint()
      ..shader = SweepGradient(
        startAngle: startAngle,
        endAngle: startAngle + sweepAngle * percentage,
        colors: const [
          AppColors.danger,
          AppColors.warning,
          AppColors.success,
          AppColors.accent,
        ],
        stops: const [0.0, 0.35, 0.65, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius))
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle * percentage,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) {
    return oldDelegate.percentage != percentage ||
        oldDelegate.color != color ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}
