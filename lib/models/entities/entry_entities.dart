part of '../entities.dart';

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
