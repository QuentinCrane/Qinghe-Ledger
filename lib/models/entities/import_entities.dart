part of '../entities.dart';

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
