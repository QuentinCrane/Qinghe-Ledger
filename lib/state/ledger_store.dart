import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart' hide Category;
import 'package:flutter/services.dart';

import '../core/finance_calculations.dart';
import '../models/entities.dart';
import '../services/platform_storage.dart';

class BudgetDeleteImpact {
  const BudgetDeleteImpact({
    required this.budgetId,
    required this.budgetName,
    required this.itemCount,
    required this.linkedEntryCount,
    required this.settlementCount,
  });

  final String budgetId;
  final String budgetName;
  final int itemCount;
  final int linkedEntryCount;
  final int settlementCount;

  bool get hasLinkedData =>
      itemCount > 0 || linkedEntryCount > 0 || settlementCount > 0;
}

class LedgerStore extends ChangeNotifier {
  LedgerStore(this._storage);

  final PlatformStorage _storage;

  bool loading = true;
  bool darkMode = false;
  bool reducedMotion = false;
  int selectedTab = 0;

  // Local profile and presentation preferences retained for compatibility with
  // the original Qinghe backup schema. They remain fully local and do not
  // imply an account or cloud service.
  String username = '青荷用户';
  String avatar = '';
  bool setupCompleted = true;
  List<String> profileTags = [];
  String themeMode = 'light';
  String themeColor = 'emerald';
  String themeIntensity = 'bold';
  String layoutDensity = 'standard';
  bool soundEnabled = true;
  bool privacyMode = false;
  int weekStart = 1;
  String currency = 'CNY';
  String darkStartTime = '18:00';
  String darkEndTime = '06:00';
  String? defaultWalletId;
  String? defaultExpenseCategoryId;
  String? defaultIncomeCategoryId;
  String defaultEntryType = 'expense';
  int analyticsRangeDays = 90;
  bool analyticsUseNetExpense = true;
  bool useCustomAccountingCalendar = false;
  int accountingCycleStartDay = 1;
  int fiscalYearStartMonth = 1;
  bool showCents = true;
  bool confirmBeforeDelete = true;
  bool showHealthScore = true;
  String launcherIconId = 'default';
  int dataRevision = 0;

  static const int maxBackupBytes = 25 * 1024 * 1024;
  static const int maxEntryCount = 50000;

  List<Wallet> wallets = [];
  List<Category> categories = [];
  List<LedgerEntry> entries = [];
  List<ReimbursementEvent> reimbursementEvents = [];
  List<Budget> budgets = [];
  List<BudgetItem> budgetItems = [];
  List<BudgetTemplate> budgetTemplates = [];
  List<BudgetSettlement> budgetSettlements = [];
  List<Goal> goals = [];
  List<ReportSnapshot> reports = [];
  List<ImportBatch> importBatches = [];

  Future<void> initialize() async {
    try {
      final raw = await _storage.read();
      if (raw.trim().isEmpty) {
        _seed();
        await _persist();
      } else {
        await importJson(raw, persist: false);
      }
    } catch (error, stackTrace) {
      debugPrint('Failed to initialize ledger: $error\n$stackTrace');
      _seed();
      await _persist();
    } finally {
      loading = false;
      notifyListeners();
    }
  }

  Future<bool> refreshFromDisk() async {
    final previousLoading = loading;
    loading = true;
    notifyListeners();
    try {
      final raw = await _storage.read();
      if (raw.trim().isEmpty) return false;
      await importJson(raw, persist: false);
      return true;
    } catch (error, stackTrace) {
      debugPrint('Failed to refresh ledger: $error\n$stackTrace');
      return false;
    } finally {
      loading = previousLoading;
      notifyListeners();
    }
  }

  Future<void> rebuildDerivedData() async {
    _repairImportedReferences();
    await _changed();
  }

  void _seed() {
    final now = DateTime.now();
    final wallet = Wallet(
      id: newId(),
      name: '日常钱包',
      type: WalletType.daily,
      balance: 0,
      color: 0xFF58B89A,
    );
    final budget = Budget(
      id: newId(),
      name: '${now.year}年${now.month}月预算',
      totalAmount: 300000,
      start: DateTime(now.year, now.month),
      end: DateTime(now.year, now.month + 1)
          .subtract(const Duration(seconds: 1)),
      status: BudgetStatus.active,
      createdAt: now,
    );

    wallets = [wallet];
    categories = [...defaultCategories];
    entries = [];
    budgets = [budget];
    budgetItems = [
      BudgetItem(
        id: newId(),
        budgetId: budget.id,
        name: '餐饮',
        amount: 120000,
        categoryId: 'food',
        icon: 'restaurant',
        color: 0xFFFFA86B,
      ),
      BudgetItem(
        id: newId(),
        budgetId: budget.id,
        name: '交通',
        amount: 50000,
        categoryId: 'transport',
        icon: 'directions_bus',
        color: 0xFF65A9E8,
      ),
    ];
    budgetTemplates = [];
    budgetSettlements = [];
    goals = [];
    reports = [];
    importBatches = [];
    username = '青荷用户';
    avatar = '';
    setupCompleted = true;
    profileTags = [];
    themeMode = 'light';
    themeColor = 'emerald';
    themeIntensity = 'bold';
    layoutDensity = 'standard';
    soundEnabled = true;
    privacyMode = false;
    setMoneyMask(false);
    weekStart = 1;
    currency = 'CNY';
    setMoneyCurrency(currency);
    darkStartTime = '18:00';
    darkEndTime = '06:00';
    defaultWalletId = wallet.id;
    defaultExpenseCategoryId = 'food';
    defaultIncomeCategoryId = 'salary';
    defaultEntryType = 'expense';
    analyticsRangeDays = 90;
    analyticsUseNetExpense = true;
    useCustomAccountingCalendar = false;
    accountingCycleStartDay = 1;
    fiscalYearStartMonth = 1;
    showCents = true;
    setMoneyShowCents(true);
    confirmBeforeDelete = true;
    showHealthScore = true;
    launcherIconId = 'default';
  }

  List<Category> get defaultCategories => const [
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
          id: 'shopping',
          name: '购物',
          icon: 'shopping_bag',
          type: EntryType.expense,
        ),
        Category(
          id: 'entertainment',
          name: '娱乐',
          icon: 'sports_esports',
          type: EntryType.expense,
        ),
        Category(
          id: 'education',
          name: '教育',
          icon: 'school',
          type: EntryType.expense,
        ),
        Category(
          id: 'medical',
          name: '医疗',
          icon: 'health_and_safety',
          type: EntryType.expense,
        ),
        Category(
          id: 'clothing',
          name: '服饰',
          icon: 'checkroom',
          type: EntryType.expense,
        ),
        Category(
          id: 'housing',
          name: '居住',
          icon: 'home',
          type: EntryType.expense,
        ),
        Category(
          id: 'fund_transfer',
          name: '资金流转',
          icon: 'swap_horiz',
          type: EntryType.expense,
        ),
        Category(
          id: 'other',
          name: '其他支出',
          icon: 'more_horiz',
          type: EntryType.expense,
        ),
        Category(
          id: 'salary',
          name: '工资',
          icon: 'payments',
          type: EntryType.income,
        ),
        Category(
          id: 'bonus',
          name: '奖金',
          icon: 'redeem',
          type: EntryType.income,
        ),
        Category(
          id: 'investment',
          name: '投资收益',
          icon: 'trending_up',
          type: EntryType.income,
        ),
        Category(
          id: 'part_time',
          name: '兼职',
          icon: 'work',
          type: EntryType.income,
        ),
        Category(
          id: 'gift',
          name: '礼金',
          icon: 'card_giftcard',
          type: EntryType.income,
        ),
        Category(
          id: 'refund',
          name: '退款返还',
          icon: 'currency_exchange',
          type: EntryType.income,
        ),
        Category(
          id: 'other_income',
          name: '其他收入',
          icon: 'add_circle',
          type: EntryType.income,
        ),
      ];

  int get totalBalance =>
      wallets.fold<int>(0, (sum, wallet) => sum + wallet.balance);

  Iterable<LedgerEntry> entriesIn(DateTime start, DateTime end) {
    return entries.where(
      (entry) => !entry.date.isBefore(start) && !entry.date.isAfter(end),
    );
  }

  FinancialPeriodTotals _periodTotalsIn(DateTime start, DateTime end) {
    final scoped = entriesIn(start, end).toList(growable: false);
    final ids = scoped.map((entry) => entry.id).toSet();
    final allEvents = reimbursementEvents.isEmpty
        ? null
        : reimbursementEvents
            .where((event) => ids.contains(event.expenseEntryId));
    final cashEvents = reimbursementEvents.where((event) =>
        !event.occurredAt.isBefore(start) && !event.occurredAt.isAfter(end));
    return FinancialCalculations.periodTotals(
      scoped,
      reimbursementEvents: allEvents,
      cashReimbursementEvents: cashEvents,
    );
  }

  int grossExpenseIn(DateTime start, DateTime end) =>
      _periodTotalsIn(start, end).grossExpense;

  int recoveryIn(DateTime start, DateTime end) =>
      _periodTotalsIn(start, end).totalRecovery;

  /// Net expense burden after application reimbursements and platform refunds.
  int expenseIn(DateTime start, DateTime end) =>
      _periodTotalsIn(start, end).netExpense;

  int incomeIn(DateTime start, DateTime end) =>
      _periodTotalsIn(start, end).ordinaryIncome;

  int cashFlowIn(DateTime start, DateTime end) =>
      _periodTotalsIn(start, end).cashFlow;

  WalletReconciliation reconcileWallet(String walletId) {
    final wallet = walletById(walletId);
    if (wallet == null) throw StateError('Wallet $walletId does not exist.');
    final affecting = entries.where(
      (entry) => entry.walletId == walletId && entry.affectsBalance,
    );
    final income = affecting
        .where((entry) => entry.type == EntryType.income)
        .fold<int>(0, (sum, entry) => sum + entry.amount);
    final expense = affecting
        .where((entry) => entry.type == EntryType.expense)
        .fold<int>(0, (sum, entry) => sum + entry.amount);
    final reimbursements = reimbursementEvents
        .where((event) => event.walletId == walletId)
        .fold<int>(0, (sum, event) => sum + event.amount);
    final opening = wallet.openingBalance ?? wallet.balance;
    return WalletReconciliation(
      walletId: walletId,
      openingBalance: opening,
      periodIncome: income,
      periodExpense: expense,
      reimbursements: reimbursements,
      expectedBalance: opening + income - expense + reimbursements,
      currentBalance: wallet.balance,
    );
  }

  int spentForBudget(String budgetId) {
    final budget = budgetById(budgetId);
    if (budget == null) return 0;
    final itemIds = budgetItems
        .where((item) => item.budgetId == budgetId)
        .map((item) => item.id)
        .toSet();
    return entries
        .where(
          (entry) =>
              entry.type == EntryType.expense &&
              !entry.excludeFromAnalytics &&
              !entry.date.isBefore(budget.start) &&
              !entry.date.isAfter(budget.end) &&
              (entry.budgetId == budgetId ||
                  itemIds.contains(entry.budgetItemId)),
        )
        .fold<int>(0, (sum, entry) => sum + entry.budgetImpact);
  }

  int spentForItem(String itemId) {
    BudgetItem? item;
    for (final candidate in budgetItems) {
      if (candidate.id == itemId) {
        item = candidate;
        break;
      }
    }
    if (item == null) return 0;
    final budget = budgetById(item.budgetId);
    if (budget == null) return 0;
    return entries
        .where(
          (entry) =>
              entry.type == EntryType.expense &&
              !entry.excludeFromAnalytics &&
              entry.budgetItemId == itemId &&
              !entry.date.isBefore(budget.start) &&
              !entry.date.isAfter(budget.end),
        )
        .fold<int>(0, (sum, entry) => sum + entry.budgetImpact);
  }

  List<LedgerEntry> get pendingReimbursements {
    final result = entries
        .where(
          (entry) =>
              entry.type == EntryType.expense &&
              entry.reimbursementRemaining > 0,
        )
        .toList();
    result.sort((a, b) => b.date.compareTo(a.date));
    return result;
  }

  Wallet? walletById(String id) {
    for (final wallet in wallets) {
      if (wallet.id == id) return wallet;
    }
    return null;
  }

  Category? categoryById(String id) {
    for (final category in categories) {
      if (category.id == id) return category;
    }
    return null;
  }

  Budget? budgetById(String? id) {
    if (id == null) return null;
    for (final budget in budgets) {
      if (budget.id == id) return budget;
    }
    return null;
  }

  int goalCurrentAmount(Goal goal) {
    if (!goal.autoTrackWallet || goal.linkedWalletId == null) {
      return goal.currentAmount;
    }
    return max(
        0, walletById(goal.linkedWalletId!)?.balance ?? goal.currentAmount);
  }

  Future<void> addEntry(LedgerEntry entry) async {
    final wallet = walletById(entry.walletId);
    if (wallet == null) {
      throw StateError('Wallet ${entry.walletId} does not exist.');
    }
    if (wallet.currency != currency) {
      throw StateError(
        '钱包币种 ${wallet.currency} 与账本币种 $currency 不一致，不能混合记账。',
      );
    }
    final normalized = _normalizedEntry(entry);
    entries.add(normalized);
    _applyBaseEntry(normalized, multiplier: 1);
    await _changed();
    if (soundEnabled) {
      try {
        await SystemSound.play(SystemSoundType.click);
      } on Object catch (_) {
        // Unit tests and some desktop targets have no ServicesBinding/audio
        // channel. The accounting mutation must not fail because a click sound
        // cannot be routed.
      }
    }
  }

  Future<void> updateEntry(LedgerEntry updated) async {
    final index = entries.indexWhere((entry) => entry.id == updated.id);
    if (index < 0) return;
    final wallet = walletById(updated.walletId);
    if (wallet == null) {
      throw StateError('Wallet ${updated.walletId} does not exist.');
    }
    if (wallet.currency != currency) {
      throw StateError(
        '钱包币种 ${wallet.currency} 与账本币种 $currency 不一致，不能混合记账。',
      );
    }

    final old = entries[index];
    _applyBaseEntry(old, multiplier: -1);
    _applyReimbursement(old, multiplier: -1);

    final normalized = _normalizedEntry(updated);
    entries[index] = normalized;

    _applyBaseEntry(normalized, multiplier: 1);
    _applyReimbursement(normalized, multiplier: 1);
    await _changed();
  }

  Future<void> deleteEntry(String id) async {
    final index = entries.indexWhere((entry) => entry.id == id);
    if (index < 0) return;

    final old = entries.removeAt(index);
    _applyBaseEntry(old, multiplier: -1);
    _applyReimbursement(old, multiplier: -1);
    reimbursementEvents.removeWhere((event) => event.expenseEntryId == id);
    await _changed();
  }

  Future<void> reimburse(
    String id,
    int amount,
    String requestedWalletId, {
    DateTime? occurredAt,
    String source = 'manual',
    String? externalId,
    String note = '',
  }) async {
    final index = entries.indexWhere((entry) => entry.id == id);
    if (index < 0 || amount <= 0) return;

    final old = entries[index];
    if (old.type != EntryType.expense || old.reimbursementRemaining <= 0) {
      return;
    }

    if (reimbursementEvents
            .where((event) => event.expenseEntryId == id)
            .isEmpty &&
        old.reimbursedAmount > 0) {
      reimbursementEvents.add(
        ReimbursementEvent(
          id: 'legacy-${old.id}',
          expenseEntryId: old.id,
          amount: old.reimbursedAmount,
          occurredAt: old.reimbursedAt ?? old.date,
          walletId: old.reimburseWalletId ?? old.walletId,
          createdAt: old.createdAt,
          source: 'legacy',
          note: '从旧版流水报销字段迁移',
        ),
      );
    }

    final priorEvents = reimbursementEvents
        .where((event) => event.expenseEntryId == id)
        .toList(growable: false)
      ..sort((left, right) => left.createdAt.compareTo(right.createdAt));
    final alreadyReimbursed = priorEvents.fold<int>(
      0,
      (sum, event) => sum + event.amount,
    );
    // One reimbursement claim must keep one destination wallet. Changing the
    // selector during a later partial repayment must not split the same claim
    // across wallets or make the entry-level destination disagree with events.
    final walletId = priorEvents.isNotEmpty
        ? priorEvents.first.walletId
        : (old.reimburseWalletId ?? requestedWalletId);
    if (walletById(walletId) == null) {
      throw StateError('Wallet $walletId does not exist.');
    }

    final applied =
        min(amount, max(0, old.reimbursementExpected - alreadyReimbursed));
    final total = alreadyReimbursed + applied;
    final status = total >= old.reimbursementExpected
        ? ReimbursementStatus.reimbursed
        : ReimbursementStatus.partial;

    final event = ReimbursementEvent(
      id: newId(),
      expenseEntryId: id,
      amount: applied,
      occurredAt: occurredAt ?? DateTime.now(),
      walletId: walletId,
      createdAt: DateTime.now(),
      source: source,
      externalId: externalId,
      note: note,
    );
    reimbursementEvents.add(event);
    entries[index] = old.copyWith(
      reimbursedAmount: total,
      reimburseWalletId: walletId,
      reimbursementStatus: status,
      reimbursedAt: event.occurredAt,
      clearReimbursedAt: false,
    );
    _applyWalletDelta(walletId, applied);
    await _changed();
  }

  Future<ImportApplyResult> importStatementBatch({
    required ImportBatch batch,
    required List<LedgerEntry> candidates,
    bool keepDuplicates = false,
    int preSkippedCount = 0,
    int preDuplicateCount = 0,
  }) async {
    if (walletById(batch.walletId) == null) {
      throw StateError('Wallet ${batch.walletId} does not exist.');
    }

    final existingKeys = entries.map(_importKey).toSet();
    final accepted = <LedgerEntry>[];
    var duplicates = preDuplicateCount;
    for (final candidate in candidates) {
      final key = _importKey(candidate);
      if (!keepDuplicates && existingKeys.contains(key)) {
        duplicates++;
        continue;
      }
      existingKeys.add(key);
      accepted.add(_normalizedEntry(candidate));
    }

    _linkImportedRefunds(accepted);
    for (final entry in accepted) {
      entries.add(entry);
      _applyBaseEntry(entry, multiplier: 1);
    }

    final dates = accepted.map((entry) => entry.date).toList()..sort();
    final expense = accepted
        .where((entry) =>
            entry.type == EntryType.expense && !entry.excludeFromAnalytics)
        .fold<int>(0, (sum, entry) => sum + entry.amount);
    final income = accepted
        .where((entry) =>
            entry.type == EntryType.income &&
            !entry.isRefund &&
            !entry.excludeFromAnalytics)
        .fold<int>(0, (sum, entry) => sum + entry.amount);
    final refunds = accepted
        .where((entry) => entry.isRefund && !entry.excludeFromAnalytics)
        .fold<int>(0, (sum, entry) => sum + entry.amount);
    // Invalid, unselected and out-of-range rows are counted as skipped by
    // the preview. Duplicate rows have their own counter and must not be added
    // to skipped again, otherwise the batch summary double-counts them.
    final skipped = preSkippedCount;
    importBatches.insert(
      0,
      ImportBatch(
        id: batch.id,
        source: batch.source,
        fileName: batch.fileName,
        importedAt: batch.importedAt,
        walletId: batch.walletId,
        importedCount: accepted.length,
        skippedCount: skipped,
        duplicateCount: duplicates,
        expenseAmount: expense,
        incomeAmount: income,
        refundAmount: refunds,
        affectsBalance: batch.affectsBalance,
        tags: batch.tags,
        startDate: dates.isEmpty ? null : dates.first,
        endDate: dates.isEmpty ? null : dates.last,
        note: batch.note,
      ),
    );
    await _changed();
    return ImportApplyResult(
      importedCount: accepted.length,
      duplicateCount: duplicates,
      skippedCount: skipped,
      batchId: batch.id,
    );
  }

  Future<bool> undoImportBatch(String batchId) async {
    final imported = entries
        .where((entry) => entry.importBatchId == batchId)
        .toList(growable: false);
    if (imported.isEmpty) {
      importBatches.removeWhere((batch) => batch.id == batchId);
      await _changed();
      return false;
    }
    for (final entry in imported) {
      _applyBaseEntry(entry, multiplier: -1);
      _applyReimbursement(entry, multiplier: -1);
    }
    entries.removeWhere((entry) => entry.importBatchId == batchId);
    importBatches.removeWhere((batch) => batch.id == batchId);
    await _changed();
    return true;
  }

  String _importKey(LedgerEntry entry) {
    final external = entry.externalId?.trim();
    if (entry.source != 'manual' && external != null && external.isNotEmpty) {
      return '${entry.source}|$external';
    }
    final description = entry.description
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll('|', '');
    return '${entry.source}|${entry.walletId}|${entry.date.toIso8601String()}|'
        '${entry.type.name}|${entry.amount}|$description';
  }

  Future<void> addWallet(Wallet wallet) async {
    if (wallet.currency != currency) {
      throw StateError('钱包币种必须与账本币种 $currency 一致。');
    }
    wallets.add(wallet);
    await _changed();
  }

  Future<void> updateWallet(Wallet wallet) async {
    final index = wallets.indexWhere((item) => item.id == wallet.id);
    if (index < 0) return;
    if (wallet.currency != currency) {
      throw StateError('钱包币种必须与账本币种 $currency 一致。');
    }
    wallets[index] = wallet;
    await _changed();
  }

  Future<bool> deleteWallet(String id) async {
    final used = entries.any(
      (entry) => entry.walletId == id || entry.reimburseWalletId == id,
    );
    if (wallets.length <= 1 || used) return false;
    wallets.removeWhere((wallet) => wallet.id == id);
    await _changed();
    return true;
  }

  Future<void> addBudget(Budget budget) async {
    budgets.add(budget);
    await _changed();
  }

  Future<void> updateBudget(Budget budget) async {
    final index = budgets.indexWhere((item) => item.id == budget.id);
    if (index < 0) return;
    budgets[index] = budget;
    await _changed();
  }

  Future<void> archiveBudget(String id) async {
    final budget = budgetById(id);
    if (budget == null) return;
    await updateBudget(
      budget.copyWith(
        status: BudgetStatus.archived,
        archivedAt: DateTime.now(),
      ),
    );
  }

  BudgetDeleteImpact budgetDeleteImpact(String budgetId) {
    final budget = budgetById(budgetId);
    final itemIds = budgetItems
        .where((item) => item.budgetId == budgetId)
        .map((item) => item.id)
        .toSet();
    final linkedEntryCount = entries.where((entry) {
      return entry.budgetId == budgetId ||
          (entry.budgetItemId != null && itemIds.contains(entry.budgetItemId));
    }).length;
    final settlementCount = budgetSettlements
        .where((settlement) => settlement.budgetId == budgetId)
        .length;
    return BudgetDeleteImpact(
      budgetId: budgetId,
      budgetName: budget?.name ?? '预算',
      itemCount: itemIds.length,
      linkedEntryCount: linkedEntryCount,
      settlementCount: settlementCount,
    );
  }

  Future<BudgetDeleteImpact> deleteBudget(
    String budgetId, {
    bool deleteSettlements = false,
  }) async {
    final impact = budgetDeleteImpact(budgetId);
    if (budgetById(budgetId) == null) return impact;

    final itemIds = budgetItems
        .where((item) => item.budgetId == budgetId)
        .map((item) => item.id)
        .toSet();

    // Deleting a budget never deletes financial transactions. It only removes
    // the planning structure and detaches the affected entries, so wallet
    // balances, reimbursements and historical cash flow remain unchanged.
    entries = entries.map((entry) {
      final linkedBudget = entry.budgetId == budgetId;
      final linkedItem =
          entry.budgetItemId != null && itemIds.contains(entry.budgetItemId);
      if (!linkedBudget && !linkedItem) return entry;
      return entry.copyWith(
        clearBudgetId: linkedBudget,
        clearBudgetItemId: linkedItem,
      );
    }).toList(growable: false);

    budgetItems.removeWhere((item) => item.budgetId == budgetId);
    budgets.removeWhere((budget) => budget.id == budgetId);
    if (deleteSettlements) {
      budgetSettlements.removeWhere(
        (settlement) => settlement.budgetId == budgetId,
      );
    }
    await _changed();
    return impact;
  }

  Future<void> addBudgetItem(BudgetItem item) async {
    budgetItems.add(item);
    await _changed();
  }

  Future<void> updateBudgetItem(BudgetItem item) async {
    final index =
        budgetItems.indexWhere((candidate) => candidate.id == item.id);
    if (index < 0) return;
    budgetItems[index] = item;
    await _changed();
  }

  Future<bool> deleteBudgetItem(String id) async {
    if (entries.any((entry) => entry.budgetItemId == id)) return false;
    budgetItems.removeWhere((item) => item.id == id);
    await _changed();
    return true;
  }

  Future<void> addBudgetTemplate(BudgetTemplate template) async {
    if (template.totalAmount <= 0) {
      throw const FormatException('预算模板总额必须大于 0。');
    }
    budgetTemplates.add(template);
    await _changed();
  }

  Future<void> updateBudgetTemplate(BudgetTemplate template) async {
    final index = budgetTemplates.indexWhere((item) => item.id == template.id);
    if (index < 0) return;
    budgetTemplates[index] = template;
    await _changed();
  }

  Future<void> deleteBudgetTemplate(String id) async {
    budgetTemplates.removeWhere((item) => item.id == id);
    await _changed();
  }

  Future<BudgetTemplate> saveBudgetAsTemplate(
    String budgetId, {
    String? name,
  }) async {
    final budget = budgetById(budgetId);
    if (budget == null) {
      throw const FormatException('找不到要保存的预算。');
    }
    final sourceItems = budgetItems
        .where((item) => item.budgetId == budgetId)
        .map(
          (item) => BudgetTemplateItem(
            name: item.name,
            amount: item.amount,
            categoryId: item.categoryId,
            icon: item.icon,
            color: item.color,
            calculationType: item.calculationType,
            formulaDays: item.formulaDays,
            formulaDailyCost: item.formulaDailyCost,
            allocations: item.allocations,
          ),
        )
        .toList(growable: false);
    final template = BudgetTemplate(
      id: newId(),
      name: (name == null || name.trim().isEmpty)
          ? '${budget.name}模板'
          : name.trim(),
      totalAmount: budget.totalAmount,
      items: sourceItems,
      createdAt: DateTime.now(),
    );
    budgetTemplates.add(template);
    await _changed();
    return template;
  }

  Future<Budget> createBudgetFromTemplate({
    required BudgetTemplate template,
    required String name,
    required DateTime start,
    required DateTime end,
  }) async {
    if (end.isBefore(start)) {
      throw const FormatException('预算结束日期不能早于开始日期。');
    }
    final itemTotal = template.items.fold<int>(
      0,
      (sum, item) => sum + item.amount,
    );
    final budget = Budget(
      id: newId(),
      name: name.trim().isEmpty ? template.name : name.trim(),
      totalAmount: max(template.totalAmount, itemTotal),
      start: start,
      end: end,
      status: BudgetStatus.active,
      createdAt: DateTime.now(),
    );
    final items = template.items
        .where((item) => item.amount > 0)
        .map(
          (item) => BudgetItem(
            id: newId(),
            budgetId: budget.id,
            name: item.name,
            amount: item.amount,
            categoryId: item.categoryId,
            icon: item.icon,
            color: item.color,
            calculationType: item.calculationType,
            formulaDays: item.formulaDays,
            formulaDailyCost: item.formulaDailyCost,
            allocations: item.allocations,
          ),
        )
        .toList(growable: false);
    budgets.add(budget);
    budgetItems.addAll(items);
    await _changed();
    return budget;
  }

  Future<BudgetSettlement> settleBudget(
    String budgetId, {
    String note = '',
  }) async {
    final budget = budgetById(budgetId);
    if (budget == null) {
      throw const FormatException('找不到要结算的预算。');
    }
    final itemIds = budgetItems
        .where((item) => item.budgetId == budgetId)
        .map((item) => item.id)
        .toSet();
    final relatedEntries = entries.where((entry) {
      if (entry.type != EntryType.expense || entry.excludeFromAnalytics) {
        return false;
      }
      if (entry.date.isBefore(budget.start) || entry.date.isAfter(budget.end)) {
        return false;
      }
      return entry.budgetId == budgetId || itemIds.contains(entry.budgetItemId);
    }).toList(growable: false);

    final gross = relatedEntries.fold<int>(
      0,
      (sum, entry) => sum + entry.amount,
    );
    final reimbursed = relatedEntries.fold<int>(
      0,
      (sum, entry) => sum + entry.reimbursedAmount,
    );
    final net = relatedEntries.fold<int>(
      0,
      (sum, entry) => sum + entry.budgetImpact,
    );
    final categoryTotals = <String, int>{};
    for (final entry in relatedEntries) {
      categoryTotals.update(
        entry.categoryId,
        (value) => value + entry.budgetImpact,
        ifAbsent: () => entry.budgetImpact,
      );
    }

    final settlement = BudgetSettlement(
      id: newId(),
      budgetId: budget.id,
      budgetName: budget.name,
      start: budget.start,
      end: budget.end,
      settledAt: DateTime.now(),
      totalAmount: budget.totalAmount,
      grossExpense: gross,
      reimbursedAmount: reimbursed,
      netSpent: net,
      transactionCount: relatedEntries.length,
      categoryTotals: categoryTotals,
      note: note.trim(),
    );
    budgetSettlements.insert(0, settlement);
    final budgetIndex = budgets.indexWhere((item) => item.id == budget.id);
    budgets[budgetIndex] = budget.copyWith(
      status: BudgetStatus.archived,
      archivedAt: settlement.settledAt,
    );
    await _changed();
    return settlement;
  }

  Future<void> deleteBudgetSettlement(String id) async {
    budgetSettlements.removeWhere((item) => item.id == id);
    await _changed();
  }

  Future<void> addGoal(Goal goal) async {
    goals.add(goal);
    await _changed();
  }

  Future<void> updateGoal(Goal goal) async {
    final index = goals.indexWhere((item) => item.id == goal.id);
    if (index < 0) return;
    goals[index] = goal;
    await _changed();
  }

  Future<void> deleteGoal(String id) async {
    goals.removeWhere((goal) => goal.id == id);
    await _changed();
  }

  Future<void> addCategory(Category category) async {
    if (categories.any((item) => item.id == category.id)) return;
    categories.add(category);
    await _changed();
  }

  Future<bool> updateCategory(Category category) async {
    final index = categories.indexWhere((item) => item.id == category.id);
    if (index < 0 || !categories[index].isCustom) return false;
    final normalizedName = category.name.trim();
    if (normalizedName.isEmpty) return false;
    final duplicate = categories.any(
      (item) =>
          item.id != category.id &&
          item.type == categories[index].type &&
          item.name.trim().toLowerCase() == normalizedName.toLowerCase(),
    );
    if (duplicate) return false;
    final existing = categories[index];
    categories[index] = existing.copyWith(
      name: normalizedName,
      icon: category.icon,
      isCustom: true,
    );
    await _changed();
    return true;
  }

  Future<bool> deleteCategory(String id) async {
    final category = categoryById(id);
    if (category == null || !category.isCustom) return false;
    final usedByEntry = entries.any((entry) => entry.categoryId == id);
    final usedByBudget = budgetItems.any((item) => item.categoryId == id);
    final usedByTemplate = budgetTemplates.any(
      (template) => template.items.any((item) => item.categoryId == id),
    );
    if (usedByEntry || usedByBudget || usedByTemplate) return false;
    categories.removeWhere((item) => item.id == id);
    await _changed();
    return true;
  }

  Future<ReportSnapshot> createReport(
    DateTime start,
    DateTime end,
    String title, {
    String note = '',
    List<String> includedSections = const [
      'overview',
      'trend',
      'category',
      'comparison',
      'health',
      'risk',
    ],
  }) async {
    if (end.isBefore(start)) {
      throw const FormatException('报告结束日期不能早于开始日期。');
    }
    final scoped = entriesIn(start, end)
        .where((entry) => !entry.excludeFromAnalytics)
        .toList(growable: false);
    final expenseEntries = scoped
        .where((entry) => entry.type == EntryType.expense)
        .toList(growable: false);
    final scopedIds = scoped.map((entry) => entry.id).toSet();
    final reportEvents = reimbursementEvents.where(
      (event) => scopedIds.contains(event.expenseEntryId),
    );
    final reportCashEvents = reimbursementEvents.where(
      (event) =>
          !event.occurredAt.isBefore(start) && !event.occurredAt.isAfter(end),
    );
    final totals = FinancialCalculations.periodTotals(
      scoped,
      reimbursementEvents: reimbursementEvents.isEmpty ? null : reportEvents,
      cashReimbursementEvents:
          reimbursementEvents.isEmpty ? null : reportCashEvents,
    );
    final grossExpense = totals.grossExpense;
    final expenseReimbursementAmount = totals.expenseReimbursement;
    final refundAmount = totals.platformRefund;
    final reimbursed = totals.totalRecovery;
    final netExpense = totals.netExpense;
    final income = totals.ordinaryIncome;
    final cashFlow = totals.cashFlow;
    final savingsRate = totals.savingsRate;
    final categoryTotals = <String, int>{};
    final categoryCounts = <String, int>{};
    final dailyTotals = <String, int>{};
    final hourlyTotals = <int, int>{};
    final monthlyTotals = List<int>.filled(12, 0);
    final sourceGrossExpense = <String, int>{};
    final sourceReimbursement = <String, int>{};
    final sourceRefund = <String, int>{};
    final sourceIncome = <String, int>{};
    final sourceCounts = <String, int>{};
    String dayKey(DateTime value) =>
        '${value.year}-${value.month.toString().padLeft(2, '0')}-'
        '${value.day.toString().padLeft(2, '0')}';

    for (final entry in expenseEntries) {
      categoryTotals.update(
        entry.categoryId,
        (value) => value + entry.budgetImpact,
        ifAbsent: () => entry.budgetImpact,
      );
      categoryCounts.update(
        entry.categoryId,
        (value) => value + 1,
        ifAbsent: () => 1,
      );
      dailyTotals.update(
        dayKey(entry.date),
        (value) => value + entry.budgetImpact,
        ifAbsent: () => entry.budgetImpact,
      );
      hourlyTotals.update(
        entry.date.hour,
        (value) => value + entry.budgetImpact,
        ifAbsent: () => entry.budgetImpact,
      );
      monthlyTotals[entry.date.month - 1] += entry.budgetImpact;
      final source = entry.source.trim().isEmpty ? 'manual' : entry.source;
      sourceGrossExpense[source] =
          (sourceGrossExpense[source] ?? 0) + entry.amount;
      sourceReimbursement[source] =
          (sourceReimbursement[source] ?? 0) + entry.reimbursedAmount;
      sourceCounts[source] = (sourceCounts[source] ?? 0) + 1;
    }
    for (final entry
        in scoped.where((entry) => entry.type == EntryType.income)) {
      final source = entry.source.trim().isEmpty ? 'manual' : entry.source;
      sourceCounts[source] = (sourceCounts[source] ?? 0) + 1;
      if (entry.isRefund) {
        sourceRefund[source] = (sourceRefund[source] ?? 0) + entry.amount;
        final key = dayKey(entry.date);
        dailyTotals[key] = max(0, (dailyTotals[key] ?? 0) - entry.amount);
        monthlyTotals[entry.date.month - 1] = max(
          0,
          monthlyTotals[entry.date.month - 1] - entry.amount,
        );
      } else {
        sourceIncome[source] = (sourceIncome[source] ?? 0) + entry.amount;
      }
    }

    final reportDays = FinancialCalculations.calendarDays(start, end);
    final dailyGrossValues = List<int>.filled(max(0, reportDays), 0);
    for (final entry in expenseEntries) {
      final index = DateTime(entry.date.year, entry.date.month, entry.date.day)
          .difference(DateTime(start.year, start.month, start.day))
          .inDays;
      if (index >= 0 && index < dailyGrossValues.length) {
        dailyGrossValues[index] += entry.amount;
      }
    }
    final noSpendDays = dailyGrossValues.where((value) => value == 0).length;
    final dailyVolatility =
        FinancialCalculations.coefficientOfVariation(dailyGrossValues);
    var riskyBudgetCount = 0;
    var stableBudgetCount = 0;
    for (final budget in budgets) {
      if (budget.status != BudgetStatus.active) continue;
      if (budget.end.isBefore(start) || budget.start.isAfter(end)) continue;
      final itemIds = budgetItems
          .where((item) => item.budgetId == budget.id)
          .map((item) => item.id)
          .toSet();
      final spent = entries
          .where((entry) =>
              entry.type == EntryType.expense &&
              !entry.excludeFromAnalytics &&
              !entry.date.isBefore(budget.start) &&
              !entry.date.isAfter(budget.end) &&
              (entry.budgetId == budget.id ||
                  itemIds.contains(entry.budgetItemId)))
          .fold<int>(0, (sum, entry) => sum + entry.budgetImpact);
      final pace = FinancialCalculations.budgetPace(
        spent: spent,
        start: budget.start,
        end: budget.end,
        asOf: end,
      );
      if (spent > budget.totalAmount || pace.forecast > budget.totalAmount) {
        riskyBudgetCount++;
      } else {
        stableBudgetCount++;
      }
    }
    final healthResult = FinancialCalculations.health(
      income: income,
      cashFlow: cashFlow,
      netExpense: netExpense,
      noSpendDays: noSpendDays,
      calendarDays: reportDays,
      dailyVolatility: dailyVolatility,
      riskyBudgetCount: riskyBudgetCount,
      stableBudgetCount: stableBudgetCount,
    );
    final health = healthResult.total;

    final sortedCategories = categoryTotals.entries.toList()
      ..sort((left, right) => right.value.compareTo(left.value));
    final topCategory = sortedCategories.isEmpty
        ? null
        : [
            categoryById(sortedCategories.first.key)?.name ??
                sortedCategories.first.key,
            sortedCategories.first.value,
          ];
    final sortedDays = dailyTotals.entries.toList()
      ..sort((left, right) => right.value.compareTo(left.value));
    final peakDay = sortedDays.isEmpty
        ? null
        : [sortedDays.first.key, sortedDays.first.value];
    final sortedHours = hourlyTotals.entries.toList()
      ..sort((left, right) => right.value.compareTo(left.value));
    final peakHour = sortedHours.isEmpty ? null : sortedHours.first.key;

    final duration = end.difference(start);
    final previousEnd = start.subtract(const Duration(microseconds: 1));
    final previousStart = previousEnd.subtract(duration);
    final previous = entriesIn(previousStart, previousEnd)
        .where((entry) => !entry.excludeFromAnalytics)
        .toList();
    final previousIds = previous.map((entry) => entry.id).toSet();
    final previousEvents = reimbursementEvents.where(
      (event) => previousIds.contains(event.expenseEntryId),
    );
    final previousCashEvents = previousEvents.where(
      (event) =>
          !event.occurredAt.isBefore(previousStart) &&
          !event.occurredAt.isAfter(previousEnd),
    );
    final previousTotals = FinancialCalculations.periodTotals(
      previous,
      reimbursementEvents: reimbursementEvents.isEmpty ? null : previousEvents,
      cashReimbursementEvents:
          reimbursementEvents.isEmpty ? null : previousCashEvents,
    );
    final previousExpense = previousTotals.netExpense;
    final previousIncome = previousTotals.ordinaryIncome;
    final previousCashFlow = previousTotals.cashFlow;
    final previousCount = previous.length;

    final persona = grossExpense == 0 && income == 0 && reimbursed == 0
        ? '轻量观察者'
        : income == 0 && cashFlow > 0
            ? '回收改善者'
            : savingsRate >= .30
                ? '稳健积累者'
                : savingsRate >= .10
                    ? '均衡规划者'
                    : cashFlow >= 0
                        ? '谨慎平衡者'
                        : '现金流修复者';

    final dailyDetailedMap = <String, Map<String, int>>{};
    for (final entry in scoped) {
      final key = dayKey(entry.date);
      final row = dailyDetailedMap.putIfAbsent(
        key,
        () => <String, int>{
          'expense': 0,
          'income': 0,
          'reimbursed': 0,
          'refund': 0,
          'count': 0,
        },
      );
      row['count'] = (row['count'] ?? 0) + 1;
      if (entry.type == EntryType.expense) {
        row['expense'] = (row['expense'] ?? 0) + entry.amount;
        row['reimbursed'] = (row['reimbursed'] ?? 0) + entry.reimbursedAmount;
      } else if (entry.isRefund) {
        row['refund'] = (row['refund'] ?? 0) + entry.amount;
      } else {
        row['income'] = (row['income'] ?? 0) + entry.amount;
      }
    }
    final dailyDetailed = dailyDetailedMap.entries
        .map(
          (entry) => <String, dynamic>{
            'date': entry.key,
            ...entry.value,
          },
        )
        .toList()
      ..sort(
        (left, right) =>
            (left['date'] as String).compareTo(right['date'] as String),
      );

    final recommendations = <String>[];
    if (cashFlow < 0) {
      recommendations.add('本期现金流为负，优先检查可延后、可替代或低价值支出。');
    } else if (savingsRate >= .20) {
      recommendations.add('本期结余较稳健，可将部分现金流转入长期目标或应急储备。');
    } else {
      recommendations.add('现金流为正但储蓄率仍有提升空间，可为收入设置固定结余比例。');
    }
    final categorizedNetExpense = categoryTotals.values.fold<int>(
      0,
      (sum, value) => sum + value,
    );
    if (sortedCategories.isNotEmpty && categorizedNetExpense > 0) {
      final topShare = sortedCategories.first.value / categorizedNetExpense;
      if (topShare >= .35) {
        final name = categoryById(sortedCategories.first.key)?.name ??
            sortedCategories.first.key;
        recommendations.add(
          '$name占净支出的 ${(topShare * 100).toStringAsFixed(0)}%，建议拆分固定与弹性支出后复盘。',
        );
      }
    }
    if (expenseReimbursementAmount > 0 || refundAmount > 0) {
      recommendations.add('本报告同时保留原始支出、报销与平台退款扣回、净支出，避免混淆现金流与最终负担。');
    }
    recommendations.add('保留报告备注中的特殊背景，避免以后仅根据数字对周期表现作出误判。');

    final sourceIds = <String>{
      ...sourceGrossExpense.keys,
      ...sourceReimbursement.keys,
      ...sourceRefund.keys,
      ...sourceIncome.keys,
    };
    final sourceData = sourceIds.map((source) {
      final gross = sourceGrossExpense[source] ?? 0;
      final reimbursement = sourceReimbursement[source] ?? 0;
      final refund = sourceRefund[source] ?? 0;
      return <String, dynamic>{
        'source': source,
        'label': switch (source) {
          'wechat' => '微信支付',
          'alipay' => '支付宝',
          'manual' => '手动记账',
          _ => source,
        },
        'grossExpense': gross,
        'expenseReimbursementAmount': reimbursement,
        'refundAmount': refund,
        'netExpense': max(0, gross - reimbursement - refund),
        'income': sourceIncome[source] ?? 0,
        'count': sourceCounts[source] ?? 0,
      };
    }).toList()
      ..sort(
        (left, right) => ((right['grossExpense'] as int) +
                (right['income'] as int))
            .compareTo((left['grossExpense'] as int) + (left['income'] as int)),
      );

    final extendedStats = <String, dynamic>{
      'topCategory': topCategory,
      'peakDay': peakDay,
      'persona': persona,
      'healthBreakdown': [
        {
          'key': 'cashFlow',
          'label': '现金流与结余',
          'score': healthResult.cashFlowScore,
          'detail':
              '现金流 ${moneyText(cashFlow)} · 储蓄率 ${(savingsRate * 100).toStringAsFixed(1)}%',
        },
        {
          'key': 'stability',
          'label': '日支出稳定性',
          'score': healthResult.stabilityScore,
          'detail':
              '无支出日 $noSpendDays 天 · 波动系数 ${dailyVolatility.toStringAsFixed(2)}',
        },
        {
          'key': 'budget',
          'label': '预算执行',
          'score': healthResult.budgetScore,
          'detail': '风险预算 $riskyBudgetCount 个 · 稳定预算 $stableBudgetCount 个',
        },
      ],
      'compare': {
        'prev': {
          'totalSpent': previousExpense,
          'totalIncome': previousIncome,
          'transactionCount': previousCount,
        },
        'delta': {
          'totalSpent': netExpense - previousExpense,
          'totalIncome': income - previousIncome,
          'transactionCount': scoped.length - previousCount,
          'net': cashFlow - previousCashFlow,
        },
      },
      'trendData': dailyTotals.entries
          .map((entry) => {'date': entry.key, 'amount': entry.value})
          .toList()
        ..sort(
          (left, right) =>
              (left['date'] as String).compareTo(right['date'] as String),
        ),
      'peakHourStr': peakHour == null
          ? null
          : '${peakHour.toString().padLeft(2, '0')}:00–'
              '${((peakHour + 1) % 24).toString().padLeft(2, '0')}:00',
      'categoryData': sortedCategories
          .map(
            (entry) => {
              'name': categoryById(entry.key)?.name ?? entry.key,
              'value': entry.value,
              'color': '#67B99A',
            },
          )
          .toList(),
      'categoryCountData': categoryCounts.entries
          .map(
            (entry) => {
              'name': categoryById(entry.key)?.name ?? entry.key,
              'count': entry.value,
              'color': '#67B99A',
            },
          )
          .toList(),
      'monthIntensity': monthlyTotals,
      'dailyDetailed': dailyDetailed,
      'recommendations': recommendations,
      'expenseReimbursementAmount': expenseReimbursementAmount,
      'refundAmount': refundAmount,
      'categoryBasisAmount': categorizedNetExpense,
      'unallocatedRefundAmount': refundAmount,
      'sourceData': sourceData,
      'note': note.trim(),
      'includedSections': includedSections.toSet().toList(growable: false),
      'reportSchemaVersion': 3,
    };
    final endDate = DateTime(end.year, end.month, end.day);
    final lastDayOfEndMonth =
        DateTime(end.year, end.month + 1).subtract(const Duration(days: 1));
    final fullMonth = start.year == end.year &&
        start.month == end.month &&
        start.day == 1 &&
        endDate == lastDayOfEndMonth;
    final fullQuarter = start.year == end.year &&
        start.day == 1 &&
        (start.month == 1 ||
            start.month == 4 ||
            start.month == 7 ||
            start.month == 10) &&
        end.month == start.month + 2 &&
        endDate == lastDayOfEndMonth;
    final fullYear = start.year == end.year &&
        start.month == 1 &&
        start.day == 1 &&
        end.month == 12 &&
        end.day == 31;
    final reportType = fullYear
        ? 'year'
        : fullQuarter
            ? 'quarter'
            : fullMonth
                ? 'month'
                : 'custom';

    final report = ReportSnapshot(
      id: newId(),
      title: title.trim().isEmpty ? '财务报告' : title.trim(),
      start: start,
      end: end,
      generatedAt: DateTime.now(),
      totalExpense: grossExpense,
      totalIncome: income,
      reimbursedAmount: reimbursed,
      netExpense: netExpense,
      cashFlow: cashFlow,
      savingsRate: savingsRate,
      transactionCount: scoped.length,
      healthScore: health,
      categoryTotals: categoryTotals,
      reportType: reportType,
      period: start.year == end.year && start.month == end.month
          ? '${start.year}-${start.month.toString().padLeft(2, '0')}'
          : '${dayKey(start)}~${dayKey(end)}',
      extendedStats: extendedStats,
      // Creating the report itself increments the revision once when it is
      // persisted, so the snapshot remains current immediately after save.
      sourceRevision: dataRevision + 1,
    );
    reports.insert(0, report);
    await _changed();
    return report;
  }

  Future<void> deleteReport(String id) async {
    reports.removeWhere((report) => report.id == id);
    await _changed();
  }

  Set<String> get allTransactionTags => entries
      .expand((entry) => entry.tags)
      .map((tag) => tag.trim())
      .where((tag) => tag.isNotEmpty)
      .toSet();

  bool reportIsStale(ReportSnapshot report) =>
      report.sourceRevision != null && report.sourceRevision != dataRevision;

  Future<void> repairReferencesAndPersist() async {
    _repairImportedReferences();
    if (!wallets.any((wallet) => wallet.id == defaultWalletId)) {
      defaultWalletId = wallets.isEmpty ? null : wallets.first.id;
    }
    await _changed();
  }

  int get alipayInvestmentIncomeRepairCount =>
      entries.where(_isAlipayInvestmentIncomeRepairCandidate).length;

  Future<int> repairAlipayInvestmentIncomeDirections() async {
    var repaired = 0;
    for (var index = 0; index < entries.length; index++) {
      final entry = entries[index];
      if (!_isAlipayInvestmentIncomeRepairCandidate(entry)) continue;
      final tags = <String>{...entry.tags}
        ..remove('不计收支')
        ..add('投资收益');
      entries[index] = entry.copyWith(
        type: EntryType.income,
        categoryId: 'investment',
        excludeFromAnalytics: false,
        isRefund: false,
        tags: tags.toList(growable: false),
        clearBudget: true,
      );
      repaired++;
    }
    if (repaired == 0) return 0;
    _recalculateImportBatchSummaries();
    await _changed();
    return repaired;
  }

  bool _isAlipayInvestmentIncomeRepairCandidate(LedgerEntry entry) {
    if (entry.source != 'alipay' ||
        entry.type != EntryType.expense ||
        !entry.excludeFromAnalytics ||
        entry.isRefund ||
        entry.amount <= 0) {
      return false;
    }
    final category = entry.originalCategory?.trim() ?? '';
    if (!category.contains('投资理财')) return false;
    final status = entry.transactionStatus?.trim() ?? '';
    if (const ['关闭', '失败', '撤销'].any(status.contains)) return false;
    final raw = entry.rawNote ?? '';
    const yieldKeywords = [
      '收益发放',
      '收益到账',
      '收益结转',
      '利息发放',
      '利息到账',
      '分红发放',
      '分红到账',
    ];
    if (yieldKeywords.any(raw.contains)) return true;

    // 1.8 及更早版本没有保存支付宝“商品说明”。只对高度明确的
    // 小额余额宝/货币基金记录给出修复候选，避免把账户互转误改成收入。
    final paymentMethod = entry.paymentMethod?.trim() ?? '';
    final counterparty = entry.counterparty?.trim() ?? entry.description.trim();
    final investmentContext = counterparty.contains('余额宝') ||
        counterparty.contains('货币') ||
        counterparty.contains('基金');
    return paymentMethod.contains('余额宝') &&
        investmentContext &&
        entry.amount <= 10000;
  }

  void _recalculateImportBatchSummaries() {
    for (var index = 0; index < importBatches.length; index++) {
      final batch = importBatches[index];
      final batchEntries = entries
          .where((entry) => entry.importBatchId == batch.id)
          .toList(growable: false);
      final dates = batchEntries.map((entry) => entry.date).toList()..sort();
      final expense = batchEntries
          .where((entry) =>
              entry.type == EntryType.expense && !entry.excludeFromAnalytics)
          .fold<int>(0, (sum, entry) => sum + entry.amount);
      final income = batchEntries
          .where((entry) =>
              entry.type == EntryType.income &&
              !entry.isRefund &&
              !entry.excludeFromAnalytics)
          .fold<int>(0, (sum, entry) => sum + entry.amount);
      final refunds = batchEntries
          .where((entry) => entry.isRefund && !entry.excludeFromAnalytics)
          .fold<int>(0, (sum, entry) => sum + entry.amount);
      importBatches[index] = batch.copyWith(
        importedCount: batchEntries.length,
        expenseAmount: expense,
        incomeAmount: income,
        refundAmount: refunds,
        startDate: dates.isEmpty ? batch.startDate : dates.first,
        endDate: dates.isEmpty ? batch.endDate : dates.last,
      );
    }
  }

  Future<int> removeExactDuplicateEntries() async {
    final seen = <String>{};
    final duplicateIds = <String>[];
    for (final entry in [...entries]..sort(
        (left, right) => left.createdAt.compareTo(right.createdAt),
      )) {
      final key = '${entry.type.name}|${entry.walletId}|${entry.amount}|'
          '${entry.date.toIso8601String()}|${entry.description.trim().toLowerCase()}|'
          '${entry.categoryId}|${entry.budgetId}|${entry.budgetItemId}';
      if (!seen.add(key)) duplicateIds.add(entry.id);
    }
    for (final id in duplicateIds) {
      final index = entries.indexWhere((entry) => entry.id == id);
      if (index < 0) continue;
      final duplicate = entries.removeAt(index);
      _applyBaseEntry(duplicate, multiplier: -1);
      _applyReimbursement(duplicate, multiplier: -1);
    }
    if (duplicateIds.isNotEmpty) await _changed();
    return duplicateIds.length;
  }

  void setTab(int value) {
    selectedTab = value;
    notifyListeners();
  }

  Future<void> setDarkMode(bool value) async {
    darkMode = value;
    themeMode = value ? 'dark' : 'light';
    await _changed();
  }

  Future<void> setThemeMode(String value) async {
    const allowed = {'light', 'dark', 'system', 'time'};
    themeMode = allowed.contains(value) ? value : 'light';
    if (themeMode == 'dark') darkMode = true;
    if (themeMode == 'light') darkMode = false;
    if (themeMode == 'time') darkMode = _isWithinDarkSchedule();
    await _changed();
  }

  Future<void> updateLocalProfile({
    required String name,
    required List<String> tags,
    String? avatarValue,
  }) async {
    username = name.trim().isEmpty ? '青荷用户' : name.trim();
    if (avatarValue != null) avatar = avatarValue.trim();
    profileTags = tags
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toSet()
        .toList(growable: false);
    setupCompleted = true;
    await _changed();
  }

  Future<void> updatePreferences({
    String? themeColor,
    String? themeIntensity,
    String? layoutDensity,
    bool? soundEnabled,
    bool? privacyMode,
    int? weekStart,
    String? currency,
    String? darkStartTime,
    String? darkEndTime,
    String? defaultWalletId,
    String? defaultExpenseCategoryId,
    String? defaultIncomeCategoryId,
    String? defaultEntryType,
    int? analyticsRangeDays,
    bool? analyticsUseNetExpense,
    bool? useCustomAccountingCalendar,
    int? accountingCycleStartDay,
    int? fiscalYearStartMonth,
    bool? showCents,
    bool? confirmBeforeDelete,
    bool? showHealthScore,
  }) async {
    if (themeColor != null) this.themeColor = themeColor;
    if (themeIntensity != null) this.themeIntensity = themeIntensity;
    if (layoutDensity != null) this.layoutDensity = layoutDensity;
    if (soundEnabled != null) this.soundEnabled = soundEnabled;
    if (privacyMode != null) {
      this.privacyMode = privacyMode;
      setMoneyMask(privacyMode);
    }
    if (weekStart != null) this.weekStart = weekStart == 0 ? 0 : 1;
    if (currency != null) {
      const allowedCurrencies = {'CNY', 'USD', 'EUR', 'GBP', 'JPY'};
      if (!allowedCurrencies.contains(currency)) {
        throw const FormatException('不支持的账本币种。');
      }
      final canChange = entries.isEmpty &&
          reimbursementEvents.isEmpty &&
          wallets.every((wallet) => wallet.balance == 0);
      if (currency == this.currency || canChange) {
        this.currency = currency;
        wallets = wallets
            .map((wallet) => wallet.copyWith(currency: currency))
            .toList(growable: false);
        setMoneyCurrency(currency);
      }
    }
    if (darkStartTime != null) this.darkStartTime = darkStartTime;
    if (darkEndTime != null) this.darkEndTime = darkEndTime;
    if (defaultWalletId != null &&
        wallets.any((wallet) => wallet.id == defaultWalletId)) {
      this.defaultWalletId = defaultWalletId;
    }
    if (defaultExpenseCategoryId != null &&
        categories.any(
          (category) =>
              category.id == defaultExpenseCategoryId &&
              category.type == EntryType.expense,
        )) {
      this.defaultExpenseCategoryId = defaultExpenseCategoryId;
    }
    if (defaultIncomeCategoryId != null &&
        categories.any(
          (category) =>
              category.id == defaultIncomeCategoryId &&
              category.type == EntryType.income,
        )) {
      this.defaultIncomeCategoryId = defaultIncomeCategoryId;
    }
    if (defaultEntryType != null) {
      this.defaultEntryType =
          defaultEntryType == 'income' ? 'income' : 'expense';
    }
    if (analyticsRangeDays != null) {
      this.analyticsRangeDays = analyticsRangeDays.clamp(7, 1095).toInt();
    }
    if (analyticsUseNetExpense != null) {
      this.analyticsUseNetExpense = analyticsUseNetExpense;
    }
    if (useCustomAccountingCalendar != null) {
      this.useCustomAccountingCalendar = useCustomAccountingCalendar;
    }
    if (accountingCycleStartDay != null) {
      this.accountingCycleStartDay =
          accountingCycleStartDay.clamp(1, 28).toInt();
    }
    if (fiscalYearStartMonth != null) {
      this.fiscalYearStartMonth =
          fiscalYearStartMonth.clamp(1, 12).toInt();
    }
    if (showCents != null) {
      this.showCents = showCents;
      setMoneyShowCents(showCents);
    }
    if (confirmBeforeDelete != null) {
      this.confirmBeforeDelete = confirmBeforeDelete;
    }
    if (showHealthScore != null) this.showHealthScore = showHealthScore;
    if (themeMode == 'time') darkMode = _isWithinDarkSchedule();
    await _changed();
  }

  bool _isWithinDarkSchedule() {
    int parseMinutes(String raw, int fallback) {
      final parts = raw.split(':');
      if (parts.length != 2) return fallback;
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour == null ||
          minute == null ||
          hour < 0 ||
          hour > 23 ||
          minute < 0 ||
          minute > 59) {
        return fallback;
      }
      return hour * 60 + minute;
    }

    final now = DateTime.now();
    final current = now.hour * 60 + now.minute;
    final start = parseMinutes(darkStartTime, 18 * 60);
    final end = parseMinutes(darkEndTime, 6 * 60);
    if (start == end) return true;
    if (start < end) return current >= start && current < end;
    return current >= start || current < end;
  }

  Future<void> setLauncherIcon(String value) async {
    launcherIconId = value;
    await _storage.setLauncherIcon(value);
    await _persist();
    notifyListeners();
  }

  Future<void> setReducedMotion(bool value) async {
    reducedMotion = value;
    await _changed();
  }

  Map<String, dynamic> _budgetItemExport(BudgetItem item) {
    final related = entries.where((entry) => entry.budgetItemId == item.id);
    final pending = related.fold<int>(
      0,
      (sum, entry) => sum + entry.reimbursementRemaining,
    );
    return {
      ...item.toJson(),
      'spent_amount': spentForItem(item.id),
      'pending_reimbursement_amount': pending,
    };
  }

  Map<String, dynamic> toJsonMap() => {
        'schemaVersion': 6,
        'dataRevision': dataRevision,
        'meta': {
          'version': '1.9.1',
          'exportDate': DateTime.now().toIso8601String(),
          'platform': 'mobile',
          'moneyUnit': 'cent',
        },
        'wallets': wallets.map((item) => item.toJson()).toList(),
        'categories': categories
            .where((item) => item.isCustom)
            .map((item) => item.toJson())
            .toList(),
        'expenses': entries.map((item) => item.toJson()).toList(),
        'reimbursementEvents':
            reimbursementEvents.map((item) => item.toJson()).toList(),
        'budgets': budgets.map((item) => item.toJson()).toList(),
        'budgetItems': budgetItems.map(_budgetItemExport).toList(),
        'budgetTemplates':
            budgetTemplates.map((item) => item.toJson()).toList(),
        'budgetSettlements':
            budgetSettlements.map((item) => item.toJson()).toList(),
        'goals': goals.map((item) => item.toJson()).toList(),
        'reports': reports.map((item) => item.toJson()).toList(),
        'importBatches': importBatches.map((item) => item.toJson()).toList(),
        'theme': {
          'themeMode': themeMode,
          'themeColor': themeColor,
          'themeIntensity': themeIntensity,
          'layoutDensity': layoutDensity,
          'soundEnabled': soundEnabled,
          'privacyMode': privacyMode,
          'weekStart': weekStart,
          'currency': currency,
          'darkStartTime': darkStartTime,
          'darkEndTime': darkEndTime,
          'defaultWalletId': defaultWalletId,
          'defaultExpenseCategoryId': defaultExpenseCategoryId,
          'defaultIncomeCategoryId': defaultIncomeCategoryId,
          'defaultEntryType': defaultEntryType,
          'analyticsRangeDays': analyticsRangeDays,
          'analyticsUseNetExpense': analyticsUseNetExpense,
          'useCustomAccountingCalendar': useCustomAccountingCalendar,
          'accountingCycleStartDay': accountingCycleStartDay,
          'fiscalYearStartMonth': fiscalYearStartMonth,
          'showCents': showCents,
          'confirmBeforeDelete': confirmBeforeDelete,
          'showHealthScore': showHealthScore,
          'launcherIconId': launcherIconId,
          'isDarkMode': darkMode,
          'darkMode': darkMode,
          'reducedMotion': reducedMotion,
        },
        'user': {
          'username': username,
          'avatar': avatar,
          'setupCompleted': setupCompleted,
          'tags': profileTags,
        },
        'tags': profileTags,
        'budgetsNested': budgets
            .map(
              (budget) => {
                ...budget.toJson(),
                'items': budgetItems
                    .where((item) => item.budgetId == budget.id)
                    .map(_budgetItemExport)
                    .toList(),
              },
            )
            .toList(),
        'archivedBudgets': budgets
            .where((budget) => budget.status == BudgetStatus.archived)
            .map((budget) => budget.toJson())
            .toList(),
        'activeBudgets': budgets
            .where((budget) => budget.status == BudgetStatus.active)
            .map((budget) => budget.toJson())
            .toList(),
        'stats': {
          'budgetsCount': budgets.length,
          'archivedCount': budgets
              .where((budget) => budget.status == BudgetStatus.archived)
              .length,
          'activeCount': budgets
              .where((budget) => budget.status == BudgetStatus.active)
              .length,
        },
      };

  String exportJson() =>
      const JsonEncoder.withIndent('  ').convert(toJsonMap());

  Future<void> importJson(String raw, {bool persist = true}) async {
    final backupBytes = utf8.encode(raw).length;
    if (backupBytes > maxBackupBytes) {
      throw const FormatException('备份文件超过 25 MB，暂不支持导入。');
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('Backup root must be a JSON object.');
    }

    final root = decoded.cast<String, dynamic>();
    final schema = (root['schemaVersion'] as num?)?.toInt() ?? 1;

    dynamic normalizeMoney(dynamic value) {
      if (schema >= 2) {
        if (value is num) return value.round();
        final parsed = num.tryParse(value?.toString() ?? '');
        return parsed?.round() ?? value;
      }
      if (value is num) return value.toDouble();
      return value;
    }

    final importedWallets = _list(root['wallets']).map((rawItem) {
      final item = _map(rawItem);
      item['balance'] = normalizeMoney(item['balance']);
      return Wallet.fromJson(item);
    }).toList();

    final importedCategories = _list(root['categories'])
        .map((item) => Category.fromJson(_map(item)))
        .where((item) => item.isCustom)
        .toList();

    final rawEntries = _list(root['expenses']).isNotEmpty
        ? _list(root['expenses'])
        : _list(root['entries']);
    final importedEntries = rawEntries.map((rawItem) {
      final item = _map(rawItem);
      for (final key in const [
        'amount',
        'pending_reimbursement_amount',
        'reimbursement_expected',
        'reimbursed_amount',
      ]) {
        if (item.containsKey(key)) {
          item[key] = normalizeMoney(item[key]);
        }
      }
      return LedgerEntry.fromJson(item);
    }).toList();
    if (importedEntries.length > maxEntryCount) {
      throw const FormatException('备份流水超过 50,000 笔，请拆分或迁移后再导入。');
    }

    final importedReimbursementEvents = _list(root['reimbursementEvents'])
        .map((rawItem) {
          final item = _map(rawItem);
          if (item.containsKey('amount')) {
            item['amount'] = normalizeMoney(item['amount']);
          }
          return ReimbursementEvent.fromJson(item);
        })
        .where((event) => event.amount > 0)
        .toList();

    final importedBudgets = _list(root['budgets']).map((rawItem) {
      final item = _map(rawItem);
      item['total_amount'] = normalizeMoney(item['total_amount']);
      return Budget.fromJson(item);
    }).toList();

    final nestedBudgets = _list(root['budgetsNested']);
    final nestedItems =
        nestedBudgets.expand((budget) => _list(_map(budget)['items'])).toList();
    final itemSource =
        nestedItems.isNotEmpty ? nestedItems : _list(root['budgetItems']);
    final importedBudgetItems = itemSource.map((rawItem) {
      final item = _map(rawItem);
      item['budget_amount'] = normalizeMoney(item['budget_amount']);
      final formula = _map(item['formula_params']);
      if (formula.containsKey('daily_cost')) {
        formula['daily_cost'] = normalizeMoney(formula['daily_cost']);
      }
      item['formula_params'] = formula;
      item['allocations'] = _list(item['allocations']).map((rawAllocation) {
        final allocation = _map(rawAllocation);
        allocation['amount'] = normalizeMoney(allocation['amount']);
        return allocation;
      }).toList();
      return BudgetItem.fromJson(item);
    }).toList();

    final templateSource = _list(root['budgetTemplates']).isNotEmpty
        ? _list(root['budgetTemplates'])
        : _list(root['templates']);
    final importedTemplates = templateSource.map((rawItem) {
      final item = _map(rawItem);
      if (item.containsKey('totalAmount')) {
        item['totalAmount'] = normalizeMoney(item['totalAmount']);
      }
      if (item.containsKey('total_amount')) {
        item['total_amount'] = normalizeMoney(item['total_amount']);
      }
      final rawTemplateItems = _list(item['items']);
      item['items'] = rawTemplateItems.map((rawTemplateItem) {
        final templateItem = _map(rawTemplateItem);
        if (templateItem.containsKey('budget_amount')) {
          templateItem['budget_amount'] =
              normalizeMoney(templateItem['budget_amount']);
        }
        if (templateItem.containsKey('amount')) {
          templateItem['amount'] = normalizeMoney(templateItem['amount']);
        }
        final formula = _map(templateItem['formula_params']);
        if (formula.containsKey('daily_cost')) {
          formula['daily_cost'] = normalizeMoney(formula['daily_cost']);
        }
        templateItem['formula_params'] = formula;
        templateItem['allocations'] =
            _list(templateItem['allocations']).map((rawAllocation) {
          final allocation = _map(rawAllocation);
          allocation['amount'] = normalizeMoney(allocation['amount']);
          return allocation;
        }).toList();
        return templateItem;
      }).toList();
      return BudgetTemplate.fromJson(item);
    }).toList();

    final settlementSource = _list(root['budgetSettlements']).isNotEmpty
        ? _list(root['budgetSettlements'])
        : _list(root['settlements']);
    final importedSettlements = settlementSource.map((rawItem) {
      final item = _map(rawItem);
      for (final key in const [
        'total_amount',
        'gross_expense',
        'reimbursed_amount',
        'net_spent',
      ]) {
        if (item.containsKey(key)) item[key] = normalizeMoney(item[key]);
      }
      final categoryTotals = _map(item['category_totals']);
      item['category_totals'] = categoryTotals.map(
        (key, value) => MapEntry(key, normalizeMoney(value)),
      );
      return BudgetSettlement.fromJson(item);
    }).toList();

    final importedGoals = _list(root['goals']).map((rawItem) {
      final item = _map(rawItem);
      item['target_amount'] = normalizeMoney(item['target_amount']);
      item['current_amount'] = normalizeMoney(item['current_amount']);
      return Goal.fromJson(item);
    }).toList();

    final importedReports = _list(root['reports']).map((rawItem) {
      final item = _map(rawItem);
      if (schema < 2) {
        final stats = _map(item['stats']);
        for (final key in const [
          'totalSpent',
          'grossExpense',
          'reimbursedAmount',
          'netExpense',
          'totalIncome',
          'cashFlow',
        ]) {
          if (stats.containsKey(key)) {
            stats[key] = normalizeMoney(stats[key]);
          }
        }
        for (final key in const ['topCategory', 'peakDay']) {
          final pair = _list(stats[key]);
          if (pair.length >= 2) pair[1] = normalizeMoney(pair[1]);
          if (pair.isNotEmpty) stats[key] = pair;
        }
        final compare = _map(stats['compare']);
        for (final sectionName in const ['prev', 'delta']) {
          final section = _map(compare[sectionName]);
          for (final key in const [
            'totalSpent',
            'totalIncome',
            'net',
          ]) {
            if (section.containsKey(key)) {
              section[key] = normalizeMoney(section[key]);
            }
          }
          compare[sectionName] = section;
        }
        if (compare.isNotEmpty) stats['compare'] = compare;
        for (final listKey in const ['trendData', 'categoryData']) {
          stats[listKey] = _list(stats[listKey]).map((rawPoint) {
            final point = _map(rawPoint);
            final moneyKey = listKey == 'trendData' ? 'amount' : 'value';
            if (point.containsKey(moneyKey)) {
              point[moneyKey] = normalizeMoney(point[moneyKey]);
            }
            return point;
          }).toList();
        }
        stats['monthIntensity'] =
            _list(stats['monthIntensity']).map(normalizeMoney).toList();
        item['stats'] = stats;
      }
      return ReportSnapshot.fromJson(item);
    }).toList();

    final importedBatches = _list(root['importBatches']).map((rawItem) {
      final item = _map(rawItem);
      for (final key in const [
        'expense_amount',
        'income_amount',
        'refund_amount',
      ]) {
        if (item.containsKey(key)) item[key] = normalizeMoney(item[key]);
      }
      return ImportBatch.fromJson(item);
    }).toList();

    final theme = _map(root['theme']);
    final user = _map(root['user']);
    final importedTags = <String>{
      ..._list(user['tags']).map((item) => item.toString().trim()),
      ..._list(root['tags']).map((item) => item.toString().trim()),
    }..removeWhere((item) => item.isEmpty);

    wallets = importedWallets.isEmpty
        ? [
            Wallet(
              id: newId(),
              name: '日常钱包',
              type: WalletType.daily,
              balance: 0,
              color: 0xFF58B89A,
            ),
          ]
        : importedWallets;
    final categoryMap = <String, Category>{
      for (final category in defaultCategories) category.id: category,
    };
    for (final category in importedCategories) {
      if (!categoryMap.containsKey(category.id)) {
        categoryMap[category.id] = category;
      }
    }
    categories = categoryMap.values.toList(growable: false);
    entries = importedEntries;
    dataRevision = (root['dataRevision'] as num?)?.toInt() ?? 0;
    reimbursementEvents = importedReimbursementEvents;
    _migrateLegacyReimbursements();
    budgets = importedBudgets;
    budgetItems = importedBudgetItems;
    budgetTemplates = importedTemplates;
    budgetSettlements = importedSettlements;
    goals = importedGoals;
    reports = importedReports;
    importBatches = importedBatches;
    username = nullableStoredString(user['username']) ?? '青荷用户';
    avatar = nullableStoredString(user['avatar']) ?? '';
    setupCompleted = user['setupCompleted'] != false;
    profileTags = importedTags.toList(growable: false);
    final importedThemeMode = theme['themeMode']?.toString();
    themeMode =
        const {'light', 'dark', 'system', 'time'}.contains(importedThemeMode)
            ? importedThemeMode!
            : ((theme['darkMode'] == true || theme['isDarkMode'] == true)
                ? 'dark'
                : 'light');
    themeColor = nullableStoredString(theme['themeColor']) ?? 'emerald';
    themeIntensity = nullableStoredString(theme['themeIntensity']) ?? 'bold';
    layoutDensity = nullableStoredString(theme['layoutDensity']) ?? 'standard';
    soundEnabled = theme['soundEnabled'] != false;
    privacyMode = theme['privacyMode'] == true;
    setMoneyMask(privacyMode);
    weekStart = (theme['weekStart'] as num?)?.toInt() == 0 ? 0 : 1;
    currency = nullableStoredString(theme['currency']) ?? 'CNY';
    setMoneyCurrency(currency);
    if (currency != 'CNY' &&
        wallets.every((wallet) => wallet.currency == 'CNY')) {
      wallets = wallets
          .map((wallet) => wallet.copyWith(currency: currency))
          .toList(growable: false);
    }
    darkStartTime = nullableStoredString(theme['darkStartTime']) ?? '18:00';
    darkEndTime = nullableStoredString(theme['darkEndTime']) ?? '06:00';
    defaultWalletId = nullableStoredString(theme['defaultWalletId']);
    defaultExpenseCategoryId =
        nullableStoredString(theme['defaultExpenseCategoryId']);
    defaultIncomeCategoryId =
        nullableStoredString(theme['defaultIncomeCategoryId']);
    defaultEntryType =
        theme['defaultEntryType'] == 'income' ? 'income' : 'expense';
    analyticsRangeDays = ((theme['analyticsRangeDays'] as num?)?.toInt() ?? 90)
        .clamp(7, 1095)
        .toInt();
    analyticsUseNetExpense = theme['analyticsUseNetExpense'] != false;
    useCustomAccountingCalendar =
        theme['useCustomAccountingCalendar'] == true;
    accountingCycleStartDay =
        ((theme['accountingCycleStartDay'] as num?)?.toInt() ?? 1)
            .clamp(1, 28)
            .toInt();
    fiscalYearStartMonth =
        ((theme['fiscalYearStartMonth'] as num?)?.toInt() ?? 1)
            .clamp(1, 12)
            .toInt();
    showCents = theme['showCents'] != false;
    setMoneyShowCents(showCents);
    confirmBeforeDelete = theme['confirmBeforeDelete'] != false;
    showHealthScore = theme['showHealthScore'] != false;
    launcherIconId = nullableStoredString(theme['launcherIconId']) ?? 'default';
    darkMode = themeMode == 'dark' ||
        (themeMode == 'time' && _isWithinDarkSchedule()) ||
        (themeMode != 'light' &&
            themeMode != 'system' &&
            (theme['darkMode'] == true || theme['isDarkMode'] == true));
    reducedMotion = theme['reducedMotion'] == true;

    _repairImportedReferences();
    _syncLegacyReimbursementSummaries();
    if (!wallets.any((wallet) => wallet.id == defaultWalletId)) {
      defaultWalletId = wallets.isEmpty ? null : wallets.first.id;
    }
    if (!categories.any(
      (category) =>
          category.id == defaultExpenseCategoryId &&
          category.type == EntryType.expense,
    )) {
      final expenseDefaults = categories
          .where((category) => category.type == EntryType.expense)
          .toList();
      defaultExpenseCategoryId =
          expenseDefaults.isEmpty ? null : expenseDefaults.first.id;
    }
    if (!categories.any(
      (category) =>
          category.id == defaultIncomeCategoryId &&
          category.type == EntryType.income,
    )) {
      final incomeDefaults = categories
          .where((category) => category.type == EntryType.income)
          .toList();
      defaultIncomeCategoryId =
          incomeDefaults.isEmpty ? null : incomeDefaults.first.id;
    }
    notifyListeners();
    if (persist) {
      await _persist();
    }
  }

  Future<bool> exportToFile() async {
    final uri = await _storage.exportFile(exportJson());
    return uri != null;
  }

  Future<bool> importFromFile() async {
    final raw = await _storage.importFile();
    if (raw == null || raw.trim().isEmpty) return false;
    await importJson(raw);
    return true;
  }

  Future<void> reset() async {
    _seed();
    darkMode = false;
    reducedMotion = false;
    selectedTab = 0;
    await _changed();
  }

  LedgerEntry _normalizedEntry(LedgerEntry entry) {
    if (entry.type == EntryType.income) {
      return entry.copyWith(
        clearBudget: true,
        reimbursementExpected: 0,
        reimbursedAmount: 0,
        reimbursementStatus: ReimbursementStatus.none,
        clearReimburseWallet: true,
        clearReimbursedAt: true,
      );
    }

    final expected = entry.reimbursementExpected.clamp(0, entry.amount).toInt();
    final reimbursed = entry.reimbursedAmount.clamp(0, expected).toInt();
    final status = expected == 0
        ? ReimbursementStatus.none
        : reimbursed == 0
            ? ReimbursementStatus.pending
            : reimbursed >= expected
                ? ReimbursementStatus.reimbursed
                : ReimbursementStatus.partial;

    return entry.copyWith(
      reimbursementExpected: expected,
      reimbursedAmount: reimbursed,
      reimbursementStatus: status,
      clearReimburseWallet: reimbursed == 0,
      reimbursedAt: status == ReimbursementStatus.reimbursed
          ? (entry.reimbursedAt ?? DateTime.now())
          : null,
      clearReimbursedAt: status != ReimbursementStatus.reimbursed,
    );
  }

  void _migrateLegacyReimbursements() {
    final eventExpenseIds =
        reimbursementEvents.map((event) => event.expenseEntryId).toSet();
    for (final entry in entries) {
      if (entry.type != EntryType.expense ||
          entry.reimbursedAmount <= 0 ||
          eventExpenseIds.contains(entry.id)) {
        continue;
      }
      reimbursementEvents.add(
        ReimbursementEvent(
          id: 'legacy-${entry.id}',
          expenseEntryId: entry.id,
          amount: entry.reimbursedAmount,
          occurredAt: entry.reimbursedAt ?? entry.date,
          walletId: entry.reimburseWalletId ?? entry.walletId,
          createdAt: entry.createdAt,
          source: 'legacy',
          note: '从旧版流水报销字段迁移',
        ),
      );
    }
  }

  void _syncLegacyReimbursementSummaries() {
    final entryIds = entries.map((entry) => entry.id).toSet();
    reimbursementEvents = reimbursementEvents
        .where((event) =>
            entryIds.contains(event.expenseEntryId) &&
            event.amount > 0 &&
            walletById(event.walletId) != null)
        .toList();
    final eventsByEntry = <String, List<ReimbursementEvent>>{};
    for (final event in reimbursementEvents) {
      (eventsByEntry[event.expenseEntryId] ??= []).add(event);
    }
    entries = entries.map((entry) {
      if (entry.type != EntryType.expense) return entry;
      final related = eventsByEntry[entry.id] ?? const <ReimbursementEvent>[];
      final total = related
          .fold<int>(0, (sum, event) => sum + event.amount)
          .clamp(0, entry.amount)
          .toInt();
      final status = entry.reimbursementExpected <= 0
          ? ReimbursementStatus.none
          : total <= 0
              ? ReimbursementStatus.pending
              : total >= entry.reimbursementExpected
                  ? ReimbursementStatus.reimbursed
                  : ReimbursementStatus.partial;
      final last = related.isEmpty
          ? null
          : ([...related]..sort(
                  (left, right) => left.occurredAt.compareTo(right.occurredAt),
                ))
              .last;
      return entry.copyWith(
        reimbursedAmount: total,
        reimbursementStatus: status,
        reimburseWalletId: last?.walletId,
        reimbursedAt: last?.occurredAt,
        clearReimburseWallet: last == null,
        clearReimbursedAt: last == null,
      );
    }).toList();
  }

  void _linkImportedRefunds(List<LedgerEntry> accepted) {
    final expenses = <LedgerEntry>[
      ...entries.where((entry) => entry.type == EntryType.expense),
      ...accepted.where((entry) => entry.type == EntryType.expense),
    ];
    final linked = <String>{};
    for (final refund in accepted.where((entry) => entry.isRefund)) {
      LedgerEntry? matched;
      var confidence = RefundMatchConfidence.none;
      final exact = expenses.where((entry) {
        return entry.source == refund.source &&
            refund.merchantOrderId != null &&
            refund.merchantOrderId!.isNotEmpty &&
            entry.merchantOrderId == refund.merchantOrderId;
      }).toList();
      if (exact.length == 1) {
        matched = exact.single;
        confidence = RefundMatchConfidence.exact;
      } else {
        final probable = expenses.where((entry) {
          final sameSource = entry.source == refund.source;
          final sameCounterparty = entry.counterparty != null &&
              entry.counterparty == refund.counterparty;
          final dateOk = !entry.date.isAfter(refund.date) &&
              refund.date.difference(entry.date).inDays <= 30;
          return sameSource &&
              sameCounterparty &&
              dateOk &&
              entry.amount >= refund.amount &&
              !linked.contains(entry.id);
        }).toList()
          ..sort((left, right) {
            final leftDays = refund.date.difference(left.date).inDays;
            final rightDays = refund.date.difference(right.date).inDays;
            return leftDays.compareTo(rightDays);
          });
        if (probable.length == 1 ||
            (probable.length > 1 &&
                refund.date.difference(probable[0].date).inDays <
                    refund.date.difference(probable[1].date).inDays)) {
          matched = probable.first;
          confidence = RefundMatchConfidence.probable;
        }
      }
      if (matched == null) continue;
      linked.add(matched.id);
      final linkedRefund = refund.copyWith(
        refundForEntryId: matched.id,
        refundMatchConfidence: confidence,
      );
      final acceptedIndex =
          accepted.indexWhere((entry) => entry.id == refund.id);
      if (acceptedIndex >= 0) accepted[acceptedIndex] = linkedRefund;
      final expenseIndex =
          entries.indexWhere((entry) => entry.id == matched!.id);
      if (expenseIndex >= 0) {
        final expense = entries[expenseIndex];
        entries[expenseIndex] = expense.copyWith(
          refundedAmount:
              min(expense.amount, expense.refundedAmount + refund.amount),
        );
      } else {
        final acceptedExpenseIndex =
            accepted.indexWhere((entry) => entry.id == matched!.id);
        if (acceptedExpenseIndex >= 0) {
          final expense = accepted[acceptedExpenseIndex];
          accepted[acceptedExpenseIndex] = expense.copyWith(
            refundedAmount:
                min(expense.amount, expense.refundedAmount + refund.amount),
          );
        }
      }
    }
    for (final candidate in accepted) {
      final index = entries.indexWhere((entry) => entry.id == candidate.id);
      if (index >= 0) entries[index] = candidate;
    }
  }

  void _applyBaseEntry(LedgerEntry entry, {required int multiplier}) {
    if (!entry.affectsBalance) return;
    final signedAmount =
        entry.type == EntryType.expense ? -entry.amount : entry.amount;
    _applyWalletDelta(entry.walletId, signedAmount * multiplier);
  }

  void _applyReimbursement(LedgerEntry entry, {required int multiplier}) {
    final related = reimbursementEvents
        .where((event) => event.expenseEntryId == entry.id)
        .toList(growable: false);
    if (related.isNotEmpty) {
      for (final event in related) {
        _applyWalletDelta(event.walletId, event.amount * multiplier);
      }
      return;
    }
    if (entry.reimbursedAmount <= 0) return;
    final walletId = entry.reimburseWalletId ?? entry.walletId;
    _applyWalletDelta(walletId, entry.reimbursedAmount * multiplier);
  }

  void _applyWalletDelta(String id, int delta) {
    final index = wallets.indexWhere((wallet) => wallet.id == id);
    if (index < 0) return;
    final wallet = wallets[index];
    wallets[index] = wallet.copyWith(balance: wallet.balance + delta);
  }

  String _canonicalCategoryId(String id, EntryType type) {
    const aliases = <String, String>{
      'study': 'education',
      'health': 'medical',
      'other-expense': 'other',
      'other-income': 'other_income',
      'partTime': 'part_time',
      'otherIncome': 'other_income',
    };
    final canonical = aliases[id] ?? id;
    final valid = categories.any(
      (category) => category.id == canonical && category.type == type,
    );
    if (valid) return canonical;
    return type == EntryType.income ? 'other_income' : 'other';
  }

  void _repairImportedReferences() {
    final walletIds = wallets.map((item) => item.id).toSet();
    final defaultWallet = wallets.first.id;
    final budgetIds = budgets.map((item) => item.id).toSet();

    // Remove orphan budget items before validating entry references. Otherwise
    // an entry can appear valid during the first pass and become dangling after
    // the item is removed.
    budgetItems = budgetItems
        .where((item) => budgetIds.contains(item.budgetId))
        .map(
          (item) => item.copyWith(
            categoryId: item.categoryId == null
                ? null
                : _canonicalCategoryId(
                    item.categoryId!,
                    EntryType.expense,
                  ),
          ),
        )
        .toList();
    final itemById = <String, BudgetItem>{
      for (final item in budgetItems) item.id: item,
    };

    entries = entries.map((entry) {
      final linkedItem =
          entry.budgetItemId == null ? null : itemById[entry.budgetItemId];
      final hasValidBudget =
          entry.budgetId == null || budgetIds.contains(entry.budgetId);
      final hasValidItem = entry.budgetItemId == null || linkedItem != null;
      final associationMatches = entry.budgetId == null ||
          linkedItem == null ||
          linkedItem.budgetId == entry.budgetId;
      final validRefundWallet = entry.reimburseWalletId == null ||
          walletIds.contains(entry.reimburseWalletId);

      return _normalizedEntry(
        entry.copyWith(
          walletId: walletIds.contains(entry.walletId)
              ? entry.walletId
              : defaultWallet,
          categoryId: _canonicalCategoryId(entry.categoryId, entry.type),
          clearBudgetId:
              !hasValidBudget || !hasValidItem || !associationMatches,
          clearBudgetItemId: !hasValidItem || !associationMatches,
          clearReimburseWallet: !validRefundWallet,
        ),
      );
    }).toList();

    budgetTemplates = budgetTemplates.map((template) {
      return template.copyWith(
        items: template.items.map((item) {
          final categoryId = item.categoryId;
          return item.copyWith(
            categoryId: categoryId == null
                ? null
                : _canonicalCategoryId(categoryId, EntryType.expense),
          );
        }).toList(growable: false),
      );
    }).toList();
  }

  Future<void> _changed() async {
    dataRevision++;
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() => _storage.write(jsonEncode(toJsonMap()));

  static List<dynamic> _list(dynamic value) => value is List ? value : const [];

  static Map<String, dynamic> _map(dynamic value) =>
      value is Map ? value.cast<String, dynamic>() : <String, dynamic>{};
}
