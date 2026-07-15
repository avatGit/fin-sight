import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/constants/app_typography.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/finance_utils.dart';
import '../../app/bottom_nav_bar.dart';
import '../../app/routes.dart';
import '../../shared/widgets/app_card.dart';

class SimulatorScreen extends StatefulWidget {
  const SimulatorScreen({super.key});

  @override
  State<SimulatorScreen> createState() => _SimulatorScreenState();
}

class _SimulatorScreenState extends State<SimulatorScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  
  // Loan state
  double _loanAmount = 500000;
  double _loanRate = 12;
  int _loanDuration = 12;

  // Savings state
  double _savingsMonthly = 50000;
  double _savingsRate = 5;
  int _savingsDuration = 12;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildTabs(),
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildLoanSimulator(),
                  _buildSavingsSimulator(),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: const BottomNavBar(currentRoute: Routes.simulator),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Simulateur', style: AppTypography.displayLarge.copyWith(fontSize: 28)),
          Text('Projetez vos décisions financières', style: AppTypography.bodyRegular),
        ],
      ),
    );
  }

  Widget _buildTabs() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          color: AppColors.accent,
          borderRadius: BorderRadius.circular(10),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: Colors.black,
        unselectedLabelColor: AppColors.textSecondary,
        dividerColor: Colors.transparent,
        tabs: const [
          Tab(text: 'Crédit'),
          Tab(text: 'Épargne'),
        ],
      ),
    );
  }

  Widget _buildLoanSimulator() {
    final monthlyPayment = FinanceUtils.calculateMonthlyLoanPayment(
      principal: _loanAmount,
      annualRate: _loanRate,
      months: _loanDuration,
    );
    final totalCost = monthlyPayment * _loanDuration;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildResultCard(
            'Mensualité estimée',
            monthlyPayment,
            'Total à rembourser : ${Formatters.formatAmount(totalCost)}',
          ),
          const SizedBox(height: AppSpacing.xl),
          _buildSlider('Montant de l\'emprunt', _loanAmount, 50000, 5000000, 50000, (v) => setState(() => _loanAmount = v)),
          _buildSlider('Taux annuel (%)', _loanRate, 1, 25, 0.5, (v) => setState(() => _loanRate = v)),
          _buildSlider('Durée (mois)', _loanDuration.toDouble(), 3, 60, 1, (v) => setState(() => _loanDuration = v.toInt())),
          const SizedBox(height: AppSpacing.lg),
          _buildHumanSummary(
            "Tu vas payer ${Formatters.formatAmount(monthlyPayment)} / mois pendant $_loanDuration mois, soit ${Formatters.formatAmount(totalCost)} au total."
          ),
        ],
      ),
    );
  }

  Widget _buildSavingsSimulator() {
    final finalAmount = FinanceUtils.calculateFutureSavings(
      monthlyContribution: _savingsMonthly,
      annualRate: _savingsRate,
      months: _savingsDuration,
    );
    final totalInvested = _savingsMonthly * _savingsDuration;
    final interests = finalAmount - totalInvested;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildResultCard(
            'Capital final estimé',
            finalAmount,
            'Intérêts gagnés : ${Formatters.formatAmount(interests)}',
            color: AppColors.success,
          ),
          const SizedBox(height: AppSpacing.xl),
          _buildSlider('Versement mensuel', _savingsMonthly, 5000, 500000, 5000, (v) => setState(() => _savingsMonthly = v)),
          _buildSlider('Taux de rendement (%)', _savingsRate, 1, 15, 0.5, (v) => setState(() => _savingsRate = v)),
          _buildSlider('Durée (mois)', _savingsDuration.toDouble(), 1, 120, 1, (v) => setState(() => _savingsDuration = v.toInt())),
          const SizedBox(height: AppSpacing.lg),
          _buildHumanSummary(
            "En épargnant ${Formatters.formatAmount(_savingsMonthly)} chaque mois pendant $_savingsDuration mois, tu auras ${Formatters.formatAmount(finalAmount)}."
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard(String title, double amount, String subtitle, {Color color = AppColors.accent}) {
    return AppCard(
      color: AppColors.surface,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          Text(title, style: AppTypography.bodyRegular),
          const SizedBox(height: AppSpacing.sm),
          Text(Formatters.formatAmount(amount), style: AppTypography.amountLarge.copyWith(color: color)),
          const SizedBox(height: AppSpacing.sm),
          Text(subtitle, style: AppTypography.bodyRegular.copyWith(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildSlider(String label, double value, double min, double max, double divisions, Function(double) onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary)),
            Text(
              label.contains('%') ? '${value.toStringAsFixed(1)}%' : label.contains('mois') ? '$value mois' : Formatters.formatAmount(value),
              style: AppTypography.amountSmall.copyWith(fontSize: 14, color: AppColors.accent),
            ),
          ],
        ),
        Slider(
          value: value,
          min: min,
          max: max,
          onChanged: onChanged,
          activeColor: AppColors.accent,
          inactiveColor: AppColors.surfaceLight,
        ),
        const SizedBox(height: AppSpacing.md),
      ],
    );
  }

  Widget _buildHumanSummary(String text) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: AppColors.primaryLight, size: 20),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodyRegular.copyWith(color: AppColors.textPrimary, fontStyle: FontStyle.italic),
            ),
          ),
        ],
      ),
    );
  }
}
