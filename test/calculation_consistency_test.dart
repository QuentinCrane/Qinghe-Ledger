import 'package:flutter_test/flutter_test.dart';
import 'package:qinghe_ledger/features/analytics/domain/analytics_engine.dart';
import 'package:qinghe_ledger/features/analytics/domain/deep_dive_engine.dart';
import 'package:qinghe_ledger/models/entities.dart';
import 'package:qinghe_ledger/services/platform_storage.dart';
import 'package:qinghe_ledger/state/ledger_store.dart';

class _MemoryStorage extends PlatformStorage {
  String data = '';

  @override
  Future<String> read() async => data;

  @override
  Future<void> write(String data) async {
    this.data = data;
  }
}

void main() {
  test('live analytics, deep dive and report share canonical period totals', () async {
    final store = LedgerStore(_MemoryStorage());
    await store.initialize();
    final wallet = store.wallets.first;
    final entries = <LedgerEntry>[
      LedgerEntry(
        id: 'expense-a',
        walletId: wallet.id,
        amount: 10000,
        description: '住宿',
        date: DateTime(2026, 6, 3),
        createdAt: DateTime(2026, 6, 3),
        type: EntryType.expense,
        categoryId: 'housing',
        reimbursementExpected: 4000,
        reimbursedAmount: 2500,
        reimbursementStatus: ReimbursementStatus.partial,
      ),
      LedgerEntry(
        id: 'expense-b',
        walletId: wallet.id,
        amount: 3000,
        description: '餐饮',
        date: DateTime(2026, 6, 8),
        createdAt: DateTime(2026, 6, 8),
        type: EntryType.expense,
        categoryId: 'food',
      ),
      LedgerEntry(
        id: 'refund',
        walletId: wallet.id,
        amount: 1500,
        description: '平台退款',
        date: DateTime(2026, 6, 10),
        createdAt: DateTime(2026, 6, 10),
        type: EntryType.income,
        categoryId: 'refund',
        source: 'wechat',
        isRefund: true,
      ),
      LedgerEntry(
        id: 'income',
        walletId: wallet.id,
        amount: 20000,
        description: '普通收入',
        date: DateTime(2026, 6, 15),
        createdAt: DateTime(2026, 6, 15),
        type: EntryType.income,
        categoryId: 'salary',
      ),
    ];
    for (final entry in entries) {
      await store.addEntry(entry);
    }

    final period = AnalyticsPeriod.fromAnchor(
      AnalyticsPeriodKind.month,
      DateTime(2026, 6),
    );
    final analytics = AnalyticsEngine.build(
      period: period,
      entries: store.entries,
      categories: store.categories,
      wallets: store.wallets,
      budgets: store.budgets,
      budgetItems: store.budgetItems,
      now: period.end,
    );
    final deepDive = DeepDiveEngine.build(
      filter: DeepDiveFilter(start: period.start, end: period.end),
      entries: store.entries,
      categories: store.categories,
      wallets: store.wallets,
      budgets: store.budgets,
      budgetItems: store.budgetItems,
    );
    final report = await store.createReport(
      period.start,
      period.end,
      '一致性审计报告',
    );

    expect(analytics.expense, 13000);
    expect(analytics.reimbursed, 4000);
    expect(analytics.netExpense, 9000);
    expect(analytics.income, 20000);
    expect(analytics.cashFlow, 11000);

    expect(deepDive.grossExpense, analytics.expense);
    expect(deepDive.reimbursed, analytics.reimbursed);
    expect(deepDive.netExpense, analytics.netExpense);
    expect(deepDive.income, analytics.income);
    expect(deepDive.cashFlow, analytics.cashFlow);

    expect(report.totalExpense, analytics.expense);
    expect(report.reimbursedAmount, analytics.reimbursed);
    expect(report.netExpense, analytics.netExpense);
    expect(report.totalIncome, analytics.income);
    expect(report.cashFlow, analytics.cashFlow);
    expect(report.healthScore, analytics.healthScore);
  });
}
