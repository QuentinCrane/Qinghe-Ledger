import 'dart:math';

enum EntryType { expense, income }

enum WalletType { daily, savings, credit, other }

enum BudgetStatus { active, archived }

enum ReimbursementStatus { none, pending, partial, reimbursed }

enum BudgetCalculationType { manual, formula, calendar }

enum RefundMatchConfidence { none, probable, exact }

String newId() {
  final timestamp = DateTime.now().microsecondsSinceEpoch;
  final random = Random.secure().nextInt(1 << 32);
  return '$timestamp-$random';
}

int moneyFromYuan(String value) {
  final normalized = value.trim().replaceAll(',', '');
  return ((double.tryParse(normalized) ?? 0) * 100).round();
}

bool _moneyMasked = false;
bool _moneyShowCents = true;
String _moneyCurrency = 'CNY';

void setMoneyMask(bool value) {
  _moneyMasked = value;
}

void setMoneyShowCents(bool value) {
  _moneyShowCents = value;
}

void setMoneyCurrency(String value) {
  const allowed = {'CNY', 'USD', 'EUR', 'GBP', 'JPY'};
  _moneyCurrency = allowed.contains(value) ? value : 'CNY';
}

String get _moneySymbol => switch (_moneyCurrency) {
      'USD' => r'$',
      'EUR' => '€',
      'GBP' => '£',
      'JPY' => '¥',
      _ => '¥',
    };

String moneyText(int cents) {
  if (_moneyMasked) return '$_moneySymbol••••';
  final showDecimals = _moneyShowCents && _moneyCurrency != 'JPY';
  final value = cents / 100;
  return '$_moneySymbol${value.toStringAsFixed(showDecimals ? 2 : 0)}';
}

class Wallet {
  const Wallet({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    required this.color,
    this.userId = 'local',
    this.icon = 'wallet',
    this.currency = 'CNY',
    this.openingBalance,
    this.createdAt,
  });

  final String id;
  final String name;
  final WalletType type;
  final int balance;
  final int color;
  final String userId;
  final String icon;
  final String currency;
  final int? openingBalance;
  final DateTime? createdAt;

  Wallet copyWith({
    String? name,
    WalletType? type,
    int? balance,
    int? color,
    String? userId,
    String? icon,
    String? currency,
    int? openingBalance,
    DateTime? createdAt,
  }) {
    return Wallet(
      id: id,
      name: name ?? this.name,
      type: type ?? this.type,
      balance: balance ?? this.balance,
      color: color ?? this.color,
      userId: userId ?? this.userId,
      icon: icon ?? this.icon,
      currency: currency ?? this.currency,
      openingBalance: openingBalance ?? this.openingBalance,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'type': type.name,
        'balance': balance,
        'color': color,
        'icon': icon,
        'currency': currency,
        'opening_balance': openingBalance,
        'created_at': createdAt?.toIso8601String(),
      };

  factory Wallet.fromJson(Map<String, dynamic> json) {
    return Wallet(
      id: _requiredId(json['id']),
      name: _stringOr(json['name'], '钱包'),
      type: WalletType.values.firstWhere(
        (value) => value.name == json['type'],
        orElse: () => WalletType.other,
      ),
      balance: moneyFromStoredValue(json['balance']),
      color: colorFromStoredValue(json['color'], 0xFF67B99A),
      userId: _stringOr(json['user_id'], 'local'),
      icon:
          _stringOr(json['icon'], _walletTypeIconKey(json['type']?.toString())),
      currency: _stringOr(json['currency'], 'CNY'),
      openingBalance: json.containsKey('opening_balance')
          ? moneyFromStoredValue(json['opening_balance'])
          : null,
      createdAt: parseStoredDate(json['created_at']),
    );
  }
}

class WalletReconciliation {
  const WalletReconciliation({
    required this.walletId,
    required this.openingBalance,
    required this.periodIncome,
    required this.periodExpense,
    required this.reimbursements,
    required this.expectedBalance,
    required this.currentBalance,
  });

  final String walletId;
  final int openingBalance;
  final int periodIncome;
  final int periodExpense;
  final int reimbursements;
  final int expectedBalance;
  final int currentBalance;

  int get difference => currentBalance - expectedBalance;
  bool get isBalanced => difference == 0;
}

String _walletTypeIconKey(String? type) => switch (type) {
      'savings' => 'piggy_bank',
      'credit' => 'credit_card',
      'other' => 'coins',
      _ => 'wallet',
    };

class Category {
  const Category({
    required this.id,
    required this.name,
    required this.icon,
    required this.type,
    this.isCustom = false,
  });

  final String id;
  final String name;
  final String icon;
  final EntryType type;
  final bool isCustom;

  Category copyWith({
    String? name,
    String? icon,
    EntryType? type,
    bool? isCustom,
  }) {
    return Category(
      id: id,
      name: name ?? this.name,
      icon: icon ?? this.icon,
      type: type ?? this.type,
      isCustom: isCustom ?? this.isCustom,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'icon': icon,
        'type': type.name,
        'isCustom': isCustom,
      };

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: _requiredId(json['id']),
      name: _stringOr(json['name'], '分类'),
      icon: _stringOr(json['icon'], 'category'),
      type: json['type'] == 'income' ? EntryType.income : EntryType.expense,
      isCustom: json['isCustom'] == true || json['is_custom'] == true,
    );
  }
}

class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.walletId,
    required this.amount,
    required this.description,
    required this.date,
    required this.createdAt,
    required this.type,
    required this.categoryId,
    this.budgetId,
    this.budgetItemId,
    this.reimbursementStatus = ReimbursementStatus.none,
    this.reimbursementExpected = 0,
    this.reimbursedAmount = 0,
    this.reimburseWalletId,
    this.reimbursedAt,
    this.tags = const [],
    this.source = 'manual',
    this.externalId,
    this.merchantOrderId,
    this.counterparty,
    this.originalCategory,
    this.paymentMethod,
    this.transactionStatus,
    this.rawNote,
    this.importBatchId,
    this.affectsBalance = true,
    this.excludeFromAnalytics = false,
    this.isRefund = false,
    this.refundForEntryId,
    this.refundMatchConfidence = RefundMatchConfidence.none,
    this.refundedAmount = 0,
  });

  final String id;
  final String walletId;
  final int amount;
  final String description;
  final DateTime date;
  final DateTime createdAt;
  final EntryType type;
  final String categoryId;
  final String? budgetId;
  final String? budgetItemId;
  final ReimbursementStatus reimbursementStatus;
  final int reimbursementExpected;
  final int reimbursedAmount;
  final String? reimburseWalletId;
  final DateTime? reimbursedAt;
  final List<String> tags;
  final String source;
  final String? externalId;
  final String? merchantOrderId;
  final String? counterparty;
  final String? originalCategory;
  final String? paymentMethod;
  final String? transactionStatus;
  final String? rawNote;
  final String? importBatchId;
  final bool affectsBalance;
  final bool excludeFromAnalytics;
  final bool isRefund;
  final String? refundForEntryId;
  final RefundMatchConfidence refundMatchConfidence;
  final int refundedAmount;

  int get budgetImpact {
    if (type != EntryType.expense || excludeFromAnalytics) return 0;
    return max(0, amount - reimbursedAmount - refundedAmount);
  }

  int get reimbursementRemaining =>
      max(0, reimbursementExpected - reimbursedAmount);

  LedgerEntry copyWith({
    String? walletId,
    int? amount,
    String? description,
    DateTime? date,
    EntryType? type,
    String? categoryId,
    String? budgetId,
    String? budgetItemId,
    bool clearBudget = false,
    bool clearBudgetId = false,
    bool clearBudgetItemId = false,
    ReimbursementStatus? reimbursementStatus,
    int? reimbursementExpected,
    int? reimbursedAmount,
    String? reimburseWalletId,
    bool clearReimburseWallet = false,
    DateTime? reimbursedAt,
    bool clearReimbursedAt = false,
    List<String>? tags,
    String? source,
    String? externalId,
    bool clearExternalId = false,
    String? merchantOrderId,
    bool clearMerchantOrderId = false,
    String? counterparty,
    bool clearCounterparty = false,
    String? originalCategory,
    bool clearOriginalCategory = false,
    String? paymentMethod,
    bool clearPaymentMethod = false,
    String? transactionStatus,
    bool clearTransactionStatus = false,
    String? rawNote,
    bool clearRawNote = false,
    String? importBatchId,
    bool clearImportBatchId = false,
    bool? affectsBalance,
    bool? excludeFromAnalytics,
    bool? isRefund,
    String? refundForEntryId,
    bool clearRefundForEntry = false,
    RefundMatchConfidence? refundMatchConfidence,
    int? refundedAmount,
  }) {
    return LedgerEntry(
      id: id,
      walletId: walletId ?? this.walletId,
      amount: amount ?? this.amount,
      description: description ?? this.description,
      date: date ?? this.date,
      createdAt: createdAt,
      type: type ?? this.type,
      categoryId: categoryId ?? this.categoryId,
      budgetId:
          clearBudget || clearBudgetId ? null : (budgetId ?? this.budgetId),
      budgetItemId: clearBudget || clearBudgetItemId
          ? null
          : (budgetItemId ?? this.budgetItemId),
      reimbursementStatus: reimbursementStatus ?? this.reimbursementStatus,
      reimbursementExpected:
          reimbursementExpected ?? this.reimbursementExpected,
      reimbursedAmount: reimbursedAmount ?? this.reimbursedAmount,
      reimburseWalletId: clearReimburseWallet
          ? null
          : (reimburseWalletId ?? this.reimburseWalletId),
      reimbursedAt:
          clearReimbursedAt ? null : (reimbursedAt ?? this.reimbursedAt),
      tags: tags ?? this.tags,
      source: source ?? this.source,
      externalId: clearExternalId ? null : (externalId ?? this.externalId),
      merchantOrderId: clearMerchantOrderId
          ? null
          : (merchantOrderId ?? this.merchantOrderId),
      counterparty:
          clearCounterparty ? null : (counterparty ?? this.counterparty),
      originalCategory: clearOriginalCategory
          ? null
          : (originalCategory ?? this.originalCategory),
      paymentMethod:
          clearPaymentMethod ? null : (paymentMethod ?? this.paymentMethod),
      transactionStatus: clearTransactionStatus
          ? null
          : (transactionStatus ?? this.transactionStatus),
      rawNote: clearRawNote ? null : (rawNote ?? this.rawNote),
      importBatchId:
          clearImportBatchId ? null : (importBatchId ?? this.importBatchId),
      affectsBalance: affectsBalance ?? this.affectsBalance,
      excludeFromAnalytics: excludeFromAnalytics ?? this.excludeFromAnalytics,
      isRefund: isRefund ?? this.isRefund,
      refundForEntryId: clearRefundForEntry
          ? null
          : (refundForEntryId ?? this.refundForEntryId),
      refundMatchConfidence:
          refundMatchConfidence ?? this.refundMatchConfidence,
      refundedAmount: refundedAmount ?? this.refundedAmount,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'wallet_id': walletId,
        'amount': amount,
        'description': description,
        'expense_date': date.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
        'type': type.name,
        'category': categoryId,
        'budget_id': budgetId,
        'budget_item_id': budgetItemId,
        'reimbursement_status': reimbursementStatus.name,
        'reimbursement_expected': reimbursementExpected,
        'reimbursed_amount': reimbursedAmount,
        // Original Qinghe field names are retained for backup compatibility.
        'is_pending_reimbursement': reimbursementExpected > 0,
        'pending_reimbursement_amount': reimbursementExpected,
        'pending_reimbursement_status':
            reimbursementStatus == ReimbursementStatus.reimbursed
                ? 'reimbursed'
                : reimbursementExpected > 0
                    ? 'pending'
                    : null,
        'reimbursed_at': reimbursedAt?.toIso8601String(),
        'reimburse_wallet_id': reimburseWalletId,
        'tags': tags,
        'source': source,
        'external_id': externalId,
        'merchant_order_id': merchantOrderId,
        'counterparty': counterparty,
        'original_category': originalCategory,
        'payment_method': paymentMethod,
        'transaction_status': transactionStatus,
        'raw_note': rawNote,
        'import_batch_id': importBatchId,
        'affects_balance': affectsBalance,
        'exclude_from_analytics': excludeFromAnalytics,
        'is_refund': isRefund,
        'refund_for_entry_id': refundForEntryId,
        'refund_match_confidence': refundMatchConfidence.name,
        'refunded_amount': refundedAmount,
      };

  factory LedgerEntry.fromJson(Map<String, dynamic> json) {
    final expected = moneyFromStoredValue(
      json['reimbursement_expected'] ?? json['pending_reimbursement_amount'],
    );
    final legacyStatus = json['pending_reimbursement_status'];
    final reimbursed = moneyFromStoredValue(
      json['reimbursed_amount'] ??
          (legacyStatus == 'reimbursed' ? expected : 0),
    ).clamp(0, expected > 0 ? expected : 1 << 62).toInt();

    final fallbackStatus = legacyStatus == 'reimbursed'
        ? ReimbursementStatus.reimbursed
        : expected <= 0
            ? ReimbursementStatus.none
            : reimbursed <= 0
                ? ReimbursementStatus.pending
                : reimbursed >= expected
                    ? ReimbursementStatus.reimbursed
                    : ReimbursementStatus.partial;

    final statusName = json['reimbursement_status']?.toString();
    final status = ReimbursementStatus.values.firstWhere(
      (value) => value.name == statusName,
      orElse: () => fallbackStatus,
    );

    return LedgerEntry(
      id: _requiredId(json['id']),
      walletId: _stringOr(json['wallet_id'], ''),
      amount: moneyFromStoredValue(json['amount']),
      description: _stringOr(json['description'], ''),
      date: parseStoredDate(json['expense_date'] ?? json['date']) ??
          DateTime.now(),
      createdAt: parseStoredDate(json['created_at']) ?? DateTime.now(),
      type: json['type'] == 'income' ? EntryType.income : EntryType.expense,
      categoryId: _stringOr(
        json['category'],
        json['type'] == 'income' ? 'other_income' : 'other',
      ),
      budgetId: nullableStoredString(json['budget_id']),
      budgetItemId: nullableStoredString(json['budget_item_id']),
      reimbursementStatus: status,
      reimbursementExpected: expected,
      reimbursedAmount: reimbursed,
      reimburseWalletId: nullableStoredString(json['reimburse_wallet_id']),
      reimbursedAt: parseStoredDate(json['reimbursed_at']),
      tags: (json['tags'] as List?)
              ?.map((value) => value.toString())
              .where((value) => value.trim().isNotEmpty)
              .toList(growable: false) ??
          const [],
      source: _stringOr(json['source'], 'manual'),
      externalId: nullableStoredString(json['external_id']),
      merchantOrderId: nullableStoredString(json['merchant_order_id']),
      counterparty: nullableStoredString(json['counterparty']),
      originalCategory: nullableStoredString(json['original_category']),
      paymentMethod: nullableStoredString(json['payment_method']),
      transactionStatus: nullableStoredString(json['transaction_status']),
      rawNote: nullableStoredString(json['raw_note']),
      importBatchId: nullableStoredString(json['import_batch_id']),
      affectsBalance: json['affects_balance'] != false,
      excludeFromAnalytics: json['exclude_from_analytics'] == true,
      isRefund: json['is_refund'] == true,
      refundForEntryId: nullableStoredString(json['refund_for_entry_id']),
      refundMatchConfidence: RefundMatchConfidence.values.firstWhere(
        (value) => value.name == json['refund_match_confidence'],
        orElse: () => json['refund_for_entry_id'] == null
            ? RefundMatchConfidence.none
            : RefundMatchConfidence.probable,
      ),
      refundedAmount: moneyFromStoredValue(json['refunded_amount']),
    );
  }
}

/// A reimbursement is a cash event, not a mutable flag on the expense.
/// LedgerEntry keeps a denormalized summary for old backups and old widgets.
class ReimbursementEvent {
  const ReimbursementEvent({
    required this.id,
    required this.expenseEntryId,
    required this.amount,
    required this.occurredAt,
    required this.walletId,
    required this.createdAt,
    this.source = 'manual',
    this.externalId,
    this.note = '',
  });

  final String id;
  final String expenseEntryId;
  final int amount;
  final DateTime occurredAt;
  final String walletId;
  final DateTime createdAt;
  final String source;
  final String? externalId;
  final String note;

  Map<String, dynamic> toJson() => {
        'id': id,
        'expense_entry_id': expenseEntryId,
        'amount': amount,
        'occurred_at': occurredAt.toIso8601String(),
        'wallet_id': walletId,
        'created_at': createdAt.toIso8601String(),
        'source': source,
        'external_id': externalId,
        'note': note,
      };

  factory ReimbursementEvent.fromJson(Map<String, dynamic> json) {
    return ReimbursementEvent(
      id: _requiredId(json['id']),
      expenseEntryId: _stringOr(json['expense_entry_id'], ''),
      amount: moneyFromStoredValue(json['amount']),
      occurredAt: parseStoredDate(json['occurred_at']) ?? DateTime.now(),
      walletId: _stringOr(json['wallet_id'], ''),
      createdAt: parseStoredDate(json['created_at']) ?? DateTime.now(),
      source: _stringOr(json['source'], 'manual'),
      externalId: nullableStoredString(json['external_id']),
      note: _stringOr(json['note'], ''),
    );
  }
}

class ImportBatch {
  const ImportBatch({
    required this.id,
    required this.source,
    required this.fileName,
    required this.importedAt,
    required this.walletId,
    required this.importedCount,
    required this.skippedCount,
    required this.duplicateCount,
    required this.expenseAmount,
    required this.incomeAmount,
    required this.refundAmount,
    required this.affectsBalance,
    required this.tags,
    required this.startDate,
    required this.endDate,
    this.note = '',
  });

  final String id;
  final String source;
  final String fileName;
  final DateTime importedAt;
  final String walletId;
  final int importedCount;
  final int skippedCount;
  final int duplicateCount;
  final int expenseAmount;
  final int incomeAmount;
  final int refundAmount;
  final bool affectsBalance;
  final List<String> tags;
  final DateTime? startDate;
  final DateTime? endDate;
  final String note;

  ImportBatch copyWith({
    int? importedCount,
    int? skippedCount,
    int? duplicateCount,
    int? expenseAmount,
    int? incomeAmount,
    int? refundAmount,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return ImportBatch(
      id: id,
      source: source,
      fileName: fileName,
      importedAt: importedAt,
      walletId: walletId,
      importedCount: importedCount ?? this.importedCount,
      skippedCount: skippedCount ?? this.skippedCount,
      duplicateCount: duplicateCount ?? this.duplicateCount,
      expenseAmount: expenseAmount ?? this.expenseAmount,
      incomeAmount: incomeAmount ?? this.incomeAmount,
      refundAmount: refundAmount ?? this.refundAmount,
      affectsBalance: affectsBalance,
      tags: tags,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      note: note,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'source': source,
        'file_name': fileName,
        'imported_at': importedAt.toIso8601String(),
        'wallet_id': walletId,
        'imported_count': importedCount,
        'skipped_count': skippedCount,
        'duplicate_count': duplicateCount,
        'expense_amount': expenseAmount,
        'income_amount': incomeAmount,
        'refund_amount': refundAmount,
        'affects_balance': affectsBalance,
        'tags': tags,
        'start_date': startDate?.toIso8601String(),
        'end_date': endDate?.toIso8601String(),
        'note': note,
      };

  factory ImportBatch.fromJson(Map<String, dynamic> json) {
    return ImportBatch(
      id: _requiredId(json['id']),
      source: _stringOr(json['source'], 'unknown'),
      fileName: _stringOr(json['file_name'], 'statement'),
      importedAt: parseStoredDate(json['imported_at']) ?? DateTime.now(),
      walletId: _stringOr(json['wallet_id'], ''),
      importedCount: (json['imported_count'] as num?)?.toInt() ?? 0,
      skippedCount: (json['skipped_count'] as num?)?.toInt() ?? 0,
      duplicateCount: (json['duplicate_count'] as num?)?.toInt() ?? 0,
      expenseAmount: moneyFromStoredValue(json['expense_amount']),
      incomeAmount: moneyFromStoredValue(json['income_amount']),
      refundAmount: moneyFromStoredValue(json['refund_amount']),
      affectsBalance: json['affects_balance'] == true,
      tags: (json['tags'] as List?)
              ?.map((value) => value.toString())
              .where((value) => value.trim().isNotEmpty)
              .toList(growable: false) ??
          const [],
      startDate: parseStoredDate(json['start_date']),
      endDate: parseStoredDate(json['end_date']),
      note: _stringOr(json['note'], ''),
    );
  }
}

class ImportApplyResult {
  const ImportApplyResult({
    required this.importedCount,
    required this.duplicateCount,
    required this.skippedCount,
    required this.batchId,
  });

  final int importedCount;
  final int duplicateCount;
  final int skippedCount;
  final String batchId;
}

class Budget {
  const Budget({
    required this.id,
    required this.name,
    required this.totalAmount,
    required this.start,
    required this.end,
    required this.status,
    required this.createdAt,
    this.archivedAt,
    this.userId = 'local',
  });

  final String id;
  final String name;
  final int totalAmount;
  final DateTime start;
  final DateTime end;
  final BudgetStatus status;
  final DateTime createdAt;
  final DateTime? archivedAt;
  final String userId;

  String get period {
    final inclusiveDays = end.difference(start).inDays + 1;
    if (start.day == 1 &&
        end.year == start.year &&
        end.month == start.month + 1 &&
        end.day == 1 &&
        end.hour == 0) {
      return 'monthly';
    }
    if (start.month == 1 && start.day == 1 && inclusiveDays >= 365) {
      return 'yearly';
    }
    final nextMonth = DateTime(start.year, start.month + 1);
    if (start.day == 1 &&
        end.isAfter(nextMonth.subtract(const Duration(days: 1)))) {
      return 'monthly';
    }
    return 'custom';
  }

  Budget copyWith({
    String? name,
    int? totalAmount,
    DateTime? start,
    DateTime? end,
    BudgetStatus? status,
    DateTime? archivedAt,
    bool clearArchivedAt = false,
    String? userId,
  }) {
    return Budget(
      id: id,
      name: name ?? this.name,
      totalAmount: totalAmount ?? this.totalAmount,
      start: start ?? this.start,
      end: end ?? this.end,
      status: status ?? this.status,
      createdAt: createdAt,
      archivedAt: clearArchivedAt ? null : (archivedAt ?? this.archivedAt),
      userId: userId ?? this.userId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'total_amount': totalAmount,
        'start_date': start.toIso8601String(),
        'end_date': end.toIso8601String(),
        'status': status.name,
        'archived_at': archivedAt?.toIso8601String(),
        'created_at': createdAt.toIso8601String(),
        'period': period,
      };

  factory Budget.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final createdAt = parseStoredDate(json['created_at']) ?? now;
    final explicitStart = parseStoredDate(json['start_date']);
    final explicitEnd = parseStoredDate(json['end_date']);
    final period = json['period']?.toString();

    DateTime inferredStart() {
      if (explicitStart != null) return explicitStart;
      if (period == 'yearly' || period == 'year') {
        return DateTime(createdAt.year);
      }
      return DateTime(createdAt.year, createdAt.month);
    }

    DateTime inferredEnd(DateTime start) {
      if (explicitEnd != null) return explicitEnd;
      if (period == 'yearly' || period == 'year') {
        return DateTime(start.year + 1).subtract(const Duration(seconds: 1));
      }
      return DateTime(start.year, start.month + 1)
          .subtract(const Duration(seconds: 1));
    }

    final start = inferredStart();
    return Budget(
      id: _requiredId(json['id']),
      name: _stringOr(json['name'], '预算'),
      totalAmount: moneyFromStoredValue(json['total_amount']),
      start: start,
      end: inferredEnd(start),
      status: json['status'] == 'archived'
          ? BudgetStatus.archived
          : BudgetStatus.active,
      createdAt: createdAt,
      archivedAt: parseStoredDate(json['archived_at']),
      userId: _stringOr(json['user_id'], 'local'),
    );
  }
}

class BudgetAllocation {
  const BudgetAllocation({required this.date, required this.amount});

  final DateTime date;
  final int amount;

  Map<String, dynamic> toJson() => {
        'date': date.toIso8601String(),
        'amount': amount,
      };

  factory BudgetAllocation.fromJson(Map<String, dynamic> json) {
    return BudgetAllocation(
      date: parseStoredDate(json['date']) ?? DateTime.now(),
      amount: moneyFromStoredValue(json['amount']),
    );
  }
}

class BudgetItem {
  const BudgetItem({
    required this.id,
    required this.budgetId,
    required this.name,
    required this.amount,
    required this.categoryId,
    required this.icon,
    required this.color,
    this.calculationType = BudgetCalculationType.manual,
    this.formulaDays = 0,
    this.formulaDailyCost = 0,
    this.allocations = const <BudgetAllocation>[],
    this.createdAt,
  });

  final String id;
  final String budgetId;
  final String name;
  final int amount;
  final String? categoryId;
  final String icon;
  final int color;
  final BudgetCalculationType calculationType;
  final int formulaDays;
  final int formulaDailyCost;
  final List<BudgetAllocation> allocations;
  final DateTime? createdAt;

  int get configuredAmount => switch (calculationType) {
        BudgetCalculationType.formula => formulaDays * formulaDailyCost,
        BudgetCalculationType.calendar => allocations.fold<int>(
            0,
            (sum, allocation) => sum + allocation.amount,
          ),
        BudgetCalculationType.manual => amount,
      };

  BudgetItem copyWith({
    String? name,
    int? amount,
    String? categoryId,
    bool clearCategoryId = false,
    String? icon,
    int? color,
    BudgetCalculationType? calculationType,
    int? formulaDays,
    int? formulaDailyCost,
    List<BudgetAllocation>? allocations,
    DateTime? createdAt,
  }) {
    return BudgetItem(
      id: id,
      budgetId: budgetId,
      name: name ?? this.name,
      amount: amount ?? this.amount,
      categoryId: clearCategoryId ? null : categoryId ?? this.categoryId,
      icon: icon ?? this.icon,
      color: color ?? this.color,
      calculationType: calculationType ?? this.calculationType,
      formulaDays: formulaDays ?? this.formulaDays,
      formulaDailyCost: formulaDailyCost ?? this.formulaDailyCost,
      allocations: allocations ?? this.allocations,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'budget_id': budgetId,
        'name': name,
        'budget_amount': amount,
        // Runtime caches are deliberately exported as derived hints only.
        'spent_amount': 0,
        'pending_reimbursement_amount': 0,
        'category': categoryId,
        'icon': icon,
        'color': color,
        'calculation_type': calculationType.name,
        'formula_params': {
          'days': formulaDays,
          'daily_cost': formulaDailyCost,
        },
        'allocations': allocations.map((item) => item.toJson()).toList(),
        'created_at': createdAt?.toIso8601String(),
      };

  factory BudgetItem.fromJson(Map<String, dynamic> json) {
    final typeName = json['calculation_type']?.toString();
    final calculationType = BudgetCalculationType.values.firstWhere(
      (value) => value.name == typeName,
      orElse: () => BudgetCalculationType.manual,
    );
    final formula = _mapOrEmpty(json['formula_params']);
    final days = (formula['days'] as num?)?.toInt() ?? 0;
    final dailyCost = moneyFromStoredValue(formula['daily_cost']);
    final allocations = (json['allocations'] as List?)
            ?.whereType<Map>()
            .map(
              (item) => BudgetAllocation.fromJson(
                item.cast<String, dynamic>(),
              ),
            )
            .toList(growable: false) ??
        const <BudgetAllocation>[];
    final storedAmount = moneyFromStoredValue(json['budget_amount']);
    final derivedAmount = switch (calculationType) {
      BudgetCalculationType.formula => days * dailyCost,
      BudgetCalculationType.calendar => allocations.fold<int>(
          0,
          (sum, allocation) => sum + allocation.amount,
        ),
      BudgetCalculationType.manual => storedAmount,
    };
    return BudgetItem(
      id: _requiredId(json['id']),
      budgetId: _stringOr(json['budget_id'], ''),
      name: _stringOr(json['name'], '预算项'),
      amount: storedAmount > 0 ? storedAmount : derivedAmount,
      categoryId: nullableStoredString(json['category']),
      icon: _stringOr(json['icon'], 'category'),
      color: colorFromStoredValue(json['color'], 0xFF67B99A),
      calculationType: calculationType,
      formulaDays: days,
      formulaDailyCost: dailyCost,
      allocations: allocations,
      createdAt: parseStoredDate(json['created_at']),
    );
  }
}

class BudgetTemplateItem {
  const BudgetTemplateItem({
    required this.name,
    required this.amount,
    required this.categoryId,
    required this.icon,
    required this.color,
    this.calculationType = BudgetCalculationType.manual,
    this.formulaDays = 0,
    this.formulaDailyCost = 0,
    this.allocations = const <BudgetAllocation>[],
  });

  final String name;
  final int amount;
  final String? categoryId;
  final String icon;
  final int color;
  final BudgetCalculationType calculationType;
  final int formulaDays;
  final int formulaDailyCost;
  final List<BudgetAllocation> allocations;

  BudgetTemplateItem copyWith({
    String? name,
    int? amount,
    String? categoryId,
    bool clearCategoryId = false,
    String? icon,
    int? color,
    BudgetCalculationType? calculationType,
    int? formulaDays,
    int? formulaDailyCost,
    List<BudgetAllocation>? allocations,
  }) {
    return BudgetTemplateItem(
      name: name ?? this.name,
      amount: amount ?? this.amount,
      categoryId: clearCategoryId ? null : (categoryId ?? this.categoryId),
      icon: icon ?? this.icon,
      color: color ?? this.color,
      calculationType: calculationType ?? this.calculationType,
      formulaDays: formulaDays ?? this.formulaDays,
      formulaDailyCost: formulaDailyCost ?? this.formulaDailyCost,
      allocations: allocations ?? this.allocations,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'budget_amount': amount,
        'category': categoryId,
        'icon': icon,
        'color': color,
        'calculation_type': calculationType.name,
        'formula_params': {
          'days': formulaDays,
          'daily_cost': formulaDailyCost,
        },
        'allocations': allocations.map((item) => item.toJson()).toList(),
      };

  factory BudgetTemplateItem.fromJson(Map<String, dynamic> json) {
    final typeName = json['calculation_type']?.toString();
    final calculationType = BudgetCalculationType.values.firstWhere(
      (value) => value.name == typeName,
      orElse: () => BudgetCalculationType.manual,
    );
    final formula = _mapOrEmpty(json['formula_params']);
    final days = (formula['days'] as num?)?.toInt() ?? 0;
    final dailyCost = moneyFromStoredValue(formula['daily_cost']);
    final allocations = (json['allocations'] as List?)
            ?.whereType<Map>()
            .map(
              (item) => BudgetAllocation.fromJson(
                item.cast<String, dynamic>(),
              ),
            )
            .toList(growable: false) ??
        const <BudgetAllocation>[];
    final storedAmount = moneyFromStoredValue(
      json['budget_amount'] ?? json['amount'],
    );
    final derivedAmount = switch (calculationType) {
      BudgetCalculationType.formula => days * dailyCost,
      BudgetCalculationType.calendar => allocations.fold<int>(
          0,
          (sum, allocation) => sum + allocation.amount,
        ),
      BudgetCalculationType.manual => storedAmount,
    };
    return BudgetTemplateItem(
      name: _stringOr(json['name'], '预算项'),
      amount: storedAmount > 0 ? storedAmount : derivedAmount,
      categoryId: nullableStoredString(
        json['category'] ?? json['category_id'],
      ),
      icon: _stringOr(json['icon'], 'category'),
      color: colorFromStoredValue(json['color'], 0xFF67B99A),
      calculationType: calculationType,
      formulaDays: days,
      formulaDailyCost: dailyCost,
      allocations: allocations,
    );
  }
}

class BudgetTemplate {
  const BudgetTemplate({
    required this.id,
    required this.name,
    required this.totalAmount,
    required this.items,
    required this.createdAt,
  });

  final String id;
  final String name;
  final int totalAmount;
  final List<BudgetTemplateItem> items;
  final DateTime createdAt;

  BudgetTemplate copyWith({
    String? name,
    int? totalAmount,
    List<BudgetTemplateItem>? items,
  }) {
    return BudgetTemplate(
      id: id,
      name: name ?? this.name,
      totalAmount: totalAmount ?? this.totalAmount,
      items: items ?? this.items,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'totalAmount': totalAmount,
        'items': items.map((item) => item.toJson()).toList(),
        'created_at': createdAt.toIso8601String(),
      };

  factory BudgetTemplate.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
            .whereType<Map>()
            .map(
              (item) => BudgetTemplateItem.fromJson(
                item.cast<String, dynamic>(),
              ),
            )
            .toList(growable: false)
        : const <BudgetTemplateItem>[];
    final itemTotal = items.fold<int>(0, (sum, item) => sum + item.amount);
    return BudgetTemplate(
      id: _requiredId(json['id']),
      name: _stringOr(json['name'], '预算模板'),
      totalAmount: moneyFromStoredValue(
        json['totalAmount'] ?? json['total_amount'],
      ).clamp(itemTotal, 1 << 62).toInt(),
      items: items,
      createdAt: parseStoredDate(json['created_at']) ?? DateTime.now(),
    );
  }
}

class BudgetSettlement {
  const BudgetSettlement({
    required this.id,
    required this.budgetId,
    required this.budgetName,
    required this.start,
    required this.end,
    required this.settledAt,
    required this.totalAmount,
    required this.grossExpense,
    required this.reimbursedAmount,
    required this.netSpent,
    required this.transactionCount,
    required this.categoryTotals,
    required this.note,
  });

  final String id;
  final String budgetId;
  final String budgetName;
  final DateTime start;
  final DateTime end;
  final DateTime settledAt;
  final int totalAmount;
  final int grossExpense;
  final int reimbursedAmount;
  final int netSpent;
  final int transactionCount;
  final Map<String, int> categoryTotals;
  final String note;

  int get remaining => totalAmount - netSpent;

  double get utilization => totalAmount <= 0 ? 0 : netSpent / totalAmount;

  Map<String, dynamic> toJson() => {
        'id': id,
        'budget_id': budgetId,
        'budget_name': budgetName,
        'start_date': start.toIso8601String(),
        'end_date': end.toIso8601String(),
        'settled_at': settledAt.toIso8601String(),
        'total_amount': totalAmount,
        'gross_expense': grossExpense,
        'reimbursed_amount': reimbursedAmount,
        'net_spent': netSpent,
        'transaction_count': transactionCount,
        'category_totals': categoryTotals,
        'note': note,
      };

  factory BudgetSettlement.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final rawCategories = _mapOrEmpty(json['category_totals']);
    return BudgetSettlement(
      id: _requiredId(json['id']),
      budgetId: _stringOr(json['budget_id'], ''),
      budgetName: _stringOr(json['budget_name'], '预算结算'),
      start: parseStoredDate(json['start_date']) ?? now,
      end: parseStoredDate(json['end_date']) ?? now,
      settledAt: parseStoredDate(json['settled_at']) ?? now,
      totalAmount: moneyFromStoredValue(json['total_amount']),
      grossExpense: moneyFromStoredValue(json['gross_expense']),
      reimbursedAmount: moneyFromStoredValue(json['reimbursed_amount']),
      netSpent: moneyFromStoredValue(json['net_spent']),
      transactionCount: (json['transaction_count'] as num?)?.toInt() ?? 0,
      categoryTotals: rawCategories.map(
        (key, value) => MapEntry(key, moneyFromStoredValue(value)),
      ),
      note: _stringOr(json['note'], ''),
    );
  }
}

class Goal {
  const Goal({
    required this.id,
    required this.name,
    required this.targetAmount,
    required this.currentAmount,
    required this.deadline,
    required this.icon,
    required this.color,
    this.userId = 'local',
    this.createdAt,
    this.linkedWalletId,
    this.autoTrackWallet = false,
  });

  final String id;
  final String name;
  final int targetAmount;
  final int currentAmount;
  final DateTime? deadline;
  final String icon;
  final int color;
  final String userId;
  final DateTime? createdAt;
  final String? linkedWalletId;
  final bool autoTrackWallet;

  Goal copyWith({
    String? name,
    int? targetAmount,
    int? currentAmount,
    DateTime? deadline,
    bool clearDeadline = false,
    String? icon,
    int? color,
    String? userId,
    DateTime? createdAt,
    String? linkedWalletId,
    bool? autoTrackWallet,
    bool clearLinkedWallet = false,
  }) {
    return Goal(
      id: id,
      name: name ?? this.name,
      targetAmount: targetAmount ?? this.targetAmount,
      currentAmount: currentAmount ?? this.currentAmount,
      deadline: clearDeadline ? null : (deadline ?? this.deadline),
      icon: icon ?? this.icon,
      color: color ?? this.color,
      userId: userId ?? this.userId,
      createdAt: createdAt ?? this.createdAt,
      linkedWalletId:
          clearLinkedWallet ? null : (linkedWalletId ?? this.linkedWalletId),
      autoTrackWallet: autoTrackWallet ?? this.autoTrackWallet,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'target_amount': targetAmount,
        'current_amount': currentAmount,
        'deadline': deadline?.toIso8601String(),
        'icon': icon,
        'color': color,
        'created_at': createdAt?.toIso8601String(),
        'linked_wallet_id': linkedWalletId,
        'auto_track_wallet': autoTrackWallet,
      };

  factory Goal.fromJson(Map<String, dynamic> json) {
    return Goal(
      id: _requiredId(json['id']),
      name: _stringOr(json['name'], '储蓄目标'),
      targetAmount: moneyFromStoredValue(json['target_amount']),
      currentAmount: moneyFromStoredValue(json['current_amount']),
      deadline: parseStoredDate(json['deadline']),
      icon: _stringOr(json['icon'], 'savings'),
      color: colorFromStoredValue(json['color'], 0xFF67B99A),
      userId: _stringOr(json['user_id'], 'local'),
      createdAt: parseStoredDate(json['created_at']),
      linkedWalletId: nullableStoredString(json['linked_wallet_id']),
      autoTrackWallet: json['auto_track_wallet'] == true,
    );
  }
}

class ReportSnapshot {
  ReportSnapshot({
    required this.id,
    required this.title,
    required this.start,
    required this.end,
    required this.generatedAt,
    required this.totalExpense,
    required this.totalIncome,
    required this.transactionCount,
    required this.healthScore,
    int? reimbursedAmount,
    int? netExpense,
    int? cashFlow,
    double? savingsRate,
    bool? savingsRateDefined,
    this.sourceRevision,
    this.categoryTotals = const <String, int>{},
    this.extendedStats = const <String, dynamic>{},
    this.period,
    this.reportType,
  })  : reimbursedAmount = reimbursedAmount ?? 0,
        netExpense =
            netExpense ?? max(0, totalExpense - (reimbursedAmount ?? 0)),
        cashFlow =
            cashFlow ?? (totalIncome + (reimbursedAmount ?? 0) - totalExpense),
        savingsRate = savingsRate ??
            (totalIncome <= 0
                ? ((cashFlow ??
                            (totalIncome +
                                (reimbursedAmount ?? 0) -
                                totalExpense)) >
                        0
                    ? 1
                    : 0)
                : ((cashFlow ??
                            (totalIncome +
                                (reimbursedAmount ?? 0) -
                                totalExpense)) /
                        totalIncome)
                    .clamp(-9.99, 1.0)
                    .toDouble()),
        savingsRateDefined = savingsRateDefined ?? totalIncome > 0;

  final bool savingsRateDefined;

  /// Revision of the ledger data used to generate this snapshot.
  /// Legacy reports leave this null and cannot be checked for staleness.
  final int? sourceRevision;

  final String id;
  final String title;
  final DateTime start;
  final DateTime end;
  final DateTime generatedAt;
  final String? period;
  final String? reportType;

  /// All expense entries before reimbursement deduction.
  final int totalExpense;
  final int totalIncome;

  /// Application reimbursement plus imported platform refund deductions.
  final int reimbursedAmount;

  /// Budget/accounting expense after reimbursement and refund deduction.
  final int netExpense;

  /// Actual cash movement: ordinary income + recoveries - gross expense.
  /// It may stay positive when prior-period refunds exceed current spending.
  final int cashFlow;
  final double savingsRate;
  String get savingsRateDisplay => savingsRateDefined
      ? '${(savingsRate * 100).toStringAsFixed(1)}%'
      : '无收入基数';
  final int transactionCount;
  final int healthScore;
  final Map<String, int> categoryTotals;

  /// Preserves all legacy report fields such as topCategory, peakDay,
  /// persona, healthBreakdown, compare, trendData and monthIntensity.
  final Map<String, dynamic> extendedStats;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'period': period ?? '${start.year}-${start.month}',
        'type': reportType ?? 'custom',
        'dateRange': {
          'start': start.toIso8601String(),
          'end': end.toIso8601String(),
        },
        'generatedAt': generatedAt.toIso8601String(),
        'stats': {
          ...extendedStats,
          // Keep totalSpent for compatibility with the old Qinghe export.
          'totalSpent': totalExpense,
          'grossExpense': totalExpense,
          'reimbursedAmount': reimbursedAmount,
          'netExpense': netExpense,
          'totalIncome': totalIncome,
          'cashFlow': cashFlow,
          'savingsRate': savingsRate,
          'savingsRateDefined': savingsRateDefined,
          'sourceRevision': sourceRevision,
          'transactionCount': transactionCount,
          'healthScore': healthScore,
          'categoryTotals': categoryTotals,
        },
      };

  factory ReportSnapshot.fromJson(Map<String, dynamic> json) {
    final stats = _mapOrEmpty(json['stats']);
    final range = _mapOrEmpty(json['dateRange']);
    final now = DateTime.now();
    final period = nullableStoredString(json['period']);
    DateTime inferredStart() {
      final explicit = parseStoredDate(range['start']);
      if (explicit != null) return explicit;
      if (period != null) {
        final monthMatch = RegExp(r'^(\d{4})-(\d{1,2})$').firstMatch(period);
        if (monthMatch != null) {
          return DateTime(
            int.parse(monthMatch.group(1)!),
            int.parse(monthMatch.group(2)!),
          );
        }
        final year = int.tryParse(period);
        if (year != null && period.length == 4) return DateTime(year);
      }
      return now;
    }

    DateTime inferredEnd(DateTime start) {
      final explicit = parseStoredDate(range['end']);
      if (explicit != null) return explicit;
      if (period != null && RegExp(r'^\d{4}$').hasMatch(period)) {
        return DateTime(start.year + 1)
            .subtract(const Duration(microseconds: 1));
      }
      if (period != null && RegExp(r'^\d{4}-\d{1,2}$').hasMatch(period)) {
        return DateTime(start.year, start.month + 1)
            .subtract(const Duration(microseconds: 1));
      }
      return start;
    }

    final inferredReportStart = inferredStart();
    final gross = moneyFromStoredValue(
      stats['grossExpense'] ?? stats['totalSpent'],
    );
    final income = moneyFromStoredValue(stats['totalIncome']);
    final reimbursed = moneyFromStoredValue(stats['reimbursedAmount']);
    final net = stats.containsKey('netExpense')
        ? moneyFromStoredValue(stats['netExpense'])
        : (gross - reimbursed).clamp(0, 1 << 62).toInt();
    final categoryTotals = _mapOrEmpty(stats['categoryTotals']).map(
      (key, value) => MapEntry(key, moneyFromStoredValue(value)),
    );

    return ReportSnapshot(
      id: _requiredId(json['id']),
      title: _stringOr(json['title'], '财务报告'),
      start: inferredReportStart,
      end: inferredEnd(inferredReportStart),
      generatedAt:
          parseStoredDate(json['generatedAt'] ?? json['generated_at']) ?? now,
      period: period,
      reportType: nullableStoredString(json['type']),
      totalExpense: gross,
      totalIncome: income,
      reimbursedAmount: reimbursed,
      netExpense: net,
      cashFlow: stats.containsKey('cashFlow')
          ? moneyFromStoredValue(stats['cashFlow'])
          : income + reimbursed - gross,
      savingsRate: (stats['savingsRate'] as num?)?.toDouble(),
      savingsRateDefined: stats['savingsRateDefined'] as bool? ?? income > 0,
      sourceRevision: (stats['sourceRevision'] as num?)?.toInt(),
      transactionCount: (stats['transactionCount'] as num?)?.toInt() ?? 0,
      healthScore:
          ((stats['healthScore'] as num?)?.toInt() ?? 0).clamp(0, 100).toInt(),
      categoryTotals: categoryTotals,
      extendedStats: Map<String, dynamic>.from(stats),
    );
  }
}

int moneyFromStoredValue(dynamic value) {
  if (value is int) return value;
  if (value is num) return (value * 100).round();
  if (value is String) return moneyFromYuan(value);
  return 0;
}

int colorFromStoredValue(dynamic value, int fallback) {
  if (value is num) return value.toInt();
  if (value is String) {
    var raw = value.trim().toUpperCase();
    raw = raw.replaceFirst('#', '').replaceFirst('0X', '');
    if (raw.length == 6) raw = 'FF$raw';
    return int.tryParse(raw, radix: 16) ?? fallback;
  }
  return fallback;
}

DateTime? parseStoredDate(dynamic value) {
  if (value == null) return null;
  final raw = value.toString().trim();
  if (raw.isEmpty || raw == 'null') return null;
  return DateTime.tryParse(raw);
}

String? nullableStoredString(dynamic value) {
  if (value == null) return null;
  final raw = value.toString().trim();
  if (raw.isEmpty || raw == 'null') return null;
  return raw;
}

String _requiredId(dynamic value) => nullableStoredString(value) ?? newId();

String _stringOr(dynamic value, String fallback) =>
    nullableStoredString(value) ?? fallback;

Map<String, dynamic> _mapOrEmpty(dynamic value) {
  if (value is Map) return value.cast<String, dynamic>();
  return <String, dynamic>{};
}
