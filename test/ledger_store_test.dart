import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:qinghe_ledger/models/entities.dart';
import 'package:qinghe_ledger/services/platform_storage.dart';
import 'package:qinghe_ledger/state/ledger_store.dart';

class FakePlatformStorage extends PlatformStorage {
  String data = '';
  String? importPayload;
  String? exportedPayload;

  @override
  Future<String> read() async => data;

  @override
  Future<void> write(String data) async {
    this.data = data;
  }

  @override
  Future<String?> exportFile(String data) async {
    exportedPayload = data;
    return 'memory://backup';
  }

  @override
  Future<String?> importFile() async => importPayload;
}

void main() {
  late FakePlatformStorage storage;
  late LedgerStore store;

  setUp(() async {
    storage = FakePlatformStorage();
    store = LedgerStore(storage);
    await store.initialize();
  });

  test('expense, reimbursement and delete form an exact wallet rollback',
      () async {
    final wallet = store.wallets.first;
    final entry = LedgerEntry(
      id: 'expense-1',
      walletId: wallet.id,
      amount: 10000,
      description: '住宿',
      date: DateTime(2026, 7, 1),
      createdAt: DateTime(2026, 7, 1),
      type: EntryType.expense,
      categoryId: 'housing',
      reimbursementExpected: 6000,
      reimbursementStatus: ReimbursementStatus.pending,
    );

    await store.addEntry(entry);
    expect(store.wallets.first.balance, -10000);
    expect(store.entries.single.budgetImpact, 10000);

    await store.reimburse(entry.id, 2500, wallet.id);
    expect(store.wallets.first.balance, -7500);
    expect(store.entries.single.reimbursedAmount, 2500);
    expect(store.entries.single.budgetImpact, 7500);

    await store.deleteEntry(entry.id);
    expect(store.wallets.first.balance, 0);
    expect(store.entries, isEmpty);
  });

  test('later partial reimbursements keep using the first destination',
      () async {
    final source = store.wallets.first;
    final destinationA = Wallet(
      id: 'refund-a',
      name: '工资卡',
      type: WalletType.daily,
      balance: 0,
      color: 0xFF56A98B,
    );
    final destinationB = Wallet(
      id: 'refund-b',
      name: '备用卡',
      type: WalletType.other,
      balance: 0,
      color: 0xFF6688CC,
    );
    await store.addWallet(destinationA);
    await store.addWallet(destinationB);

    final entry = LedgerEntry(
      id: 'expense-2',
      walletId: source.id,
      amount: 10000,
      description: '出差',
      date: DateTime(2026, 7, 2),
      createdAt: DateTime(2026, 7, 2),
      type: EntryType.expense,
      categoryId: 'transport',
      reimbursementExpected: 8000,
      reimbursementStatus: ReimbursementStatus.pending,
    );
    await store.addEntry(entry);
    await store.reimburse(entry.id, 3000, destinationA.id);
    await store.reimburse(entry.id, 2000, destinationB.id);

    expect(store.walletById(destinationA.id)!.balance, 5000);
    expect(store.walletById(destinationB.id)!.balance, 0);
    expect(store.entries.single.reimburseWalletId, destinationA.id);
  });

  test('editing transaction reverses old wallet and applies new wallet',
      () async {
    final oldWallet = store.wallets.first;
    final newWallet = Wallet(
      id: 'wallet-2',
      name: '储蓄卡',
      type: WalletType.savings,
      balance: 0,
      color: 0xFF6889C8,
    );
    await store.addWallet(newWallet);

    final entry = LedgerEntry(
      id: 'expense-3',
      walletId: oldWallet.id,
      amount: 5000,
      description: '餐饮',
      date: DateTime(2026, 7, 3),
      createdAt: DateTime(2026, 7, 3),
      type: EntryType.expense,
      categoryId: 'food',
    );
    await store.addEntry(entry);
    await store
        .updateEntry(entry.copyWith(walletId: newWallet.id, amount: 8000));

    expect(store.walletById(oldWallet.id)!.balance, 0);
    expect(store.walletById(newWallet.id)!.balance, -8000);
  });

  test('legacy yuan backup imports without double multiplication', () async {
    final legacy = jsonEncode({
      'wallets': [
        {
          'id': 'legacy-wallet',
          'name': '旧钱包',
          'type': 'daily',
          'balance': 12.34,
          'color': '#58B89A',
        }
      ],
      'expenses': [
        {
          'id': 'legacy-entry',
          'wallet_id': 'legacy-wallet',
          'amount': 1.5,
          'description': '测试',
          'expense_date': '2026-07-01T00:00:00.000',
          'type': 'expense',
          'category': 'food',
        }
      ],
      'budgets': [],
      'budgetItems': [],
      'goals': [],
      'reports': [],
    });

    await store.importJson(legacy, persist: false);

    expect(store.wallets.single.balance, 1234);
    expect(store.entries.single.amount, 150);
  });

  test('schema v6 export/import round trip preserves integer cents', () async {
    final exported = store.exportJson();
    final second = LedgerStore(FakePlatformStorage());
    await second.importJson(exported, persist: false);

    expect(second.toJsonMap()['schemaVersion'], 6);
    expect(second.wallets.first.balance, store.wallets.first.balance);
    expect(second.budgets.first.totalAmount, store.budgets.first.totalAmount);
  });

  test('legacy theme and budget item fallback remain compatible', () async {
    final legacy = jsonEncode({
      'wallets': [
        {
          'id': 'legacy-wallet',
          'name': '旧钱包',
          'type': 'daily',
          'balance': 0.0,
        }
      ],
      'expenses': [],
      'budgets': [
        {
          'id': 'legacy-budget',
          'name': '旧预算',
          'total_amount': 3000.0,
          'period': 'monthly',
          'created_at': '2026-07-02T00:00:00.000Z',
        }
      ],
      'budgetsNested': [
        {
          'id': 'legacy-budget',
          'items': [],
        }
      ],
      'budgetItems': [
        {
          'id': 'legacy-item',
          'budget_id': 'legacy-budget',
          'name': '餐饮',
          'budget_amount': 1200.0,
          'category': 'food',
        }
      ],
      'goals': [],
      'reports': [],
      'theme': {
        'themeMode': 'dark',
        'isDarkMode': false,
      },
    });

    await store.importJson(legacy, persist: false);

    expect(store.darkMode, isTrue);
    expect(store.budgetItems.single.id, 'legacy-item');
    expect(store.budgetItems.single.amount, 120000);
    expect(store.budgets.single.start, DateTime(2026, 7, 1));
  });

  test('budget template creates an independent budget and item ids', () async {
    final source = store.budgets.first;
    final template = await store.saveBudgetAsTemplate(
      source.id,
      name: '生活模板',
    );
    final created = await store.createBudgetFromTemplate(
      template: template,
      name: '八月预算',
      start: DateTime(2026, 8, 1),
      end: DateTime(2026, 8, 31, 23, 59, 59),
    );

    expect(store.budgetTemplates.single.name, '生活模板');
    expect(created.id, isNot(source.id));
    final sourceIds = store.budgetItems
        .where((item) => item.budgetId == source.id)
        .map((item) => item.id)
        .toSet();
    final createdItems =
        store.budgetItems.where((item) => item.budgetId == created.id).toList();
    expect(createdItems, hasLength(template.items.length));
    expect(createdItems.every((item) => !sourceIds.contains(item.id)), isTrue);
  });

  test('budget settlement freezes gross reimbursement net and category',
      () async {
    final budget = store.budgets.first;
    final item = store.budgetItems.first;
    final wallet = store.wallets.first;
    final expense = LedgerEntry(
      id: 'settle-expense',
      walletId: wallet.id,
      amount: 10000,
      description: '可报销餐饮',
      date: budget.start.add(const Duration(days: 2)),
      createdAt: budget.start.add(const Duration(days: 2)),
      type: EntryType.expense,
      categoryId: 'food',
      budgetId: budget.id,
      budgetItemId: item.id,
      reimbursementExpected: 6000,
      reimbursementStatus: ReimbursementStatus.pending,
    );
    await store.addEntry(expense);
    await store.reimburse(expense.id, 2500, wallet.id);

    final settlement = await store.settleBudget(
      budget.id,
      note: '月末复盘',
    );
    expect(settlement.grossExpense, 10000);
    expect(settlement.reimbursedAmount, 2500);
    expect(settlement.netSpent, 7500);
    expect(settlement.categoryTotals['food'], 7500);
    expect(settlement.note, '月末复盘');
    expect(store.budgetById(budget.id)!.status, BudgetStatus.archived);
  });

  test('report uses net expense after reimbursement', () async {
    final wallet = store.wallets.first;
    final expense = LedgerEntry(
      id: 'report-expense',
      walletId: wallet.id,
      amount: 10000,
      description: '差旅',
      date: DateTime(2026, 7, 10),
      createdAt: DateTime(2026, 7, 10),
      type: EntryType.expense,
      categoryId: 'transport',
      reimbursementExpected: 5000,
      reimbursementStatus: ReimbursementStatus.pending,
    );
    final income = LedgerEntry(
      id: 'report-income',
      walletId: wallet.id,
      amount: 20000,
      description: '收入',
      date: DateTime(2026, 7, 11),
      createdAt: DateTime(2026, 7, 11),
      type: EntryType.income,
      categoryId: 'salary',
    );
    await store.addEntry(expense);
    await store.reimburse(expense.id, 3000, wallet.id);
    await store.addEntry(income);

    final report = await store.createReport(
      DateTime(2026, 7, 1),
      DateTime(2026, 7, 31, 23, 59, 59),
      '七月报告',
    );
    expect(report.totalExpense, 10000);
    expect(report.reimbursedAmount, 3000);
    expect(report.netExpense, 7000);
    expect(report.cashFlow, 13000);
    expect(report.categoryTotals['transport'], 7000);
  });

  test('budget usage only counts entries inside its own period', () async {
    final budget = store.budgets.first;
    final item = store.budgetItems.first;
    final wallet = store.wallets.first;
    await store.addEntry(
      LedgerEntry(
        id: 'inside-period',
        walletId: wallet.id,
        amount: 4000,
        description: '预算期内',
        date: budget.start.add(const Duration(days: 1)),
        createdAt: budget.start.add(const Duration(days: 1)),
        type: EntryType.expense,
        categoryId: 'food',
        budgetId: budget.id,
        budgetItemId: item.id,
      ),
    );
    await store.addEntry(
      LedgerEntry(
        id: 'outside-period',
        walletId: wallet.id,
        amount: 9000,
        description: '预算期外',
        date: budget.end.add(const Duration(days: 2)),
        createdAt: budget.end.add(const Duration(days: 2)),
        type: EntryType.expense,
        categoryId: 'food',
        budgetId: budget.id,
        budgetItemId: item.id,
      ),
    );

    expect(store.spentForBudget(budget.id), 4000);
    expect(store.spentForItem(item.id), 4000);
  });

  test('schema v6 preserves local profile tags and full theme preferences',
      () async {
    await store.updateLocalProfile(
      name: '李屹轩',
      tags: const ['学生', '本地账本'],
      avatarValue: 'local-avatar-reference',
    );
    await store.setThemeMode('time');
    await store.updatePreferences(
      themeColor: 'cyan',
      themeIntensity: 'subtle',
      layoutDensity: 'compact',
      soundEnabled: false,
      privacyMode: true,
      weekStart: 0,
      currency: 'GBP',
      darkStartTime: '20:30',
      darkEndTime: '07:15',
    );

    final second = LedgerStore(FakePlatformStorage());
    await second.importJson(store.exportJson(), persist: false);

    expect(second.username, '李屹轩');
    expect(second.avatar, 'local-avatar-reference');
    expect(second.profileTags, containsAll(['学生', '本地账本']));
    expect(second.themeMode, 'time');
    expect(second.themeColor, 'cyan');
    expect(second.themeIntensity, 'subtle');
    expect(second.layoutDensity, 'compact');
    expect(second.soundEnabled, isFalse);
    expect(second.privacyMode, isTrue);
    expect(second.weekStart, 0);
    expect(second.currency, 'GBP');
    expect(second.darkStartTime, '20:30');
    expect(second.darkEndTime, '07:15');
    setMoneyMask(false);
  });

  test('budget item can be edited without changing its identity', () async {
    final original = store.budgetItems.first;
    final updated = original.copyWith(
      name: '日常餐饮',
      amount: 160000,
      categoryId: 'food',
      icon: 'restaurant',
    );
    await store.updateBudgetItem(updated);

    final actual =
        store.budgetItems.firstWhere((item) => item.id == original.id);
    expect(actual.id, original.id);
    expect(actual.budgetId, original.budgetId);
    expect(actual.name, '日常餐饮');
    expect(actual.amount, 160000);
  });

  test('import removes orphan budget items before repairing entry references',
      () async {
    final storage = FakePlatformStorage();
    final store = LedgerStore(storage);
    await store.initialize();

    await store.importJson(r'''
{
  "schemaVersion": 3,
  "wallets": [
    {"id":"wallet-1","name":"现金","type":"daily","balance":10000,"created_at":"2026-01-01T00:00:00.000"}
  ],
  "budgets": [
    {"id":"budget-valid","name":"有效预算","total_amount":50000,"period":"custom","start_date":"2026-01-01T00:00:00.000","end_date":"2026-01-31T23:59:59.999","created_at":"2026-01-01T00:00:00.000"}
  ],
  "budgetItems": [
    {"id":"item-orphan","budget_id":"budget-missing","name":"悬空小项","budget_amount":10000,"category":"food"}
  ],
  "expenses": [
    {"id":"entry-1","wallet_id":"wallet-1","budget_id":"budget-valid","budget_item_id":"item-orphan","amount":1000,"description":"测试","expense_date":"2026-01-02T00:00:00.000","created_at":"2026-01-02T00:00:00.000","type":"expense","category":"food"}
  ]
}
''');

    expect(store.budgetItems, isEmpty);
    expect(store.entries.single.budgetId, isNull);
    expect(store.entries.single.budgetItemId, isNull);
  });

  test('legacy category ids, aliases and template references stay canonical',
      () async {
    final payload = jsonEncode({
      'schemaVersion': 3,
      'wallets': [
        {
          'id': 'wallet',
          'name': '钱包',
          'type': 'daily',
          'balance': 0,
        }
      ],
      'expenses': [
        {
          'id': 'education-entry',
          'wallet_id': 'wallet',
          'amount': 1200,
          'description': '教材',
          'expense_date': '2026-07-01T00:00:00.000Z',
          'type': 'expense',
          'category': 'education',
        },
        {
          'id': 'study-alias',
          'wallet_id': 'wallet',
          'amount': 800,
          'description': '课程',
          'expense_date': '2026-07-02T00:00:00.000Z',
          'type': 'expense',
          'category': 'study',
        },
        {
          'id': 'income-alias',
          'wallet_id': 'wallet',
          'amount': 1000,
          'description': '其他收入',
          'expense_date': '2026-07-03T00:00:00.000Z',
          'type': 'income',
          'category': 'other-income',
        },
      ],
      'budgets': [
        {
          'id': 'budget',
          'name': '预算',
          'total_amount': 5000,
          'start_date': '2026-07-01T00:00:00.000Z',
          'end_date': '2026-07-31T23:59:59.000Z',
          'status': 'active',
          'created_at': '2026-07-01T00:00:00.000Z',
        }
      ],
      'budgetItems': [
        {
          'id': 'medical-item',
          'budget_id': 'budget',
          'name': '医疗',
          'budget_amount': 2000,
          'category': 'health',
        }
      ],
      'budgetTemplates': [
        {
          'id': 'template',
          'name': '模板',
          'totalAmount': 1000,
          'created_at': '2026-07-01T00:00:00.000Z',
          'items': [
            {
              'name': '其他',
              'budget_amount': 1000,
              'category': 'other-expense',
            }
          ],
        }
      ],
      'goals': [],
      'reports': [],
    });

    await store.importJson(payload, persist: false);

    expect(store.entries[0].categoryId, 'education');
    expect(store.entries[1].categoryId, 'education');
    expect(store.entries[2].categoryId, 'other_income');
    expect(store.budgetItems.single.categoryId, 'medical');
    expect(store.budgetTemplates.single.items.single.categoryId, 'other');
    expect(
      store.categories.map((item) => item.id),
      containsAll(['clothing', 'investment', 'part_time', 'gift']),
    );
  });

  test('legacy metadata survives import and schema v6 export', () async {
    final payload = jsonEncode({
      'schemaVersion': 3,
      'wallets': [
        {
          'id': 'wallet-meta',
          'user_id': 'legacy-user',
          'name': '元数据钱包',
          'type': 'daily',
          'balance': 1234,
          'created_at': '2026-06-01T12:00:00.000Z',
        }
      ],
      'expenses': [],
      'budgets': [
        {
          'id': 'budget-meta',
          'user_id': 'legacy-user',
          'name': '元数据预算',
          'total_amount': 5000,
          'start_date': '2026-07-01T00:00:00.000Z',
          'end_date': '2026-07-31T23:59:59.000Z',
          'status': 'active',
          'created_at': '2026-06-20T00:00:00.000Z',
        }
      ],
      'budgetItems': [
        {
          'id': 'item-meta',
          'budget_id': 'budget-meta',
          'name': '餐饮',
          'budget_amount': 1000,
          'category': 'food',
          'created_at': '2026-06-21T00:00:00.000Z',
        }
      ],
      'goals': [
        {
          'id': 'goal-meta',
          'user_id': 'legacy-user',
          'name': '电脑',
          'target_amount': 100000,
          'current_amount': 25000,
          'created_at': '2026-05-01T00:00:00.000Z',
        }
      ],
      'reports': [],
    });

    await store.importJson(payload, persist: false);
    final exported = store.toJsonMap();
    final wallet = (exported['wallets'] as List).single as Map;
    final budget = (exported['budgets'] as List).single as Map;
    final item = (exported['budgetItems'] as List).single as Map;
    final goal = (exported['goals'] as List).single as Map;

    expect(wallet['user_id'], 'legacy-user');
    expect(wallet['created_at'], contains('2026-06-01'));
    expect(budget['user_id'], 'legacy-user');
    expect(item['created_at'], contains('2026-06-21'));
    expect(goal['user_id'], 'legacy-user');
    expect(goal['created_at'], contains('2026-05-01'));
  });

  test('custom category can be renamed but default category cannot', () async {
    const category = Category(
      id: 'custom-category',
      name: '咖啡',
      icon: 'restaurant',
      type: EntryType.expense,
      isCustom: true,
    );
    await store.addCategory(category);

    expect(
      await store.updateCategory(category.copyWith(name: '咖啡与茶')),
      isTrue,
    );
    expect(store.categoryById(category.id)!.name, '咖啡与茶');
    expect(
      await store.updateCategory(
        store.categoryById('food')!.copyWith(name: '新的餐饮'),
      ),
      isFalse,
    );
  });

  test('schema v6 preserves detailed preferences and default entry choices',
      () async {
    final wallet = store.wallets.first;
    await store.updatePreferences(
      defaultWalletId: wallet.id,
      defaultExpenseCategoryId: 'transport',
      defaultIncomeCategoryId: 'salary',
      defaultEntryType: 'income',
      analyticsRangeDays: 180,
      analyticsUseNetExpense: false,
      showCents: false,
      confirmBeforeDelete: false,
      showHealthScore: false,
    );

    final restored = LedgerStore(FakePlatformStorage());
    await restored.importJson(store.exportJson(), persist: false);

    expect(restored.toJsonMap()['schemaVersion'], 6);
    expect(restored.defaultWalletId, wallet.id);
    expect(restored.defaultExpenseCategoryId, 'transport');
    expect(restored.defaultIncomeCategoryId, 'salary');
    expect(restored.defaultEntryType, 'income');
    expect(restored.analyticsRangeDays, 180);
    expect(restored.analyticsUseNetExpense, isFalse);
    expect(restored.showCents, isFalse);
    expect(restored.confirmBeforeDelete, isFalse);
    expect(restored.showHealthScore, isFalse);
  });

  test(
      'report snapshot stores detailed trend, note, sections and recommendations',
      () async {
    final wallet = store.wallets.first;
    await store.addEntry(
      LedgerEntry(
        id: 'report-expense',
        walletId: wallet.id,
        amount: 12000,
        description: '差旅住宿',
        date: DateTime(2026, 7, 2, 20),
        createdAt: DateTime(2026, 7, 2),
        type: EntryType.expense,
        categoryId: 'housing',
        reimbursementExpected: 6000,
        reimbursedAmount: 2000,
        reimbursementStatus: ReimbursementStatus.partial,
      ),
    );
    await store.addEntry(
      LedgerEntry(
        id: 'report-income',
        walletId: wallet.id,
        amount: 30000,
        description: '兼职收入',
        date: DateTime(2026, 7, 3, 9),
        createdAt: DateTime(2026, 7, 3),
        type: EntryType.income,
        categoryId: 'part_time',
      ),
    );

    final report = await store.createReport(
      DateTime(2026, 7, 1),
      DateTime(2026, 9, 30, 23, 59, 59),
      '第三季度报告',
      note: '暑期项目期间差旅较多',
      includedSections: const ['overview', 'trend', 'risk'],
    );

    expect(report.reportType, 'quarter');
    expect(report.extendedStats['note'], '暑期项目期间差旅较多');
    expect(report.extendedStats['includedSections'], contains('risk'));
    expect(report.extendedStats['dailyDetailed'], isNotEmpty);
    expect(report.extendedStats['recommendations'], isNotEmpty);
    expect(report.extendedStats['reportSchemaVersion'], 3);
  });

  test('duplicate cleanup removes later exact record and rolls back balance',
      () async {
    final wallet = store.wallets.first;
    LedgerEntry duplicate(String id, DateTime createdAt) => LedgerEntry(
          id: id,
          walletId: wallet.id,
          amount: 1000,
          description: '重复早餐',
          date: DateTime(2026, 7, 6, 8),
          createdAt: createdAt,
          type: EntryType.expense,
          categoryId: 'food',
        );

    await store.addEntry(duplicate('duplicate-a', DateTime(2026, 7, 6, 8)));
    await store.addEntry(duplicate('duplicate-b', DateTime(2026, 7, 6, 8, 1)));
    expect(store.wallets.first.balance, -2000);

    final removed = await store.removeExactDuplicateEntries();
    expect(removed, 1);
    expect(store.entries.where((entry) => entry.description == '重复早餐'),
        hasLength(1));
    expect(store.wallets.first.balance, -1000);
  });

  test('report type requires complete natural period boundaries', () async {
    final month = await store.createReport(
      DateTime(2026, 7, 1),
      DateTime(2026, 7, 31, 23, 59, 59, 999),
      '完整月',
    );
    final partialMonth = await store.createReport(
      DateTime(2026, 7, 2),
      DateTime(2026, 7, 31, 23, 59, 59, 999),
      '部分月',
    );
    final quarter = await store.createReport(
      DateTime(2026, 7, 1),
      DateTime(2026, 9, 30, 23, 59, 59, 999),
      '完整季度',
    );
    final year = await store.createReport(
      DateTime(2026, 1, 1),
      DateTime(2026, 12, 31, 23, 59, 59, 999),
      '完整年度',
    );

    expect(month.reportType, 'month');
    expect(partialMonth.reportType, 'custom');
    expect(quarter.reportType, 'quarter');
    expect(year.reportType, 'year');
  });

  test(
      'statement import records preview skips and undo restores wallet exactly',
      () async {
    final wallet = store.wallets.first;
    final batch = ImportBatch(
      id: 'statement-batch-1',
      source: 'wechat',
      fileName: '微信支付账单.xlsx',
      importedAt: DateTime(2026, 7, 23, 14),
      walletId: wallet.id,
      importedCount: 0,
      skippedCount: 0,
      duplicateCount: 0,
      expenseAmount: 0,
      incomeAmount: 0,
      refundAmount: 0,
      affectsBalance: true,
      tags: const ['外部账单', '微信支付'],
      startDate: null,
      endDate: null,
      note: '真实账单导入测试',
    );
    final expense = LedgerEntry(
      id: 'wechat-expense',
      walletId: wallet.id,
      amount: 1000,
      description: '便利店 · 日用百货',
      date: DateTime(2026, 7, 20, 12, 30),
      createdAt: DateTime(2026, 7, 23, 14),
      type: EntryType.expense,
      categoryId: 'shopping',
      tags: const ['外部账单', '微信支付'],
      source: 'wechat',
      externalId: 'wx-order-1',
      counterparty: '便利店',
      originalCategory: '商户消费',
      paymentMethod: '零钱',
      transactionStatus: '支付成功',
      rawNote: '商户单号：merchant-1',
      importBatchId: batch.id,
      affectsBalance: true,
    );
    final refund = LedgerEntry(
      id: 'wechat-refund',
      walletId: wallet.id,
      amount: 300,
      description: '便利店退款',
      date: DateTime(2026, 7, 21, 9),
      createdAt: DateTime(2026, 7, 23, 14),
      type: EntryType.income,
      categoryId: 'refund',
      tags: const ['外部账单', '微信支付', '退款'],
      source: 'wechat',
      externalId: 'wx-order-2',
      counterparty: '便利店',
      originalCategory: '退款',
      paymentMethod: '零钱',
      transactionStatus: '已退款',
      importBatchId: batch.id,
      affectsBalance: true,
      isRefund: true,
    );

    final result = await store.importStatementBatch(
      batch: batch,
      candidates: [expense, refund],
      preSkippedCount: 4,
      preDuplicateCount: 2,
    );

    expect(result.importedCount, 2);
    expect(result.skippedCount, 4);
    expect(result.duplicateCount, 2);
    expect(store.walletById(wallet.id)!.balance, -700);
    expect(store.importBatches.single.importedCount, 2);
    expect(store.importBatches.single.skippedCount, 4);
    expect(store.importBatches.single.duplicateCount, 2);
    expect(store.importBatches.single.expenseAmount, 1000);
    expect(store.importBatches.single.incomeAmount, 0);
    expect(store.importBatches.single.refundAmount, 300);

    final restored = LedgerStore(FakePlatformStorage());
    await restored.importJson(store.exportJson(), persist: false);
    final imported =
        restored.entries.firstWhere((entry) => entry.id == expense.id);
    expect(imported.source, 'wechat');
    expect(imported.externalId, 'wx-order-1');
    expect(imported.counterparty, '便利店');
    expect(imported.originalCategory, '商户消费');
    expect(imported.paymentMethod, '零钱');
    expect(imported.transactionStatus, '支付成功');
    expect(imported.importBatchId, batch.id);
    expect(restored.importBatches.single.fileName, '微信支付账单.xlsx');

    expect(await restored.undoImportBatch(batch.id), isTrue);
    expect(restored.entries.where((entry) => entry.importBatchId == batch.id),
        isEmpty);
    expect(restored.importBatches, isEmpty);
    expect(restored.walletById(wallet.id)!.balance, 0);
  });

  test('import batch keeps skipped and duplicate counters disjoint', () async {
    final wallet = store.wallets.first;
    final existing = LedgerEntry(
      id: 'existing-import',
      walletId: wallet.id,
      amount: 1800,
      description: '重复候选',
      date: DateTime(2026, 7, 20),
      createdAt: DateTime(2026, 7, 20),
      type: EntryType.expense,
      categoryId: 'shopping',
      source: 'alipay',
      externalId: 'duplicate-order',
      affectsBalance: false,
    );
    await store.addEntry(existing);
    final batch = ImportBatch(
      id: 'duplicate-batch',
      source: 'alipay',
      fileName: '支付宝交易明细.csv',
      importedAt: DateTime(2026, 7, 23),
      walletId: wallet.id,
      importedCount: 0,
      skippedCount: 0,
      duplicateCount: 0,
      expenseAmount: 0,
      incomeAmount: 0,
      refundAmount: 0,
      affectsBalance: false,
      tags: const ['支付宝'],
      startDate: null,
      endDate: null,
    );

    final result = await store.importStatementBatch(
      batch: batch,
      candidates: [existing.copyWith(description: '仍是同一订单')],
      preSkippedCount: 3,
      preDuplicateCount: 1,
    );

    expect(result.importedCount, 0);
    expect(result.skippedCount, 3);
    expect(result.duplicateCount, 2);
    expect(store.importBatches.first.skippedCount, 3);
    expect(store.importBatches.first.duplicateCount, 2);
  });

  test(
      'editing imported entry with copyWith keeps source metadata and balance policy',
      () async {
    final imported = LedgerEntry(
      id: 'alipay-entry',
      walletId: store.wallets.first.id,
      amount: 880,
      description: '咖啡店',
      date: DateTime(2026, 7, 22, 10),
      createdAt: DateTime(2026, 7, 23),
      type: EntryType.expense,
      categoryId: 'food',
      tags: const ['外部账单', '支付宝'],
      source: 'alipay',
      externalId: 'ali-order-1',
      counterparty: '咖啡店',
      originalCategory: '餐饮美食',
      paymentMethod: '余额宝',
      transactionStatus: '交易成功',
      rawNote: '早餐',
      importBatchId: 'ali-batch',
      affectsBalance: false,
    );

    final edited = imported.copyWith(description: '咖啡店 · 早餐', amount: 980);
    expect(edited.source, imported.source);
    expect(edited.externalId, imported.externalId);
    expect(edited.counterparty, imported.counterparty);
    expect(edited.originalCategory, imported.originalCategory);
    expect(edited.paymentMethod, imported.paymentMethod);
    expect(edited.transactionStatus, imported.transactionStatus);
    expect(edited.rawNote, imported.rawNote);
    expect(edited.importBatchId, imported.importBatchId);
    expect(edited.affectsBalance, isFalse);
  });

  test(
      'report treats imported platform refund as deduction not ordinary income',
      () async {
    final wallet = store.wallets.first;
    await store.addEntry(
      LedgerEntry(
        id: 'platform-original-expense',
        walletId: wallet.id,
        amount: 5000,
        description: '微信商户消费',
        date: DateTime(2026, 7, 10, 12),
        createdAt: DateTime(2026, 7, 23),
        type: EntryType.expense,
        categoryId: 'shopping',
        source: 'wechat',
        externalId: 'wx-original',
        importBatchId: 'wx-batch',
        affectsBalance: false,
      ),
    );
    await store.addEntry(
      LedgerEntry(
        id: 'platform-refund',
        walletId: wallet.id,
        amount: 2000,
        description: '微信退款',
        date: DateTime(2026, 7, 12, 9),
        createdAt: DateTime(2026, 7, 23),
        type: EntryType.income,
        categoryId: 'refund',
        source: 'wechat',
        externalId: 'wx-refund',
        importBatchId: 'wx-batch',
        affectsBalance: false,
        isRefund: true,
      ),
    );
    await store.addEntry(
      LedgerEntry(
        id: 'ordinary-income',
        walletId: wallet.id,
        amount: 10000,
        description: '兼职收入',
        date: DateTime(2026, 7, 15, 18),
        createdAt: DateTime(2026, 7, 23),
        type: EntryType.income,
        categoryId: 'part_time',
        source: 'manual',
      ),
    );

    final report = await store.createReport(
      DateTime(2026, 7, 1),
      DateTime(2026, 7, 31, 23, 59, 59, 999),
      '七月平台退款报告',
    );

    expect(report.totalExpense, 5000);
    expect(report.totalIncome, 10000);
    expect(report.reimbursedAmount, 2000);
    expect(report.netExpense, 3000);
    expect(report.cashFlow, 7000);
    expect(report.extendedStats['refundAmount'], 2000);
    expect(report.extendedStats['expenseReimbursementAmount'], 0);
    final sources = report.extendedStats['sourceData'] as List;
    final wechat = sources.cast<Map>().firstWhere(
          (item) => item['source'] == 'wechat',
        );
    expect(wechat['grossExpense'], 5000);
    expect(wechat['refundAmount'], 2000);
    expect(wechat['netExpense'], 3000);
  });

  test('manual refresh reloads the latest local snapshot', () async {
    final snapshot = store.toJsonMap();
    final wallets = (snapshot['wallets'] as List).cast<Map<String, dynamic>>();
    wallets.first['name'] = '刷新后的钱包';
    wallets.first['icon'] = 'bank';
    storage.data = jsonEncode(snapshot);

    final refreshed = await store.refreshFromDisk();

    expect(refreshed, isTrue);
    expect(store.wallets.first.name, '刷新后的钱包');
    expect(store.wallets.first.icon, 'bank');
  });

  test('excluded neutral entries never consume a budget', () async {
    final budget = Budget(
      id: 'neutral-budget',
      name: '中性流水预算',
      totalAmount: 100000,
      start: DateTime(2026, 7, 1),
      end: DateTime(2026, 7, 31, 23, 59, 59),
      status: BudgetStatus.active,
      createdAt: DateTime(2026, 7, 1),
    );
    await store.addBudget(budget);
    await store.addEntry(
      LedgerEntry(
        id: 'neutral-budget-entry',
        walletId: store.wallets.first.id,
        amount: 50000,
        description: '余额宝账户互转',
        date: DateTime(2026, 7, 8),
        createdAt: DateTime(2026, 7, 8),
        type: EntryType.expense,
        categoryId: 'fund_transfer',
        budgetId: budget.id,
        source: 'alipay',
        affectsBalance: false,
        excludeFromAnalytics: true,
      ),
    );

    expect(store.spentForBudget(budget.id), 0);
    final settlement = await store.settleBudget(budget.id);
    expect(settlement.grossExpense, 0);
    expect(settlement.netSpent, 0);
    expect(settlement.transactionCount, 0);
  });

  test('deleting budget detaches entries and keeps financial history intact',
      () async {
    final wallet = store.wallets.first;
    final budget = Budget(
      id: 'delete-budget',
      name: '待删除预算',
      totalAmount: 50000,
      start: DateTime(2026, 7, 1),
      end: DateTime(2026, 7, 31, 23, 59, 59),
      status: BudgetStatus.active,
      createdAt: DateTime(2026, 7, 1),
    );
    final item = BudgetItem(
      id: 'delete-item',
      budgetId: budget.id,
      name: '餐饮',
      amount: 20000,
      categoryId: 'food',
      icon: 'restaurant',
      color: 0xFF67B99A,
    );
    await store.addBudget(budget);
    await store.addBudgetItem(item);
    await store.addEntry(
      LedgerEntry(
        id: 'linked-entry',
        walletId: wallet.id,
        amount: 3000,
        description: '关联流水',
        date: DateTime(2026, 7, 5),
        createdAt: DateTime(2026, 7, 5),
        type: EntryType.expense,
        categoryId: 'food',
        budgetId: budget.id,
        budgetItemId: item.id,
      ),
    );
    final balanceBeforeDelete = store.walletById(wallet.id)!.balance;
    final settlement = await store.settleBudget(budget.id, note: '保留档案');

    final impact = await store.deleteBudget(budget.id);

    expect(impact.itemCount, 1);
    expect(impact.linkedEntryCount, 1);
    expect(impact.settlementCount, 1);
    expect(store.budgetById(budget.id), isNull);
    expect(store.budgetItems.where((value) => value.budgetId == budget.id),
        isEmpty);
    expect(
        store.entries
            .singleWhere((entry) => entry.id == 'linked-entry')
            .budgetId,
        isNull);
    expect(
        store.entries
            .singleWhere((entry) => entry.id == 'linked-entry')
            .budgetItemId,
        isNull);
    expect(store.walletById(wallet.id)!.balance, balanceBeforeDelete);
    expect(store.budgetSettlements.map((value) => value.id),
        contains(settlement.id));
  });

  test('budget deletion can also remove frozen settlement snapshots', () async {
    final budget = Budget(
      id: 'delete-all-budget',
      name: '连档案删除',
      totalAmount: 10000,
      start: DateTime(2026, 6, 1),
      end: DateTime(2026, 6, 30, 23, 59, 59),
      status: BudgetStatus.active,
      createdAt: DateTime(2026, 6, 1),
    );
    await store.addBudget(budget);
    await store.settleBudget(budget.id);

    await store.deleteBudget(budget.id, deleteSettlements: true);

    expect(store.budgetById(budget.id), isNull);
    expect(
      store.budgetSettlements.where((value) => value.budgetId == budget.id),
      isEmpty,
    );
  });

  test('repair only converts Alipay investment yield and preserves wallet',
      () async {
    final wallet = store.wallets.first;
    final originalBalance = wallet.balance;
    final batch = ImportBatch(
      id: 'legacy-alipay-batch',
      source: 'alipay',
      fileName: '支付宝交易明细.csv',
      importedAt: DateTime(2026, 7, 23),
      walletId: wallet.id,
      importedCount: 2,
      skippedCount: 0,
      duplicateCount: 0,
      expenseAmount: 0,
      incomeAmount: 0,
      refundAmount: 0,
      affectsBalance: false,
      tags: const ['支付宝', '外部账单'],
      startDate: DateTime(2026, 7, 1),
      endDate: DateTime(2026, 7, 2),
    );
    final legacyYield = LedgerEntry(
      id: 'legacy-alipay-yield',
      walletId: wallet.id,
      amount: 12,
      description: '余额宝',
      date: DateTime(2026, 7, 1),
      createdAt: DateTime(2026, 7, 23),
      type: EntryType.expense,
      categoryId: 'investment',
      tags: const ['支付宝', '不计收支'],
      source: 'alipay',
      externalId: 'yield-1',
      counterparty: '余额宝',
      originalCategory: '投资理财',
      paymentMethod: '余额宝',
      transactionStatus: '交易成功',
      rawNote: '原商品:余额宝-收益发放',
      importBatchId: batch.id,
      affectsBalance: false,
      excludeFromAnalytics: true,
    );
    final transfer = LedgerEntry(
      id: 'legacy-alipay-transfer',
      walletId: wallet.id,
      amount: 150000,
      description: '余额宝',
      date: DateTime(2026, 7, 2),
      createdAt: DateTime(2026, 7, 23),
      type: EntryType.expense,
      categoryId: 'fund_transfer',
      tags: const ['支付宝', '不计收支'],
      source: 'alipay',
      externalId: 'transfer-1',
      counterparty: '余额宝',
      originalCategory: '投资理财',
      paymentMethod: '账户余额',
      transactionStatus: '交易成功',
      rawNote: '原商品:转账收款到余额宝',
      importBatchId: batch.id,
      affectsBalance: false,
      excludeFromAnalytics: true,
    );

    await store.importStatementBatch(
      batch: batch,
      candidates: [legacyYield, transfer],
      keepDuplicates: true,
    );
    expect(store.alipayInvestmentIncomeRepairCount, 1);

    final repaired = await store.repairAlipayInvestmentIncomeDirections();

    expect(repaired, 1);
    final repairedEntry =
        store.entries.singleWhere((entry) => entry.id == legacyYield.id);
    final untouchedTransfer =
        store.entries.singleWhere((entry) => entry.id == transfer.id);
    expect(repairedEntry.type, EntryType.income);
    expect(repairedEntry.categoryId, 'investment');
    expect(repairedEntry.excludeFromAnalytics, isFalse);
    expect(repairedEntry.tags, contains('投资收益'));
    expect(repairedEntry.tags, isNot(contains('不计收支')));
    expect(untouchedTransfer.type, EntryType.expense);
    expect(untouchedTransfer.excludeFromAnalytics, isTrue);
    expect(store.walletById(wallet.id)!.balance, originalBalance);
    expect(store.importBatches.single.incomeAmount, 12);
    expect(store.importBatches.single.expenseAmount, 0);
  });

  test('report preserves excess platform refund as positive cash movement',
      () async {
    final wallet = store.wallets.first;
    await store.addEntry(
      LedgerEntry(
        id: 'small-current-expense',
        walletId: wallet.id,
        amount: 2000,
        description: '本期消费',
        date: DateTime(2026, 6, 3),
        createdAt: DateTime(2026, 6, 3),
        type: EntryType.expense,
        categoryId: 'shopping',
      ),
    );
    await store.addEntry(
      LedgerEntry(
        id: 'large-old-refund',
        walletId: wallet.id,
        amount: 5000,
        description: '上期消费退款',
        date: DateTime(2026, 6, 4),
        createdAt: DateTime(2026, 6, 4),
        type: EntryType.income,
        categoryId: 'refund',
        source: 'wechat',
        isRefund: true,
      ),
    );
    await store.addEntry(
      LedgerEntry(
        id: 'small-income',
        walletId: wallet.id,
        amount: 1000,
        description: '普通收入',
        date: DateTime(2026, 6, 5),
        createdAt: DateTime(2026, 6, 5),
        type: EntryType.income,
        categoryId: 'part_time',
      ),
    );

    final report = await store.createReport(
      DateTime(2026, 6, 1),
      DateTime(2026, 6, 30, 23, 59, 59, 999),
      '退款现金流审计',
    );

    expect(report.totalExpense, 2000);
    expect(report.totalIncome, 1000);
    expect(report.reimbursedAmount, 5000);
    expect(report.netExpense, 0);
    expect(report.cashFlow, 4000);
    expect(report.savingsRate, 1);
  });
}
