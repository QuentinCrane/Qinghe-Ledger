import 'package:flutter_test/flutter_test.dart';
import 'package:qinghe_ledger/features/analytics/analytics_engine.dart';
import 'package:qinghe_ledger/models/entities.dart';

void main() {
  group('AnalyticsEngine', () {
    test('computes cash flow, reimbursement, categories and budget forecast',
        () {
      final period = AnalyticsPeriod.fromAnchor(
        AnalyticsPeriodKind.month,
        DateTime(2026, 7, 10),
      );
      final wallet = const Wallet(
        id: 'wallet',
        name: '日常钱包',
        type: WalletType.daily,
        balance: 100000,
        color: 0xFF67B99A,
      );
      final budget = Budget(
        id: 'budget',
        name: '七月预算',
        totalAmount: 20000,
        start: DateTime(2026, 7, 1),
        end: DateTime(2026, 7, 31, 23, 59, 59),
        status: BudgetStatus.active,
        createdAt: DateTime(2026, 7, 1),
      );
      final entries = <LedgerEntry>[
        LedgerEntry(
          id: 'previous',
          walletId: wallet.id,
          amount: 5000,
          description: '上月支出',
          date: DateTime(2026, 6, 10),
          createdAt: DateTime(2026, 6, 10),
          type: EntryType.expense,
          categoryId: 'food',
        ),
        LedgerEntry(
          id: 'food-expense',
          walletId: wallet.id,
          amount: 10000,
          description: '餐饮',
          date: DateTime(2026, 7, 2),
          createdAt: DateTime(2026, 7, 2),
          type: EntryType.expense,
          categoryId: 'food',
          budgetId: budget.id,
          reimbursementStatus: ReimbursementStatus.partial,
          reimbursementExpected: 5000,
          reimbursedAmount: 3000,
          reimburseWalletId: wallet.id,
        ),
        LedgerEntry(
          id: 'transport-expense',
          walletId: wallet.id,
          amount: 5000,
          description: '交通',
          date: DateTime(2026, 7, 9),
          createdAt: DateTime(2026, 7, 9),
          type: EntryType.expense,
          categoryId: 'transport',
          budgetId: budget.id,
        ),
        LedgerEntry(
          id: 'income',
          walletId: wallet.id,
          amount: 20000,
          description: '收入',
          date: DateTime(2026, 7, 5),
          createdAt: DateTime(2026, 7, 5),
          type: EntryType.income,
          categoryId: 'salary',
        ),
      ];

      final snapshot = AnalyticsEngine.build(
        period: period,
        entries: entries,
        categories: const [
          Category(
            id: 'food',
            name: '餐饮',
            icon: 'restaurant',
            type: EntryType.expense,
          ),
          Category(
            id: 'transport',
            name: '交通',
            icon: 'directions_bus',
            type: EntryType.expense,
          ),
          Category(
            id: 'salary',
            name: '工资',
            icon: 'payments',
            type: EntryType.income,
          ),
        ],
        wallets: [wallet],
        budgets: [budget],
        budgetItems: const [],
        now: DateTime(2026, 7, 15),
      );

      expect(snapshot.expense, 15000);
      expect(snapshot.reimbursed, 3000);
      expect(snapshot.pendingReimbursement, 2000);
      expect(snapshot.netExpense, 12000);
      expect(snapshot.income, 20000);
      expect(snapshot.cashFlow, 8000);
      expect(snapshot.savingsRate, closeTo(.4, .0001));
      expect(snapshot.transactionCount, 3);
      expect(snapshot.expenseCount, 2);
      expect(snapshot.averageExpense, 7500);
      expect(snapshot.medianExpense, 7500);
      expect(snapshot.noSpendDays, 29);
      expect(snapshot.series, hasLength(31));
      expect(snapshot.heatmap, hasLength(31));
      expect(snapshot.rollingTrend, hasLength(6));
      expect(snapshot.rollingTrend.last.period.label, '2026年7月');
      expect(snapshot.rollingTrend.last.cashFlow, 8000);
      expect(snapshot.cashFlowEvents, hasLength(3));
      expect(
        snapshot.cashFlowEvents.map((event) => event.amount),
        containsAllInOrder([-10000, 20000, -5000]),
      );
      expect(
        snapshot.weekdayPace.fold<int>(
          0,
          (total, item) => total + item.expense,
        ),
        12000,
      );
      expect(snapshot.categories.first.name, '餐饮');
      expect(snapshot.categories.first.amount, 7000);
      expect(snapshot.categories.first.share, closeTo(7 / 12, .0001));
      expect(snapshot.expenseComparison.previous, 5000);
      expect(snapshot.budgets.single.spent, 12000);
      expect(snapshot.budgets.single.forecast, 24800);
      expect(snapshot.budgets.single.isForecastOverBudget, isTrue);
      expect(snapshot.healthScore, inInclusiveRange(0, 100));
      expect(
        snapshot.insights.any((item) => item.code == 'budget-risk'),
        isTrue,
      );
    });

    test('empty period remains finite and produces an empty insight', () {
      final snapshot = AnalyticsEngine.build(
        period: AnalyticsPeriod.fromAnchor(
          AnalyticsPeriodKind.month,
          DateTime(2026, 7),
        ),
        entries: const [],
        categories: const [],
        wallets: const [],
        budgets: const [],
        budgetItems: const [],
        now: DateTime(2026, 7, 1),
      );

      expect(snapshot.expense, 0);
      expect(snapshot.income, 0);
      expect(snapshot.cashFlow, 0);
      expect(snapshot.expenseVolatility.isFinite, isTrue);
      expect(snapshot.healthScore, inInclusiveRange(0, 100));
      expect(snapshot.insights.single.code, 'empty');
    });
  });
}
