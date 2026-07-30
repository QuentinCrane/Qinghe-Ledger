import 'package:flutter_test/flutter_test.dart';
import 'package:qinghe_ledger/features/analytics/domain/deep_dive_engine.dart';
import 'package:qinghe_ledger/models/entities.dart';

void main() {
  group('DeepDiveEngine', () {
    test('filters by wallet category and tag while keeping reimbursement aging', () {
      const walletA = Wallet(
        id: 'a',
        name: 'A',
        type: WalletType.daily,
        balance: 0,
        color: 0xFF000000,
      );
      const walletB = Wallet(
        id: 'b',
        name: 'B',
        type: WalletType.other,
        balance: 0,
        color: 0xFF000000,
      );
      final entries = [
        LedgerEntry(
          id: '1',
          walletId: 'a',
          amount: 10000,
          description: '酒店',
          date: DateTime(2026, 7, 1, 20),
          createdAt: DateTime(2026, 7, 1),
          type: EntryType.expense,
          categoryId: 'travel',
          reimbursementExpected: 8000,
          reimbursedAmount: 3000,
          reimbursementStatus: ReimbursementStatus.partial,
          tags: const ['出差'],
          source: 'wechat',
        ),
        LedgerEntry(
          id: '2',
          walletId: 'b',
          amount: 5000,
          description: '晚餐',
          date: DateTime(2026, 7, 2, 19),
          createdAt: DateTime(2026, 7, 2),
          type: EntryType.expense,
          categoryId: 'food',
          tags: const ['聚餐'],
          source: 'alipay',
        ),
        LedgerEntry(
          id: '3',
          walletId: 'a',
          amount: 20000,
          description: '工资',
          date: DateTime(2026, 7, 3),
          createdAt: DateTime(2026, 7, 3),
          type: EntryType.income,
          categoryId: 'salary',
          tags: const ['出差'],
          source: 'wechat',
        ),
      ];

      final snapshot = DeepDiveEngine.build(
        filter: DeepDiveFilter(
          start: DateTime(2026, 7, 1),
          end: DateTime(2026, 7, 31, 23, 59, 59),
          walletIds: const {'a'},
          tags: const {'出差'},
          sourceIds: const {'wechat'},
        ),
        entries: entries,
        categories: const [
          Category(
            id: 'travel',
            name: '差旅',
            icon: 'directions_bus',
            type: EntryType.expense,
          ),
          Category(
            id: 'food',
            name: '餐饮',
            icon: 'restaurant',
            type: EntryType.expense,
          ),
          Category(
            id: 'salary',
            name: '工资',
            icon: 'payments',
            type: EntryType.income,
          ),
        ],
        wallets: const [walletA, walletB],
        budgets: const [],
        budgetItems: const [],
      );

      expect(snapshot.transactionCount, 2);
      expect(snapshot.grossExpense, 10000);
      expect(snapshot.reimbursed, 3000);
      expect(snapshot.netExpense, 7000);
      expect(snapshot.income, 20000);
      expect(snapshot.cashFlow, 13000);
      expect(snapshot.categories.single.label, '差旅');
      expect(snapshot.sources.single.label, '微信支付');
      expect(snapshot.sources.single.amount, 7000);
      expect(snapshot.pendingReimbursements.single.id, '1');
      expect(
        snapshot.reimbursementAging.fold<int>(
          0,
          (sum, item) => sum + item.amount,
        ),
        5000,
      );
    });

    test('detects recurring descriptions, outliers and budget risk', () {
      final budget = Budget(
        id: 'budget',
        name: '月预算',
        totalAmount: 30000,
        start: DateTime(2026, 7, 1),
        end: DateTime(2026, 7, 31, 23, 59, 59),
        status: BudgetStatus.active,
        createdAt: DateTime(2026, 7, 1),
      );
      final entries = <LedgerEntry>[
        for (var index = 0; index < 5; index++)
          LedgerEntry(
            id: 'coffee-$index',
            walletId: 'wallet',
            amount: 1000 + index * 50,
            description: '咖啡店 ${index + 1}',
            date: DateTime(2026, 7, 1 + index * 3, 9),
            createdAt: DateTime(2026, 7, 1 + index * 3),
            type: EntryType.expense,
            categoryId: 'food',
            budgetId: 'budget',
          ),
        LedgerEntry(
          id: 'large',
          walletId: 'wallet',
          amount: 50000,
          description: '电脑维修',
          date: DateTime(2026, 7, 14),
          createdAt: DateTime(2026, 7, 14),
          type: EntryType.expense,
          categoryId: 'other',
          budgetId: 'budget',
        ),
      ];

      final snapshot = DeepDiveEngine.build(
        filter: DeepDiveFilter(
          start: DateTime(2026, 7, 1),
          end: DateTime(2026, 7, 15, 23, 59, 59),
        ),
        entries: entries,
        categories: const [
          Category(
            id: 'food',
            name: '餐饮',
            icon: 'restaurant',
            type: EntryType.expense,
          ),
          Category(
            id: 'other',
            name: '其他',
            icon: 'more_horiz',
            type: EntryType.expense,
          ),
        ],
        wallets: const [
          Wallet(
            id: 'wallet',
            name: '钱包',
            type: WalletType.daily,
            balance: 0,
            color: 0xFF000000,
          ),
        ],
        budgets: [budget],
        budgetItems: const [],
      );

      expect(snapshot.recurringPatterns, isNotEmpty);
      expect(snapshot.recurringPatterns.first.count, 5);
      expect(snapshot.outliers.map((item) => item.entry.id), contains('large'));
      expect(snapshot.budgetRisks.single.riskLabel, isNot('正常'));
      expect(snapshot.dataQuality, isNotEmpty);
    });


    test('source distribution deducts platform refunds in net mode', () {
      final entries = [
        LedgerEntry(
          id: 'wx-expense',
          walletId: 'wallet',
          amount: 10000,
          description: '微信消费',
          date: DateTime(2026, 7, 1),
          createdAt: DateTime(2026, 7, 1),
          type: EntryType.expense,
          categoryId: 'shopping',
          source: 'wechat',
        ),
        LedgerEntry(
          id: 'wx-refund',
          walletId: 'wallet',
          amount: 3000,
          description: '微信退款',
          date: DateTime(2026, 7, 2),
          createdAt: DateTime(2026, 7, 2),
          type: EntryType.income,
          categoryId: 'refund',
          source: 'wechat',
          isRefund: true,
        ),
      ];

      final netSnapshot = DeepDiveEngine.build(
        filter: DeepDiveFilter(
          start: DateTime(2026, 7, 1),
          end: DateTime(2026, 7, 31, 23, 59, 59),
        ),
        entries: entries,
        categories: const [],
        wallets: const [],
        budgets: const [],
        budgetItems: const [],
      );
      expect(netSnapshot.netExpense, 7000);
      expect(netSnapshot.averageDailyExpense, 226);
      expect(netSnapshot.sources.single.amount, 7000);
      expect(netSnapshot.sources.single.count, 2);
      expect(netSnapshot.sources.single.subtitle, contains('扣回'));

      final grossSnapshot = DeepDiveEngine.build(
        filter: DeepDiveFilter(
          start: DateTime(2026, 7, 1),
          end: DateTime(2026, 7, 31, 23, 59, 59),
          useNetExpense: false,
        ),
        entries: entries,
        categories: const [],
        wallets: const [],
        budgets: const [],
        budgetItems: const [],
      );
      expect(grossSnapshot.sources.single.amount, 10000);
      expect(grossSnapshot.averageDailyExpense, 323);
    });

    test('long custom range uses monthly trend buckets', () {
      final snapshot = DeepDiveEngine.build(
        filter: DeepDiveFilter(
          start: DateTime(2026, 1, 1),
          end: DateTime(2026, 3, 15, 23, 59, 59),
        ),
        entries: const [],
        categories: const [],
        wallets: const [],
        budgets: const [],
        budgetItems: const [],
      );

      expect(snapshot.series.map((point) => point.label), ['1月', '2月', '3月']);
    });


    test('cash flow preserves refund above current-period expense', () {
      final snapshot = DeepDiveEngine.build(
        filter: DeepDiveFilter(
          start: DateTime(2026, 7, 1),
          end: DateTime(2026, 7, 31, 23, 59, 59),
        ),
        entries: [
          LedgerEntry(
            id: 'expense',
            walletId: 'wallet',
            amount: 2000,
            description: '本期消费',
            date: DateTime(2026, 7, 2),
            createdAt: DateTime(2026, 7, 2),
            type: EntryType.expense,
            categoryId: 'shopping',
          ),
          LedgerEntry(
            id: 'refund',
            walletId: 'wallet',
            amount: 5000,
            description: '上期退款',
            date: DateTime(2026, 7, 3),
            createdAt: DateTime(2026, 7, 3),
            type: EntryType.income,
            categoryId: 'refund',
            source: 'alipay',
            isRefund: true,
          ),
          LedgerEntry(
            id: 'income',
            walletId: 'wallet',
            amount: 1000,
            description: '普通收入',
            date: DateTime(2026, 7, 4),
            createdAt: DateTime(2026, 7, 4),
            type: EntryType.income,
            categoryId: 'part_time',
          ),
        ],
        categories: const [],
        wallets: const [],
        budgets: const [],
        budgetItems: const [],
      );

      expect(snapshot.grossExpense, 2000);
      expect(snapshot.reimbursed, 5000);
      expect(snapshot.netExpense, 0);
      expect(snapshot.income, 1000);
      expect(snapshot.cashFlow, 4000);
      expect(snapshot.savingsRate, 1);
    });

  });
}
