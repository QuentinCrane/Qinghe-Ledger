import 'package:flutter_test/flutter_test.dart';
import 'package:qinghe_ledger/features/import/statement_models.dart';
import 'package:qinghe_ledger/features/import/statement_parser.dart';

void main() {
  group('WeChat statement parser', () {
    test('detects header, Excel serial date, refund and category', () {
      final result = StatementParser.parse(
        const StatementFilePayload(
          fileName: '微信支付账单流水文件.xlsx',
          mimeType:
              'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          rows: [
            ['微信支付账单明细'],
            [
              '交易时间',
              '交易类型',
              '交易对方',
              '商品',
              '收/支',
              '金额(元)',
              '支付方式',
              '当前状态',
              '交易单号',
              '商户单号',
              '备注',
            ],
            [
              '46200.5',
              '商户消费',
              '示例餐厅',
              '午餐',
              '支出',
              '¥23.50',
              '零钱',
              '支付成功',
              'WX-1',
              'M-1',
              '',
            ],
            [
              '46201',
              '转账-退款',
              '示例用户',
              '退款',
              '收入',
              '10.00',
              '零钱',
              '已全额退款',
              'WX-2',
              '',
              '',
            ],
          ],
        ),
      );

      expect(result.source, StatementSource.wechat);
      expect(result.headerRowIndex, 1);
      expect(result.rows, hasLength(2));
      expect(result.rows.first.amount, 2350);
      expect(result.rows.first.date, isNotNull);
      expect(result.rows.first.suggestedCategoryId, 'food');
      expect(result.rows.last.isRefund, isTrue);
      expect(result.rows.last.direction, StatementDirection.income);
    });

    test('keeps refunded original expense so paired refund nets to zero', () {
      final result = StatementParser.parse(
        const StatementFilePayload(
          fileName: '微信支付账单流水文件.xlsx',
          mimeType:
              'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          rows: [
            ['微信支付账单明细'],
            [
              '交易时间',
              '交易类型',
              '交易对方',
              '商品',
              '收/支',
              '金额(元)',
              '支付方式',
              '当前状态',
              '交易单号',
              '商户单号',
              '备注',
            ],
            [
              '2026-07-22 21:00:00',
              '转账',
              '示例用户',
              '转账备注',
              '支出',
              '2200.00',
              '银行卡',
              '对方已退还',
              'WX-ORIGINAL',
              'M-ORIGINAL',
              '',
            ],
            [
              '2026-07-23 09:00:00',
              '转账-退款',
              '/',
              '转账备注',
              '收入',
              '2200.00',
              '银行卡',
              '已全额退款',
              'WX-REFUND',
              '',
              '',
            ],
          ],
        ),
      );

      expect(result.rows.first.direction, StatementDirection.expense);
      expect(result.rows.first.isRefund, isFalse);
      expect(result.rows.first.excludeFromAnalytics, isFalse);
      expect(result.rows.last.direction, StatementDirection.income);
      expect(result.rows.last.isRefund, isTrue);
      expect(result.expenseAmount, 220000);
      expect(result.refundAmount, 220000);
    });

    test('does not infer refund only because product text contains the word', () {
      final result = StatementParser.parse(
        const StatementFilePayload(
          fileName: '微信支付账单流水文件.xlsx',
          mimeType:
              'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
          rows: [
            ['微信支付账单明细'],
            [
              '交易时间',
              '交易类型',
              '交易对方',
              '商品',
              '收/支',
              '金额(元)',
              '支付方式',
              '当前状态',
              '交易单号',
              '商户单号',
              '备注',
            ],
            [
              '2026-07-20 12:00:00',
              '商户消费',
              '示例商户',
              '退款保障服务',
              '支出',
              '9.90',
              '零钱',
              '支付成功',
              'WX-NORMAL',
              '',
              '',
            ],
          ],
        ),
      );

      expect(result.rows.single.isRefund, isFalse);
      expect(result.rows.single.direction, StatementDirection.expense);
    });
  });

  group('Alipay statement parser', () {
    test('cleans tabs, skips zero amount and recognizes neutral rows', () {
      final result = StatementParser.parse(
        const StatementFilePayload(
          fileName: '支付宝交易明细.csv',
          mimeType: 'text/csv',
          rows: [
            ['支付宝交易明细'],
            [
              '交易时间',
              '交易分类',
              '交易对方',
              '对方账号',
              '商品说明',
              '收/支',
              '金额',
              '收/付款方式',
              '交易状态',
              '交易订单号',
              '商家订单号',
              '备注',
            ],
            [
              '2026-07-01 12:30:00',
              '餐饮美食',
              '示例商户',
              '',
              '午餐',
              '支出',
              '18.80',
              '余额宝',
              '交易成功',
              'ALI-1\t',
              '',
              '',
            ],
            [
              '2026-07-02 08:00:00',
              '消费记账',
              '记账记录',
              '',
              '支付宝无实际扣款',
              '不计收支',
              '0.00',
              '',
              '交易成功',
              'ALI-2',
              '',
              '',
            ],
            [
              '2026-07-03 09:00:00',
              '转账',
              '本人账户',
              '',
              '余额互转',
              '不计收支',
              '100.00',
              '余额',
              '交易成功',
              'ALI-3',
              '',
              '',
            ],
          ],
        ),
      );

      expect(result.source, StatementSource.alipay);
      expect(result.rows.first.externalId, 'ALI-1');
      expect(result.rows.first.suggestedCategoryId, 'food');
      expect(result.rows[1].valid, isFalse);
      expect(result.rows[1].validationMessage, contains('金额'));
      expect(result.rows[2].direction, StatementDirection.neutral);
      expect(result.rows[2].excludeFromAnalytics, isTrue);
    });

    test('treats Alipay balance-fund yield as investment income', () {
      final result = StatementParser.parse(
        const StatementFilePayload(
          fileName: '支付宝交易明细.csv',
          mimeType: 'text/csv',
          rows: [
            ['支付宝交易明细'],
            [
              '交易时间',
              '交易分类',
              '交易对方',
              '对方账号',
              '商品说明',
              '收/支',
              '金额',
              '收/付款方式',
              '交易状态',
              '交易订单号',
              '商家订单号',
              '备注',
            ],
            [
              '2026-07-23 06:17:00',
              '投资理财',
              '余额宝',
              '',
              '余额宝-收益发放',
              '不计收支',
              '0.12',
              '余额宝',
              '交易成功',
              'ALI-YIELD',
              '',
              '',
            ],
          ],
        ),
      );

      final row = result.rows.single;
      expect(row.direction, StatementDirection.income);
      expect(row.isRefund, isFalse);
      expect(row.excludeFromAnalytics, isFalse);
      expect(row.suggestedCategoryId, 'investment');
    });

    test('keeps Alipay balance transfer neutral instead of expense', () {
      final result = StatementParser.parse(
        const StatementFilePayload(
          fileName: '支付宝交易明细.csv',
          mimeType: 'text/csv',
          rows: [
            ['支付宝交易明细'],
            [
              '交易时间',
              '交易分类',
              '交易对方',
              '对方账号',
              '商品说明',
              '收/支',
              '金额',
              '收/付款方式',
              '交易状态',
              '交易订单号',
              '商家订单号',
              '备注',
            ],
            [
              '2026-07-09 17:55:00',
              '投资理财',
              '余额宝',
              '',
              '转账收款到余额宝',
              '不计收支',
              '1500.00',
              '账户余额',
              '交易成功',
              'ALI-TRANSFER',
              '',
              '',
            ],
          ],
        ),
      );

      final row = result.rows.single;
      expect(row.direction, StatementDirection.neutral);
      expect(row.excludeFromAnalytics, isTrue);
      expect(row.suggestedCategoryId, 'fund_transfer');
    });

    test('explicit Alipay income always remains income', () {
      final result = StatementParser.parse(
        const StatementFilePayload(
          fileName: '支付宝交易明细.csv',
          mimeType: 'text/csv',
          rows: [
            ['支付宝交易明细'],
            ['交易时间', '交易分类', '交易对方', '商品说明', '收/支', '金额', '交易状态'],
            ['2026-07-01 12:30:00', '转账红包', '宁静的海', '转账', '收入', '1500', '交易成功'],
          ],
        ),
      );
      expect(result.rows.single.direction, StatementDirection.income);
      expect(result.rows.single.suggestedCategoryId, 'other_income');
    });

    test('expense text containing refund wording stays expense', () {
      final result = StatementParser.parse(
        const StatementFilePayload(
          fileName: '支付宝交易明细.csv',
          mimeType: 'text/csv',
          rows: [
            ['支付宝交易明细'],
            ['交易时间', '交易分类', '交易对方', '商品说明', '收/支', '金额', '交易状态'],
            ['2026-07-01 12:30:00', '购物', '示例商户', '退款保障服务', '支出', '9.90', '交易成功'],
          ],
        ),
      );
      expect(result.rows.single.direction, StatementDirection.expense);
      expect(result.rows.single.isRefund, isFalse);
    });

    test('treats Alipay neutral refund as refund income', () {
      final result = StatementParser.parse(
        const StatementFilePayload(
          fileName: '支付宝交易明细.csv',
          mimeType: 'text/csv',
          rows: [
            ['支付宝交易明细'],
            [
              '交易时间',
              '交易分类',
              '交易对方',
              '对方账号',
              '商品说明',
              '收/支',
              '金额',
              '收/付款方式',
              '交易状态',
              '交易订单号',
              '商家订单号',
              '备注',
            ],
            [
              '2026-07-03 09:00:00',
              '退款',
              '示例商户',
              '',
              '订单退款',
              '不计收支',
              '25.00',
              '余额宝',
              '退款成功',
              'ALI-REFUND',
              '',
              '',
            ],
          ],
        ),
      );

      expect(result.rows.single.valid, isTrue);
      expect(result.rows.single.direction, StatementDirection.income);
      expect(result.rows.single.isRefund, isTrue);
      expect(result.rows.single.excludeFromAnalytics, isFalse);
      expect(result.refundAmount, 2500);
      expect(result.incomeAmount, 0);
    });

    test('closed transaction is invalid', () {
      final result = StatementParser.parse(
        const StatementFilePayload(
          fileName: '支付宝.csv',
          mimeType: 'text/csv',
          rows: [
            ['交易时间', '交易分类', '交易对方', '收/支', '金额', '交易状态'],
            ['2026-07-01 12:30:00', '购物', '商户', '支出', '9.90', '交易关闭'],
          ],
        ),
        expectedSource: StatementSource.alipay,
      );
      expect(result.rows.single.valid, isFalse);
      expect(result.rows.single.validationMessage, contains('交易未成功'));
    });

    test('skips refund paired with a closed Alipay order by default', () {
      final result = StatementParser.parse(
        const StatementFilePayload(
          fileName: '支付宝.csv',
          mimeType: 'text/csv',
          rows: [
            [
              '交易时间',
              '交易分类',
              '交易对方',
              '商品说明',
              '收/支',
              '金额',
              '交易状态',
              '交易订单号',
              '商家订单号',
            ],
            [
              '2026-07-01 12:30:00',
              '购物',
              '示例商户',
              '同一订单',
              '支出',
              '9.90',
              '交易关闭',
              'ALI-CLOSED',
              'MERCHANT-1',
            ],
            [
              '2026-07-01 12:31:00',
              '退款',
              '示例商户',
              '同一订单',
              '不计收支',
              '9.90',
              '退款成功',
              'ALI-REFUND',
              'MERCHANT-1',
            ],
          ],
        ),
        expectedSource: StatementSource.alipay,
      );

      expect(result.rows.first.valid, isFalse);
      expect(result.rows.last.valid, isTrue);
      expect(result.rows.last.isRefund, isTrue);
      expect(result.rows.last.selected, isFalse);
      expect(result.rows.last.excludeFromImport, isTrue);
    });
  });
}
