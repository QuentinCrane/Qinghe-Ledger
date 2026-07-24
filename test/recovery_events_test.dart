import 'package:flutter_test/flutter_test.dart';

import 'package:qinghe_ledger/core/finance_calculations.dart';
import 'package:qinghe_ledger/models/entities.dart';
import 'package:qinghe_ledger/services/platform_storage.dart';
import 'package:qinghe_ledger/state/ledger_store.dart';

class _RecoveryStorage extends PlatformStorage {
  String data = '';

  @override
  Future<String> read() async => data;

  @override
  Future<void> write(String value) async => data = value;

  @override
  Future<String?> exportFile(String value) async => null;

  @override
  Future<String?> importFile() async => null;
}

void main() {
  test('reimbursements are independent events with different dates and wallets',
      () async {
    final store = LedgerStore(_RecoveryStorage())..soundEnabled = false;
    await store.initialize();
    final expenseWallet = store.wallets.first;
    final secondWallet = Wallet(
      id: 'reimbursement-wallet',
      name: '微信零钱',
      type: WalletType.daily,
      balance: 0,
      color: 0xFF67B99A,
    );
    await store.addWallet(secondWallet);

    final expense = LedgerEntry(
      id: 'may-expense',
      walletId: expenseWallet.id,
      amount: 10000,
      description: '出差住宿',
      date: DateTime(2026, 5, 10),
      createdAt: DateTime(2026, 5, 10),
      type: EntryType.expense,
      categoryId: 'housing',
      reimbursementExpected: 5000,
    );
    await store.addEntry(expense);

    await store.reimburse(
      expense.id,
      3000,
      expenseWallet.id,
      occurredAt: DateTime(2026, 7, 2),
    );
    await store.reimburse(
      expense.id,
      2000,
      secondWallet.id,
      occurredAt: DateTime(2026, 7, 15),
    );

    expect(store.reimbursementEvents, hasLength(2));
    expect(store.reimbursementEvents.map((event) => event.walletId),
        containsAll([expenseWallet.id, secondWallet.id]));
    expect(store.entries.single.reimbursedAmount, 5000);
    expect(store.entries.single.reimbursementStatus,
        ReimbursementStatus.reimbursed);
    expect(store.walletById(expenseWallet.id)!.balance, -7000);
    expect(store.walletById(secondWallet.id)!.balance, 2000);

    final restored = LedgerStore(_RecoveryStorage())..soundEnabled = false;
    await restored.importJson(store.exportJson(), persist: false);
    expect(restored.reimbursementEvents, hasLength(2));
    expect(restored.reimbursementEvents.map((event) => event.occurredAt),
        containsAll([DateTime(2026, 7, 2), DateTime(2026, 7, 15)]));
  });

  test(
      'reimbursement burden stays with expense while cash follows arrival date',
      () {
    final expense = LedgerEntry(
      id: 'may-expense-for-cash-test',
      walletId: 'wallet',
      amount: 10000,
      description: '五月支出',
      date: DateTime(2026, 5, 10),
      createdAt: DateTime(2026, 5, 10),
      type: EntryType.expense,
      categoryId: 'shopping',
      reimbursementExpected: 5000,
    );
    final event = ReimbursementEvent(
      id: 'july-reimbursement',
      expenseEntryId: expense.id,
      amount: 5000,
      occurredAt: DateTime(2026, 7, 2),
      createdAt: DateTime(2026, 7, 2),
      walletId: 'wallet',
    );

    final may = FinancialCalculations.periodTotals(
      [expense],
      reimbursementEvents: [event],
      cashReimbursementEvents: const [],
    );
    final july = FinancialCalculations.periodTotals(
      const [],
      reimbursementEvents: [event],
      cashReimbursementEvents: [event],
    );

    expect(may.netExpense, 5000);
    expect(may.cashFlow, -10000);
    expect(july.cashReimbursement, 5000);
    expect(july.cashFlow, 5000);
  });

  test('imported refund links to the original expense and lowers its bucket',
      () async {
    final store = LedgerStore(_RecoveryStorage())..soundEnabled = false;
    await store.initialize();
    final wallet = store.wallets.first;
    final batch = ImportBatch(
      id: 'refund-batch',
      source: 'wechat',
      fileName: 'wechat.csv',
      importedAt: DateTime(2026, 7, 20),
      walletId: wallet.id,
      importedCount: 0,
      skippedCount: 0,
      duplicateCount: 0,
      expenseAmount: 0,
      incomeAmount: 0,
      refundAmount: 0,
      affectsBalance: false,
      tags: const [],
      startDate: null,
      endDate: null,
    );
    final expense = LedgerEntry(
      id: 'wechat-expense',
      walletId: wallet.id,
      amount: 1000,
      description: '便利店',
      date: DateTime(2026, 7, 10),
      createdAt: DateTime(2026, 7, 20),
      type: EntryType.expense,
      categoryId: 'shopping',
      source: 'wechat',
      counterparty: '便利店',
      merchantOrderId: 'merchant-1',
      affectsBalance: false,
    );
    final refund = LedgerEntry(
      id: 'wechat-refund',
      walletId: wallet.id,
      amount: 300,
      description: '便利店退款',
      date: DateTime(2026, 7, 12),
      createdAt: DateTime(2026, 7, 20),
      type: EntryType.income,
      categoryId: 'refund',
      source: 'wechat',
      counterparty: '便利店',
      merchantOrderId: 'merchant-1',
      isRefund: true,
      affectsBalance: false,
    );

    await store.importStatementBatch(
      batch: batch,
      candidates: [expense, refund],
    );

    final importedExpense =
        store.entries.singleWhere((entry) => entry.id == expense.id);
    final importedRefund =
        store.entries.singleWhere((entry) => entry.id == refund.id);
    expect(importedRefund.refundForEntryId, expense.id);
    expect(importedRefund.refundMatchConfidence, RefundMatchConfidence.exact);
    expect(importedExpense.refundedAmount, 300);
    expect(importedExpense.budgetImpact, 700);
  });

  test(
      'wallet currency is enforced and reconciliation explains excluded imports',
      () async {
    final store = LedgerStore(_RecoveryStorage())..soundEnabled = false;
    await store.initialize();
    final wallet = store.wallets.first;
    await store.updatePreferences(currency: 'USD');
    expect(store.currency, 'USD');
    expect(store.wallets.first.currency, 'USD');

    final expense = LedgerEntry(
      id: 'excluded-history',
      walletId: wallet.id,
      amount: 1200,
      description: '历史导入',
      date: DateTime(2026, 7, 1),
      createdAt: DateTime(2026, 7, 1),
      type: EntryType.expense,
      categoryId: 'shopping',
      affectsBalance: false,
    );
    await store.addEntry(expense);
    final reconciliation = store.reconcileWallet(wallet.id);
    expect(reconciliation.periodExpense, 0);
    expect(reconciliation.currentBalance, reconciliation.expectedBalance);
    await expectLater(
      store.addWallet(
        const Wallet(
          id: 'cny-wallet',
          name: '人民币钱包',
          type: WalletType.daily,
          balance: 0,
          color: 0xFF67B99A,
        ),
      ),
      throwsStateError,
    );
  });

  test('linked goal reads wallet balance but explicitly remains unfrozen',
      () async {
    final store = LedgerStore(_RecoveryStorage())..soundEnabled = false;
    await store.initialize();
    final wallet = store.wallets.first;
    final goal = Goal(
      id: 'wallet-goal',
      name: '应急金',
      targetAmount: 5000,
      currentAmount: 1,
      deadline: null,
      icon: 'savings',
      color: 0xFF67B99A,
      linkedWalletId: wallet.id,
      autoTrackWallet: true,
    );
    expect(store.goalCurrentAmount(goal), wallet.balance);
    expect(goal.autoTrackWallet, isTrue);
  });
}
