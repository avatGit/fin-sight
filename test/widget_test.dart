import 'package:flutter_test/flutter_test.dart';
import 'package:fin_sight/core/utils/finance_utils.dart';
import 'package:fin_sight/core/models/transaction.dart';

void main() {
  group('FinanceUtils Tests', () {
    test('calculateMonthlyLoanPayment calculations', () {
      // Principal = 10000, annual rate = 12%, 12 months
      // expected: approx 888.49
      final payment = FinanceUtils.calculateMonthlyLoanPayment(
        principal: 10000,
        annualRate: 12,
        months: 12,
      );
      expect(payment, closeTo(888.49, 0.01));

      // 0 rate
      final zeroRatePayment = FinanceUtils.calculateMonthlyLoanPayment(
        principal: 12000,
        annualRate: 0,
        months: 12,
      );
      expect(zeroRatePayment, 1000);
    });

    test('calculateFutureSavings calculations', () {
      // Contribution = 100, annual rate = 6%, 12 months
      // expected: approx 1233.56 (ordinary annuity)
      final savings = FinanceUtils.calculateFutureSavings(
        monthlyContribution: 100,
        annualRate: 6,
        months: 12,
      );
      expect(savings, closeTo(1233.56, 0.01));
    });

    test('detectAnomalies identifies unusual transactions', () {
      final now = DateTime.now();

      // We need at least 3 transactions in 30 days to check for anomalies.
      final t1 = Transaction(
        id: '1',
        amount: 1000, // 10.00 USD/EUR/CFA
        type: 'expense',
        categoryId: 'food',
        date: now.subtract(const Duration(days: 5)),
        description: 'Lunch',
        operator: 'manual',
        source: 'manual',
      );

      final t2 = Transaction(
        id: '2',
        amount: 1200,
        type: 'expense',
        categoryId: 'food',
        date: now.subtract(const Duration(days: 2)),
        description: 'Dinner',
        operator: 'manual',
        source: 'manual',
      );

      // This is a normal expense
      final t3 = Transaction(
        id: '3',
        amount: 1100,
        type: 'expense',
        categoryId: 'food',
        date: now.subtract(const Duration(days: 1)),
        description: 'Groceries',
        operator: 'manual',
        source: 'manual',
      );

      // This is an anomaly (far above the average)
      final t4 = Transaction(
        id: '4',
        amount: 6000, // 60.00
        type: 'expense',
        categoryId: 'food',
        date: now,
        description: 'Huge luxury dinner',
        operator: 'manual',
        source: 'manual',
      );

      final transactions = [t1, t2, t3, t4];
      final anomalies = FinanceUtils.detectAnomalies(transactions);

      expect(anomalies.length, 1);
      expect(anomalies.first.transaction.id, '4');
      expect(anomalies.first.ratio, closeTo(2.58, 0.05)); // avg is (1000+1200+1100+6000)/4 = 2325. 6000 / 2325 = 2.58
    });
  });
}
