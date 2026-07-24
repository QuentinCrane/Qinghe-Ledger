import '../../models/entities.dart';

enum StatementSource { auto, wechat, alipay }

enum StatementDirection { expense, income, neutral }

enum DuplicatePolicy { skip, keepAll }

extension StatementSourceLabel on StatementSource {
  String get label => switch (this) {
        StatementSource.auto => '自动识别',
        StatementSource.wechat => '微信支付',
        StatementSource.alipay => '支付宝',
      };

  String get storageValue => switch (this) {
        StatementSource.auto => 'auto',
        StatementSource.wechat => 'wechat',
        StatementSource.alipay => 'alipay',
      };
}

class StatementFilePayload {
  const StatementFilePayload({
    required this.fileName,
    required this.mimeType,
    required this.rows,
  });

  final String fileName;
  final String mimeType;
  final List<List<String>> rows;

  factory StatementFilePayload.fromPlatformMap(Map<dynamic, dynamic> raw) {
    final rows = <List<String>>[];
    final rawRows = raw['rows'];
    if (rawRows is List) {
      for (final rawRow in rawRows) {
        if (rawRow is List) {
          rows.add(rawRow.map((value) => value?.toString() ?? '').toList());
        }
      }
    }
    return StatementFilePayload(
      fileName: raw['fileName']?.toString() ?? 'statement',
      mimeType: raw['mimeType']?.toString() ?? 'application/octet-stream',
      rows: rows,
    );
  }
}

class ParsedStatementRow {
  ParsedStatementRow({
    required this.source,
    required this.date,
    required this.direction,
    required this.amount,
    required this.transactionType,
    required this.counterparty,
    required this.description,
    required this.paymentMethod,
    required this.status,
    required this.externalId,
    required this.merchantOrderId,
    required this.note,
    required this.originalCategory,
    required this.suggestedCategoryId,
    required this.isRefund,
    required this.excludeFromAnalytics,
    required this.validationMessage,
    this.selected = true,
    this.excludeFromImport = false,
    this.categoryOverrideId,
    Set<String>? additionalTags,
  }) : additionalTags = additionalTags ?? <String>{};

  final StatementSource source;
  final DateTime? date;
  final StatementDirection direction;
  final int amount;
  final String transactionType;
  final String counterparty;
  final String description;
  final String paymentMethod;
  final String status;
  final String externalId;
  final String merchantOrderId;
  final String note;
  final String originalCategory;
  final String suggestedCategoryId;
  final bool isRefund;
  final bool excludeFromAnalytics;
  final String? validationMessage;
  bool selected;
  bool excludeFromImport;
  String? categoryOverrideId;
  final Set<String> additionalTags;

  String get effectiveCategoryId => categoryOverrideId ?? suggestedCategoryId;

  bool get valid => date != null && amount > 0 && validationMessage == null;

  bool get neutral => direction == StatementDirection.neutral;

  String get title {
    if (counterparty.trim().isNotEmpty && counterparty.trim() != '/') {
      return counterparty.trim();
    }
    if (description.trim().isNotEmpty && description.trim() != '/') {
      return description.trim();
    }
    return transactionType.trim().isEmpty ? '导入流水' : transactionType.trim();
  }

  String get displayDescription {
    final parts = <String>[];
    if (transactionType.trim().isNotEmpty) parts.add(transactionType.trim());
    if (description.trim().isNotEmpty && description.trim() != '/') {
      parts.add(description.trim());
    }
    if (parts.isEmpty) return title;
    return parts.join(' · ');
  }

  String fingerprint({required String walletId}) {
    if (externalId.trim().isNotEmpty && externalId.trim() != '/') {
      return '${source.storageValue}|${externalId.trim()}';
    }
    final normalizedDescription = displayDescription
        .toLowerCase()
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll('|', '');
    return '${source.storageValue}|$walletId|${date?.toIso8601String()}|'
        '${direction.name}|$amount|$normalizedDescription';
  }
}

class StatementParseResult {
  const StatementParseResult({
    required this.source,
    required this.fileName,
    required this.rows,
    required this.headerRowIndex,
    required this.summary,
  });

  final StatementSource source;
  final String fileName;
  final List<ParsedStatementRow> rows;
  final int headerRowIndex;
  final Map<String, String> summary;

  int get validCount => rows.where((row) => row.valid).length;
  int get expenseCount => rows
      .where((row) => row.valid && row.direction == StatementDirection.expense)
      .length;
  int get incomeCount => rows
      .where((row) => row.valid && row.direction == StatementDirection.income)
      .length;
  int get neutralCount => rows
      .where((row) => row.valid && row.direction == StatementDirection.neutral)
      .length;
  int get refundCount => rows.where((row) => row.valid && row.isRefund).length;

  int get neutralCountExcludingRefunds => rows
      .where((row) =>
          row.valid &&
          row.direction == StatementDirection.neutral &&
          !row.isRefund)
      .length;

  int get refundsWithoutOrderId => rows
      .where((row) =>
          row.valid &&
          row.isRefund &&
          row.externalId.trim().isEmpty &&
          row.merchantOrderId.trim().isEmpty)
      .length;

  int get selectedCount =>
      rows.where((row) => row.valid && row.selected).length;

  int get expenseAmount => rows
      .where((row) =>
          row.valid &&
          row.direction == StatementDirection.expense &&
          !row.excludeFromAnalytics)
      .fold<int>(0, (sum, row) => sum + row.amount);

  int get incomeAmount => rows
      .where((row) =>
          row.valid &&
          row.direction == StatementDirection.income &&
          !row.isRefund &&
          !row.excludeFromAnalytics)
      .fold<int>(0, (sum, row) => sum + row.amount);

  int get refundAmount => rows
      .where((row) => row.valid && row.isRefund && !row.excludeFromAnalytics)
      .fold<int>(0, (sum, row) => sum + row.amount);
}

class StatementImportOptions {
  const StatementImportOptions({
    required this.walletId,
    required this.tags,
    required this.addPlatformTag,
    required this.addOriginalCategoryTag,
    required this.addPaymentMethodTag,
    required this.autoCategorize,
    required this.defaultExpenseCategoryId,
    required this.defaultIncomeCategoryId,
    required this.includeNeutral,
    required this.affectsBalance,
    required this.duplicatePolicy,
    required this.batchNote,
  });

  final String walletId;
  final List<String> tags;
  final bool addPlatformTag;
  final bool addOriginalCategoryTag;
  final bool addPaymentMethodTag;
  final bool autoCategorize;
  final String defaultExpenseCategoryId;
  final String defaultIncomeCategoryId;
  final bool includeNeutral;
  final bool affectsBalance;
  final DuplicatePolicy duplicatePolicy;
  final String batchNote;
}

class StatementImportPreview {
  const StatementImportPreview({
    required this.entries,
    required this.duplicateCount,
    required this.invalidCount,
    required this.excludedNeutralCount,
  });

  final List<LedgerEntry> entries;
  final int duplicateCount;
  final int invalidCount;
  final int excludedNeutralCount;
}
