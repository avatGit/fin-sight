import 'dart:math';
import '../models/transaction.dart';

class FinanceUtils {
  static const int minDaysForScore = 7;

  /// Returns true if the first transaction was at least 7 days ago
  static bool hasEnoughHistory(List<Transaction> transactions) {
    if (transactions.isEmpty) return false;
    
    DateTime firstDate = transactions.first.date;
    for (var t in transactions) {
      if (t.date.isBefore(firstDate)) {
        firstDate = t.date;
      }
    }
    
    final now = DateTime.now();
    // Use difference in days. If first transaction was today, difference is 0.
    // We need at least 7 days of historical record.
    return now.difference(firstDate).inDays >= minDaysForScore;
  }

  /// Calculates the financial health score (0-100) based on AGENTS.md rules
  static int calculateHealthScore(List<Transaction> transactions) {
    if (transactions.isEmpty) return 0;

    final now = DateTime.now();
    final thirtyDaysAgo = now.subtract(const Duration(days: 30));
    
    // Filter transactions: last 30 days and exclude 'internal_transfer'
    final filtered = transactions.where((t) => 
      t.date.isAfter(thirtyDaysAgo) && t.type != 'internal_transfer').toList();

    if (filtered.isEmpty) return 0;

    final double totalIncome = filtered
        .where((t) => t.type == 'income')
        .fold(0.0, (sum, t) => sum + t.amount);
    
    if (totalIncome == 0) return 0;

    final double totalExpense = filtered
        .where((t) => t.type == 'expense')
        .fold(0.0, (sum, t) => sum + t.amount);

    // 1. Taux d'épargne (40 points)
    // taux_epargne = min(1.0, (revenus_30j - depenses_30j) / revenus_30j)
    double tauxEpargne = (totalIncome - totalExpense) / totalIncome;
    if (tauxEpargne < 0) tauxEpargne = 0;
    if (tauxEpargne > 1) tauxEpargne = 1;
    double scoreEpargne = tauxEpargne * 40;

    // 2. Régularité (30 points)
    // regularite = min(1.0, nb_semaines_avec_au_moins_1_revenu / 4)
    // We check calendar weeks in the last 30 days that have at least one income.
    final incomeDates = filtered
        .where((t) => t.type == 'income')
        .map((t) => t.date)
        .toList();

    Set<int> weeksWithIncome = {};
    for (var date in incomeDates) {
      // Calculate how many weeks ago this date was relative to 'now'
      int daysAgo = now.difference(date).inDays;
      int weekIndex = daysAgo ~/ 7; // 0, 1, 2, 3...
      if (weekIndex < 4) {
        weeksWithIncome.add(weekIndex);
      }
    }
    
    double regularite = weeksWithIncome.length / 4.0;
    if (regularite > 1.0) regularite = 1.0;
    double scoreRegularite = regularite * 30;

    // 3. Maîtrise budget (30 points)
    // maitrise_budget = depenses_30j < revenus_30j * 0.9 ? 1.0 : 0.0
    double maitriseBudget = totalExpense < (totalIncome * 0.9) ? 1.0 : 0.0;
    double scoreBudget = maitriseBudget * 30;
    
    return (scoreEpargne + scoreRegularite + scoreBudget).round().clamp(0, 100);
  }

  static String getHealthLabel(int score) {
    if (score < 40) return "Situation fragile";
    if (score < 70) return "À améliorer";
    if (score < 90) return "Bonne gestion";
    return "Excellent !";
  }

  /// M = P × [r(1+r)^n] / [(1+r)^n - 1]
  static double calculateMonthlyLoanPayment({
    required double principal,
    required double annualRate,
    required int months,
  }) {
    if (months == 0) return principal;
    double monthlyRate = annualRate / 12 / 100;
    if (monthlyRate == 0) return principal / months;
    
    double power = pow(1 + monthlyRate, months).toDouble();
    return principal * (monthlyRate * power) / (power - 1);
  }

  /// F = PMT × [(1+r)^n - 1] / r
  static double calculateFutureSavings({
    required double monthlyContribution,
    required double annualRate,
    required int months,
  }) {
    if (months == 0) return 0;
    double monthlyRate = annualRate / 12 / 100;
    if (monthlyRate == 0) return monthlyContribution * months;

    double power = pow(1 + monthlyRate, months).toDouble();
    return monthlyContribution * (power - 1) / monthlyRate;
  }

  /// Détecte les dépenses inhabituelles : toute dépense > 2x la moyenne
  /// des dépenses de la même catégorie sur les 30 derniers jours.
  /// Retourne la liste des anomalies détectées.
  static List<AnomalyResult> detectAnomalies(List<Transaction> transactions) {
    final now = DateTime.now();
    final thirtyDaysAgo = now.subtract(const Duration(days: 30));

    final expenses = transactions
        .where((t) => t.type == 'expense' && t.date.isAfter(thirtyDaysAgo))
        .toList();

    if (expenses.length < 3) return []; // Pas assez de données

    // Calculer la moyenne par catégorie
    final Map<String, List<int>> byCategory = {};
    for (final t in expenses) {
      byCategory.putIfAbsent(t.categoryId, () => []).add(t.amount);
    }

    final List<AnomalyResult> anomalies = [];
    for (final t in expenses) {
      final amounts = byCategory[t.categoryId] ?? [];
      if (amounts.length < 2) continue; // pas assez d'historique pour cette catégorie

      final avg = amounts.fold(0, (a, b) => a + b) / amounts.length;
      if (avg == 0) continue;

      // Anomalie si la dépense est > 2x la moyenne
      if (t.amount > avg * 2.0) {
        anomalies.add(AnomalyResult(
          transaction: t,
          categoryAverage: avg.round(),
          ratio: t.amount / avg,
        ));
      }
    }

    // Dédupliquer : retourner uniquement les transactions les plus significatives
    anomalies.sort((a, b) => b.ratio.compareTo(a.ratio));
    return anomalies.take(3).toList();
  }
}

/// Résultat d'une anomalie détectée
class AnomalyResult {
  final Transaction transaction;
  final int categoryAverage; // moyenne en centimes
  final double ratio;        // combien de fois au-dessus de la moyenne

  const AnomalyResult({
    required this.transaction,
    required this.categoryAverage,
    required this.ratio,
  });
}
