import 'dart:math';

import '../models/entities.dart';

/// Canonical period totals used by the home summaries, analytics, reports and
/// audit tests. Platform refunds are recoveries, not ordinary income.
class FinancialPeriodTotals {
  const FinancialPeriodTotals({
    required this.grossExpense,
    required this.ordinaryIncome,
    required this.expenseReimbursement,
    required this.cashReimbursement,
    required this.platformRefund,
    required this.pendingReimbursement,
  });

  final int grossExpense;
  final int ordinaryIncome;
  final int expenseReimbursement;

  /// Reimbursement events whose money arrived inside this period.
  /// This can differ from [expenseReimbursement] when an older expense is
  /// reimbursed later.
  final int cashReimbursement;
  final int platformRefund;
  final int pendingReimbursement;

  int get totalRecovery => expenseReimbursement + platformRefund;

  int get recoveryOverflow => max(0, totalRecovery - grossExpense);

  bool get hasIncomeBase => ordinaryIncome > 0;

  /// Expense burden after recoveries, floored at zero for expense reporting.
  int get netExpense => max(0, grossExpense - totalRecovery);

  /// Actual period cash movement. Unlike [netExpense], this preserves an
  /// excess refund from a prior-period purchase as a positive cash inflow.
  int get cashFlow =>
      ordinaryIncome + cashReimbursement + platformRefund - grossExpense;

  double get savingsRate => FinancialCalculations.savingsRate(
        income: ordinaryIncome,
        cashFlow: cashFlow,
      );
}

class BudgetPace {
  const BudgetPace({
    required this.totalDays,
    required this.elapsedDays,
    required this.elapsedRatio,
    required this.forecast,
    this.method = '线性日均',
  });

  final int totalDays;
  final int elapsedDays;
  final double elapsedRatio;
  final int forecast;
  final String method;

  BudgetPace copyWith({String? method, int? forecast}) => BudgetPace(
        totalDays: totalDays,
        elapsedDays: elapsedDays,
        elapsedRatio: elapsedRatio,
        forecast: forecast ?? this.forecast,
        method: method ?? this.method,
      );
}

class FinancialHealthResult {
  const FinancialHealthResult({
    required this.total,
    required this.cashFlowScore,
    required this.stabilityScore,
    required this.budgetScore,
  });

  final int total;
  final int cashFlowScore;
  final int stabilityScore;
  final int budgetScore;
}

abstract final class FinancialCalculations {
  static FinancialPeriodTotals periodTotals(
    Iterable<LedgerEntry> entries, {
    bool ignoreExcluded = true,
    Iterable<ReimbursementEvent>? reimbursementEvents,
    Iterable<ReimbursementEvent>? cashReimbursementEvents,
  }) {
    final scopedEntries = entries.toList(growable: false);
    final eligibleIds = scopedEntries
        .where((entry) => !(ignoreExcluded && entry.excludeFromAnalytics))
        .map((entry) => entry.id)
        .toSet();
    final events = reimbursementEvents?.where(
          (event) => eligibleIds.contains(event.expenseEntryId),
        ) ??
        const <ReimbursementEvent>[];
    final eventAmounts = <String, int>{};
    for (final event in events) {
      eventAmounts[event.expenseEntryId] =
          (eventAmounts[event.expenseEntryId] ?? 0) + event.amount;
    }
    // Cash arrival is date-scoped by the caller and may point to an expense
    // from an earlier period, so do not require that original entry to be in
    // the current period.
    final cashEvents = cashReimbursementEvents ?? const <ReimbursementEvent>[];
    final cashReimbursement = cashEvents.fold<int>(
      0,
      (sum, event) => sum + event.amount,
    );
    var grossExpense = 0;
    var ordinaryIncome = 0;
    var expenseReimbursement = 0;
    var platformRefund = 0;
    var pendingReimbursement = 0;

    for (final entry in scopedEntries) {
      if (ignoreExcluded && entry.excludeFromAnalytics) continue;
      if (entry.type == EntryType.expense) {
        grossExpense += entry.amount;
        final eventAmount = reimbursementEvents == null
            ? entry.reimbursedAmount
            : (eventAmounts[entry.id] ?? 0);
        expenseReimbursement += eventAmount;
        pendingReimbursement += max(
          0,
          entry.reimbursementExpected - eventAmount,
        );
      } else if (entry.isRefund) {
        platformRefund += entry.amount;
      } else {
        ordinaryIncome += entry.amount;
      }
    }

    return FinancialPeriodTotals(
      grossExpense: grossExpense,
      ordinaryIncome: ordinaryIncome,
      expenseReimbursement: expenseReimbursement,
      cashReimbursement: reimbursementEvents == null
          ? expenseReimbursement
          : cashReimbursement,
      platformRefund: platformRefund,
      pendingReimbursement: pendingReimbursement,
    );
  }

  static double savingsRate({
    required int income,
    required int cashFlow,
  }) {
    if (income <= 0) {
      if (cashFlow > 0) return 1;
      if (cashFlow == 0) return 0;
      return 0;
    }
    return (cashFlow / income).clamp(-9.99, 1.0).toDouble();
  }

  static String savingsRateLabel({
    required int income,
    required double rate,
  }) {
    if (income <= 0) return '无收入基数';
    return '${(rate * 100).toStringAsFixed(1)}%';
  }

  static int calendarDays(DateTime start, DateTime end) {
    if (end.isBefore(start)) return 0;
    return DateTime(end.year, end.month, end.day)
            .difference(DateTime(start.year, start.month, start.day))
            .inDays +
        1;
  }

  static int median(Iterable<int> rawValues) {
    final values = rawValues.where((value) => value >= 0).toList()..sort();
    if (values.isEmpty) return 0;
    final middle = values.length ~/ 2;
    if (values.length.isOdd) return values[middle];
    return ((values[middle - 1] + values[middle]) / 2).round();
  }

  /// Population coefficient of variation. Daily series should include zero
  /// days when the metric is intended to describe spending concentration.
  static double coefficientOfVariation(Iterable<int> rawValues) {
    final values = rawValues.toList(growable: false);
    if (values.length < 2) return 0;
    final mean =
        values.fold<int>(0, (sum, value) => sum + value) / values.length;
    if (mean <= 0) return 0;
    var squared = 0.0;
    for (final value in values) {
      final delta = value - mean;
      squared += delta * delta;
    }
    return sqrt(squared / values.length) / mean;
  }

  static BudgetPace budgetPace({
    required int spent,
    required DateTime start,
    required DateTime end,
    required DateTime asOf,
  }) {
    final totalDays = max(1, calendarDays(start, end));
    if (asOf.isBefore(start)) {
      return BudgetPace(
        totalDays: totalDays,
        elapsedDays: 0,
        elapsedRatio: 0,
        forecast: spent,
      );
    }
    final effectiveDate = asOf.isAfter(end) ? end : asOf;
    final elapsedDays =
        calendarDays(start, effectiveDate).clamp(0, totalDays).toInt();
    final elapsedRatio = (elapsedDays / totalDays).clamp(0.0, 1.0).toDouble();
    final forecast = elapsedDays <= 0
        ? spent
        : elapsedDays >= totalDays
            ? spent
            : (spent / elapsedDays * totalDays).round();
    return BudgetPace(
      totalDays: totalDays,
      elapsedDays: elapsedDays,
      elapsedRatio: elapsedRatio,
      forecast: max(spent, forecast),
    );
  }

  /// Forecast the remaining days from recent spending and weekday patterns.
  /// It is intentionally a warning signal, not a promise of final spending.
  static BudgetPace budgetPaceFromDailySpending({
    required int spent,
    required DateTime start,
    required DateTime end,
    required DateTime asOf,
    required Map<DateTime, int> dailySpending,
  }) {
    final baseline = budgetPace(
      spent: spent,
      start: start,
      end: end,
      asOf: asOf,
    );
    if (baseline.elapsedDays <= 0 ||
        baseline.elapsedDays >= baseline.totalDays) {
      return baseline.copyWith(method: '已结束/尚未开始');
    }
    final effectiveDate = asOf.isAfter(end) ? end : asOf;
    final observed = <DateTime, int>{};
    for (var day = DateTime(start.year, start.month, start.day);
        !day.isAfter(effectiveDate);
        day = day.add(const Duration(days: 1))) {
      observed[day] = dailySpending[day] ?? 0;
    }
    final activeObservedDays =
        observed.values.where((value) => value > 0).length;
    if (observed.length < 7 || activeObservedDays < 7) {
      return baseline.copyWith(method: '数据不足，线性日均');
    }
    final recent = observed.entries.toList()
      ..sort((left, right) => left.key.compareTo(right.key));
    final recentValues = recent
        .skip(max(0, recent.length - 14))
        .map((item) => item.value)
        .toList(growable: false);
    final recentAverage =
        recentValues.fold<int>(0, (sum, value) => sum + value) /
            max(1, recentValues.length);
    final weekdayValues = <int, List<int>>{};
    for (final item in observed.entries) {
      (weekdayValues[item.key.weekday] ??= []).add(item.value);
    }
    final remainingDays = baseline.totalDays - baseline.elapsedDays;
    var projected = 0.0;
    for (var offset = 1; offset <= remainingDays; offset++) {
      final day = effectiveDate.add(Duration(days: offset));
      final values = weekdayValues[day.weekday];
      final weekdayAverage = values == null || values.isEmpty
          ? recentAverage
          : values.fold<int>(0, (sum, value) => sum + value) / values.length;
      projected += recentAverage * .6 + weekdayAverage * .4;
    }
    return BudgetPace(
      totalDays: baseline.totalDays,
      elapsedDays: baseline.elapsedDays,
      elapsedRatio: baseline.elapsedRatio,
      forecast: max(spent, spent + projected.round()),
      method: '近14天 + 星期分布',
    );
  }

  /// Explainable product heuristic, not financial advice or a credit score.
  /// The same formula is used by live analytics and frozen reports.
  static FinancialHealthResult health({
    required int income,
    required int cashFlow,
    required int netExpense,
    required int noSpendDays,
    required int calendarDays,
    required double dailyVolatility,
    required int riskyBudgetCount,
    required int stableBudgetCount,
  }) {
    final rate = savingsRate(income: income, cashFlow: cashFlow);
    final cashFlowScore = income > 0
        ? (55 + rate.clamp(-1.0, 1.0) * 45).round().clamp(0, 100).toInt()
        : cashFlow > 0
            ? 75
            : netExpense == 0
                ? 65
                : 30;

    final noSpendRatio = calendarDays <= 0 ? 0.0 : noSpendDays / calendarDays;
    final stabilityScore =
        (82 - min(62.0, dailyVolatility * 24) + min(18.0, noSpendRatio * 24))
            .round()
            .clamp(0, 100)
            .toInt();

    final budgetScore = riskyBudgetCount == 0 && stableBudgetCount == 0
        ? 70
        : (82 - riskyBudgetCount * 24 + min(18, stableBudgetCount * 6))
            .clamp(0, 100)
            .toInt();

    final total =
        (cashFlowScore * .55 + stabilityScore * .20 + budgetScore * .25)
            .round()
            .clamp(0, 100)
            .toInt();
    return FinancialHealthResult(
      total: total,
      cashFlowScore: cashFlowScore,
      stabilityScore: stabilityScore,
      budgetScore: budgetScore,
    );
  }
}
