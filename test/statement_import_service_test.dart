import 'package:flutter_test/flutter_test.dart';
import 'package:qinghe_ledger/features/import/statement_import_service.dart';
import 'package:qinghe_ledger/features/import/statement_models.dart';

void main() {
  ParsedStatementRow row({
    String externalId = 'ORDER-1',
    StatementDirection direction = StatementDirection.expense,
    bool neutral = false,
    DateTime? date,
  }) {
    return ParsedStatementRow(
      source: StatementSource.alipay,
      date: date ?? DateTime(2026, 7, 1, 12),
      direction: neutral ? StatementDirection.neutral : direction,
      amount: 1880,
      transactionType: '餐饮美食',
      counterparty: '示例商户',
      description: '午餐',
      paymentMethod: '余额宝',
      status: '交易成功',
      externalId: externalId,
      merchantOrderId: '',
      note: '',
      originalCategory: '餐饮美食',
      suggestedCategoryId: neutral ? 'fund_transfer' : 'food',
      isRefund: false,
      excludeFromAnalytics: neutral,
      validationMessage: null,
      additionalTags: {'工作日'},
    );
  }

  StatementImportOptions options({
    bool includeNeutral = false,
    bool affectsBalance = false,
    DuplicatePolicy duplicatePolicy = DuplicatePolicy.skip,
    DateTime? startDate,
    DateTime? endDate,
  }) {
    return StatementImportOptions(
      walletId: 'wallet-1',
      tags: const ['2026 对账'],
      addPlatformTag: true,
      addOriginalCategoryTag: true,
      addPaymentMethodTag: true,
      autoCategorize: true,
      defaultExpenseCategoryId: 'other',
      defaultIncomeCategoryId: 'other_income',
      includeNeutral: includeNeutral,
      affectsBalance: affectsBalance,
      duplicatePolicy: duplicatePolicy,
      batchNote: '测试批次',
      startDate: startDate,
      endDate: endDate,
    );
  }

  test('builds imported entry with platform and user-selected tags', () {
    final parsed = StatementParseResult(
      source: StatementSource.alipay,
      fileName: '支付宝.csv',
      rows: [row()],
      headerRowIndex: 1,
      summary: const {},
    );
    final preview = StatementImportService.buildPreview(
      parsed: parsed,
      options: options(),
      batchId: 'batch-1',
      existingImportKeys: const {},
    );

    expect(preview.entries, hasLength(1));
    final entry = preview.entries.single;
    expect(entry.categoryId, 'food');
    expect(entry.source, 'alipay');
    expect(entry.affectsBalance, isFalse);
    expect(entry.tags, containsAll([
      '2026 对账',
      '工作日',
      '支付宝',
      '原分类:餐饮美食',
      '支付方式:余额宝',
    ]));
  });

  test('skips duplicate external id', () {
    final parsed = StatementParseResult(
      source: StatementSource.alipay,
      fileName: '支付宝.csv',
      rows: [row()],
      headerRowIndex: 1,
      summary: const {},
    );
    final preview = StatementImportService.buildPreview(
      parsed: parsed,
      options: options(),
      batchId: 'batch-1',
      existingImportKeys: const {'alipay|ORDER-1'},
    );
    expect(preview.entries, isEmpty);
    expect(preview.duplicateCount, 1);
  });

  test('neutral rows are opt-in and never affect balance or analytics', () {
    final parsed = StatementParseResult(
      source: StatementSource.alipay,
      fileName: '支付宝.csv',
      rows: [row(externalId: 'NEUTRAL-1', neutral: true)],
      headerRowIndex: 1,
      summary: const {},
    );

    final skipped = StatementImportService.buildPreview(
      parsed: parsed,
      options: options(),
      batchId: 'batch-1',
      existingImportKeys: const {},
    );
    expect(skipped.excludedNeutralCount, 1);

    final included = StatementImportService.buildPreview(
      parsed: parsed,
      options: options(includeNeutral: true, affectsBalance: true),
      batchId: 'batch-2',
      existingImportKeys: const {},
    );
    expect(included.entries, hasLength(1));
    expect(included.entries.single.affectsBalance, isFalse);
    expect(included.entries.single.excludeFromAnalytics, isTrue);
    expect(included.entries.single.tags, contains('不计收支'));
  });

  test('date range excludes rows outside the selected import window', () {
    final parsed = StatementParseResult(
      source: StatementSource.alipay,
      fileName: '支付宝.csv',
      rows: [
        row(externalId: 'JUNE-30', date: DateTime(2026, 6, 30, 23, 59)),
        row(externalId: 'JULY-01', date: DateTime(2026, 7, 1, 12)),
        row(externalId: 'JULY-02', date: DateTime(2026, 7, 2, 0, 1)),
      ],
      headerRowIndex: 1,
      summary: const {},
    );

    final preview = StatementImportService.buildPreview(
      parsed: parsed,
      options: options(
        startDate: DateTime(2026, 7, 1),
        endDate: DateTime(2026, 7, 1, 23, 59, 59, 999),
      ),
      batchId: 'batch-range',
      existingImportKeys: const {},
    );

    expect(preview.entries, hasLength(1));
    expect(preview.entries.single.externalId, 'JULY-01');
    expect(preview.excludedDateCount, 2);
  });

}
