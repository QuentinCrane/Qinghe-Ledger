import 'package:flutter_test/flutter_test.dart';
import 'package:qinghe_ledger/models/entities.dart';

void main() {
  setUp(() {
    setMoneyMask(false);
    setMoneyCurrency('CNY');
  });
  group('money helpers', () {
    test('yuan input is stored as integer cents', () {
      expect(moneyFromYuan('12.34'), 1234);
      expect(moneyFromYuan('1,234.56'), 123456);
      expect(moneyText(1234), '¥12.34');
    });

    test('schema v2 integer remains cents', () {
      expect(moneyFromStoredValue(1234), 1234);
    });

    test('legacy double is interpreted as yuan', () {
      expect(moneyFromStoredValue(12.34), 1234);
    });

    test('currency preference changes symbol without converting stored cents', () {
      setMoneyCurrency('GBP');
      expect(moneyText(1234), '£12.34');
      setMoneyCurrency('USD');
      expect(moneyText(1234), r'$12.34');
    });
  });

  test('reimbursement lowers budget impact', () {
    final entry = LedgerEntry(
      id: 'entry',
      walletId: 'wallet',
      amount: 10000,
      description: '差旅',
      date: DateTime(2026, 7, 1),
      createdAt: DateTime(2026, 7, 1),
      type: EntryType.expense,
      categoryId: 'transport',
      reimbursementExpected: 8000,
      reimbursedAmount: 3000,
      reimbursementStatus: ReimbursementStatus.partial,
    );

    expect(entry.budgetImpact, 7000);
    expect(entry.reimbursementRemaining, 5000);
  });

  test('nullable values do not decode literal null strings', () {
    final goal = Goal.fromJson({
      'id': 'goal',
      'name': '电脑',
      'target_amount': 100000,
      'current_amount': 0,
      'deadline': null,
    });

    expect(goal.deadline, isNull);
    expect(nullableStoredString(null), isNull);
    expect(nullableStoredString('null'), isNull);
  });

  test('legacy monthly budget infers range from created date', () {
    final budget = Budget.fromJson({
      'id': 'legacy-budget',
      'name': '旧月预算',
      'total_amount': 3000.0,
      'period': 'monthly',
      'created_at': '2025-12-15T08:00:00.000Z',
    });

    expect(budget.start.year, 2025);
    expect(budget.start.month, 12);
    expect(budget.start.day, 1);
    expect(budget.end.year, 2025);
    expect(budget.end.month, 12);
    expect(budget.end.day, 31);
  });



  test('budget template and settlement round trip preserve cents', () {
    final template = BudgetTemplate(
      id: 'template-1',
      name: '基础模板',
      totalAmount: 300000,
      createdAt: DateTime(2026, 7, 1),
      items: const [
        BudgetTemplateItem(
          name: '餐饮',
          amount: 120000,
          categoryId: 'food',
          icon: 'restaurant',
          color: 0xFFFFA86B,
        ),
      ],
    );
    final restoredTemplate = BudgetTemplate.fromJson(template.toJson());
    expect(restoredTemplate.totalAmount, 300000);
    expect(restoredTemplate.items.single.amount, 120000);

    final settlement = BudgetSettlement(
      id: 'settlement-1',
      budgetId: 'budget-1',
      budgetName: '七月预算',
      start: DateTime(2026, 7, 1),
      end: DateTime(2026, 7, 31),
      settledAt: DateTime(2026, 8, 1),
      totalAmount: 300000,
      grossExpense: 240000,
      reimbursedAmount: 20000,
      netSpent: 220000,
      transactionCount: 20,
      categoryTotals: const {'food': 100000, 'transport': 30000},
      note: '总体可控',
    );
    final restoredSettlement =
        BudgetSettlement.fromJson(settlement.toJson());
    expect(restoredSettlement.netSpent, 220000);
    expect(restoredSettlement.categoryTotals['food'], 100000);
    expect(restoredSettlement.remaining, 80000);
  });

  test('report snapshot keeps gross, reimbursement, net and categories', () {
    final report = ReportSnapshot(
      id: 'report-1',
      title: '七月报告',
      start: DateTime(2026, 7, 1),
      end: DateTime(2026, 7, 31),
      generatedAt: DateTime(2026, 8, 1),
      totalExpense: 100000,
      totalIncome: 200000,
      reimbursedAmount: 30000,
      netExpense: 70000,
      cashFlow: 130000,
      savingsRate: .65,
      transactionCount: 12,
      healthScore: 88,
      categoryTotals: const {'food': 50000},
    );
    final restored = ReportSnapshot.fromJson(report.toJson());
    expect(restored.totalExpense, 100000);
    expect(restored.reimbursedAmount, 30000);
    expect(restored.netExpense, 70000);
    expect(restored.cashFlow, 130000);
    expect(restored.savingsRate, closeTo(.65, .0001));
    expect(restored.categoryTotals['food'], 50000);
  });

  test('wallet icon survives JSON round trip and legacy type gets fallback', () {
    final wallet = Wallet(
      id: 'wallet-icon',
      name: '旅行钱包',
      type: WalletType.savings,
      balance: 12000,
      color: 0xFF58B89A,
      icon: 'airplane_tilt',
    );
    final restored = Wallet.fromJson(wallet.toJson());
    expect(restored.icon, 'airplane_tilt');

    final legacy = Wallet.fromJson({
      'id': 'legacy-credit',
      'name': '信用卡',
      'type': 'credit',
      'balance': 0,
      'color': 0xFF58B89A,
    });
    expect(legacy.icon, 'credit_card');
  });

}
