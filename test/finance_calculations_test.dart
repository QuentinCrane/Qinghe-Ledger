import 'package:flutter_test/flutter_test.dart';
import 'package:qinghe_ledger/core/finance_calculations.dart';
import 'package:qinghe_ledger/models/entities.dart';

void main() {
  group('FinancialCalculations', () {
    test('keeps excess prior-period refund in actual cash flow', () {
      final entries = <LedgerEntry>[
        LedgerEntry(
          id: 'expense',
          walletId: 'wallet',
          amount: 5000,
          description: '本期支出',
          date: DateTime(2026, 7, 2),
          createdAt: DateTime(2026, 7, 2),
          type: EntryType.expense,
          categoryId: 'shopping',
          reimbursementExpected: 1000,
          reimbursedAmount: 1000,
          reimbursementStatus: ReimbursementStatus.reimbursed,
        ),
        LedgerEntry(
          id: 'refund',
          walletId: 'wallet',
          amount: 6000,
          description: '上期订单退款',
          date: DateTime(2026, 7, 3),
          createdAt: DateTime(2026, 7, 3),
          type: EntryType.income,
          categoryId: 'refund',
          isRefund: true,
          source: 'wechat',
        ),
        LedgerEntry(
          id: 'income',
          walletId: 'wallet',
          amount: 2000,
          description: '普通收入',
          date: DateTime(2026, 7, 4),
          createdAt: DateTime(2026, 7, 4),
          type: EntryType.income,
          categoryId: 'part_time',
        ),
      ];

      final totals = FinancialCalculations.periodTotals(entries);

      expect(totals.grossExpense, 5000);
      expect(totals.expenseReimbursement, 1000);
      expect(totals.platformRefund, 6000);
      expect(totals.totalRecovery, 7000);
      expect(totals.netExpense, 0);
      expect(totals.ordinaryIncome, 2000);
      expect(totals.cashFlow, 4000);
      expect(totals.savingsRate, 1);
    });

    test('ignores entries explicitly excluded from analytics', () {
      final totals = FinancialCalculations.periodTotals([
        LedgerEntry(
          id: 'neutral',
          walletId: 'wallet',
          amount: 9999,
          description: '不计收支',
          date: DateTime(2026, 7, 1),
          createdAt: DateTime(2026, 7, 1),
          type: EntryType.expense,
          categoryId: 'other',
          excludeFromAnalytics: true,
        ),
      ]);

      expect(totals.grossExpense, 0);
      expect(totals.netExpense, 0);
      expect(totals.cashFlow, 0);
    });

    test('budget pace uses inclusive natural days and stops after period end', () {
      final midMonth = FinancialCalculations.budgetPace(
        spent: 12000,
        start: DateTime(2026, 7, 1),
        end: DateTime(2026, 7, 31, 23, 59, 59),
        asOf: DateTime(2026, 7, 15),
      );
      expect(midMonth.totalDays, 31);
      expect(midMonth.elapsedDays, 15);
      expect(midMonth.elapsedRatio, closeTo(15 / 31, .0001));
      expect(midMonth.forecast, 24800);

      final completed = FinancialCalculations.budgetPace(
        spent: 18000,
        start: DateTime(2026, 7, 1),
        end: DateTime(2026, 7, 31, 23, 59, 59),
        asOf: DateTime(2026, 8, 3),
      );
      expect(completed.elapsedRatio, 1);
      expect(completed.forecast, 18000);
    });

    test('median, volatility and health stay finite and bounded', () {
      expect(FinancialCalculations.median([100, 300, 200]), 200);
      expect(FinancialCalculations.median([100, 300]), 200);
      expect(
        FinancialCalculations.coefficientOfVariation([0, 100, 0, 300])
            .isFinite,
        isTrue,
      );

      final health = FinancialCalculations.health(
        income: 10000,
        cashFlow: 2500,
        netExpense: 7500,
        noSpendDays: 10,
        calendarDays: 30,
        dailyVolatility: 1.2,
        riskyBudgetCount: 1,
        stableBudgetCount: 2,
      );
      expect(health.total, inInclusiveRange(0, 100));
      expect(health.cashFlowScore, inInclusiveRange(0, 100));
      expect(health.stabilityScore, inInclusiveRange(0, 100));
      expect(health.budgetScore, inInclusiveRange(0, 100));
    });
  });
}
