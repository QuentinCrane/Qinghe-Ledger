import '../../models/entities.dart';
import 'statement_models.dart';

abstract final class StatementImportService {
  static StatementImportPreview buildPreview({
    required StatementParseResult parsed,
    required StatementImportOptions options,
    required String batchId,
    required Set<String> existingImportKeys,
  }) {
    final entries = <LedgerEntry>[];
    var duplicateCount = 0;
    var invalidCount = 0;
    var excludedNeutralCount = 0;
    final localKeys = <String>{...existingImportKeys};

    for (final row in parsed.rows) {
      if (!row.selected) continue;
      if (row.excludeFromImport) {
        invalidCount++;
        continue;
      }
      if (!row.valid) {
        invalidCount++;
        continue;
      }
      if (row.neutral && !options.includeNeutral) {
        excludedNeutralCount++;
        continue;
      }

      final type = row.direction == StatementDirection.expense
          ? EntryType.expense
          : row.direction == StatementDirection.income
              ? EntryType.income
              : EntryType.expense;
      final defaultCategory = type == EntryType.income
          ? options.defaultIncomeCategoryId
          : options.defaultExpenseCategoryId;
      final categoryId =
          options.autoCategorize ? row.effectiveCategoryId : defaultCategory;
      final tags = <String>{
        ...options.tags.map((tag) => tag.trim()),
        ...row.additionalTags.map((tag) => tag.trim()),
        if (options.addPlatformTag) parsed.source.label,
        if (options.addOriginalCategoryTag &&
            row.originalCategory.trim().isNotEmpty)
          '原分类:${row.originalCategory.trim()}',
        if (options.addPaymentMethodTag && row.paymentMethod.trim().isNotEmpty)
          '支付方式:${row.paymentMethod.trim()}',
        if (row.isRefund) '退款',
        if (row.neutral) '不计收支',
      }..removeWhere((tag) => tag.isEmpty);
      final displayName =
          row.counterparty.trim().isNotEmpty && row.counterparty.trim() != '/'
              ? row.counterparty.trim()
              : row.title;
      final entry = LedgerEntry(
        id: newId(),
        walletId: options.walletId,
        amount: row.amount,
        description: displayName,
        date: row.date!,
        createdAt: DateTime.now(),
        type: type,
        categoryId: categoryId,
        tags: tags.toList(growable: false),
        source: parsed.source.storageValue,
        externalId:
            row.externalId.trim().isEmpty ? null : row.externalId.trim(),
        merchantOrderId: row.merchantOrderId.trim().isEmpty
            ? null
            : row.merchantOrderId.trim(),
        counterparty:
            row.counterparty.trim().isEmpty ? null : row.counterparty.trim(),
        originalCategory: row.originalCategory.trim().isEmpty
            ? null
            : row.originalCategory.trim(),
        paymentMethod:
            row.paymentMethod.trim().isEmpty ? null : row.paymentMethod.trim(),
        transactionStatus: row.status.trim().isEmpty ? null : row.status.trim(),
        rawNote: _rawNote(row),
        importBatchId: batchId,
        affectsBalance: options.affectsBalance && !row.neutral,
        excludeFromAnalytics: row.excludeFromAnalytics,
        isRefund: row.isRefund,
      );
      final key = importKey(entry);
      if (options.duplicatePolicy == DuplicatePolicy.skip &&
          localKeys.contains(key)) {
        duplicateCount++;
        continue;
      }
      localKeys.add(key);
      entries.add(entry);
    }

    return StatementImportPreview(
      entries: entries,
      duplicateCount: duplicateCount,
      invalidCount: invalidCount,
      excludedNeutralCount: excludedNeutralCount,
    );
  }

  static String importKey(LedgerEntry entry) {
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

  static String? _rawNote(ParsedStatementRow row) {
    final parts = <String>[];
    final description = row.description.trim();
    final note = row.note.trim();
    if (description.isNotEmpty &&
        description != '/' &&
        description != row.counterparty.trim()) {
      parts.add('原商品:$description');
    }
    if (note.isNotEmpty && note != '/') parts.add('原备注:$note');
    final transactionId = row.externalId.trim();
    if (transactionId.isNotEmpty && transactionId != '/') {
      parts.add('交易单号:$transactionId');
    }
    final merchantOrderId = row.merchantOrderId.trim();
    if (merchantOrderId.isNotEmpty && merchantOrderId != '/') {
      parts.add('商户单号:$merchantOrderId');
    }
    return parts.isEmpty ? null : parts.join(' · ');
  }
}
