import 'dart:math';

import '../../../core/accounting_period.dart';
import '../../../core/finance_calculations.dart';
import '../../../models/entities.dart';

enum AnalyticsPeriodKind { month, quarter, year }

enum InsightTone { positive, neutral, warning, danger }

class AnalyticsPeriod {
  const AnalyticsPeriod({
    required this.kind,
    required this.anchor,
    required this.start,
    required this.end,
    required this.label,
    this.customRange = false,
    this.useCustomAccountingCalendar = false,
    this.accountingCycleStartDay = 1,
    this.fiscalYearStartMonth = 1,
  });

  final AnalyticsPeriodKind kind;
  final DateTime anchor;
  final DateTime start;
  final DateTime end;
  final String label;
  final bool customRange;
  final bool useCustomAccountingCalendar;
  final int accountingCycleStartDay;
  final int fiscalYearStartMonth;

  factory AnalyticsPeriod.fromAnchor(
    AnalyticsPeriodKind kind,
    DateTime rawAnchor, {
    bool useCustomAccountingCalendar = false,
    int accountingCycleStartDay = 1,
    int fiscalYearStartMonth = 1,
  }) {
    final bounds = AccountingPeriodBounds.resolve(
      date: rawAnchor,
      unit: switch (kind) {
        AnalyticsPeriodKind.month => AccountingPeriodUnit.month,
        AnalyticsPeriodKind.quarter => AccountingPeriodUnit.quarter,
        AnalyticsPeriodKind.year => AccountingPeriodUnit.year,
      },
      useCustomCalendar: useCustomAccountingCalendar,
      cycleStartDay: accountingCycleStartDay,
      fiscalYearStartMonth: fiscalYearStartMonth,
    );
    return AnalyticsPeriod(
      kind: kind,
      anchor: bounds.anchor,
      start: bounds.start,
      end: bounds.end,
      label: bounds.label,
      customRange: false,
      useCustomAccountingCalendar: useCustomAccountingCalendar,
      accountingCycleStartDay: accountingCycleStartDay.clamp(1, 28).toInt(),
      fiscalYearStartMonth: fiscalYearStartMonth.clamp(1, 12).toInt(),
    );
  }

  factory AnalyticsPeriod.customRange(
    DateTime rawStart,
    DateTime rawEnd,
  ) {
    final start = DateTime(rawStart.year, rawStart.month, rawStart.day);
    final end = DateTime(
      rawEnd.year,
      rawEnd.month,
      rawEnd.day,
      23,
      59,
      59,
      999,
      999,
    );
    final days = end
            .difference(DateTime(start.year, start.month, start.day))
            .inDays +
        1;
    final bucketKind = days <= 45
        ? AnalyticsPeriodKind.month
        : days <= 140
            ? AnalyticsPeriodKind.quarter
            : AnalyticsPeriodKind.year;
    final label =
        '${start.year.toString().padLeft(4, '0')}.${start.month.toString().padLeft(2, '0')}.${start.day.toString().padLeft(2, '0')} — '
        '${rawEnd.year.toString().padLeft(4, '0')}.${rawEnd.month.toString().padLeft(2, '0')}.${rawEnd.day.toString().padLeft(2, '0')}';
    return AnalyticsPeriod(
      kind: bucketKind,
      anchor: start,
      start: start,
      end: end,
      label: label,
      customRange: true,
    );
  }

  AnalyticsPeriod shift(int amount) {
    if (customRange) {
      final spanDays = calendarDays;
      return AnalyticsPeriod.customRange(
        start.add(Duration(days: spanDays * amount)),
        DateTime(end.year, end.month, end.day).add(
          Duration(days: spanDays * amount),
        ),
      );
    }
    final monthDelta = switch (kind) {
      AnalyticsPeriodKind.month => amount,
      AnalyticsPeriodKind.quarter => amount * 3,
      AnalyticsPeriodKind.year => amount * 12,
    };
    final shiftedAnchor = DateTime(
      start.year,
      start.month + monthDelta,
      useCustomAccountingCalendar ? accountingCycleStartDay : 1,
    );
    return AnalyticsPeriod.fromAnchor(
      kind,
      shiftedAnchor,
      useCustomAccountingCalendar: useCustomAccountingCalendar,
      accountingCycleStartDay: accountingCycleStartDay,
      fiscalYearStartMonth: fiscalYearStartMonth,
    );
  }

  AnalyticsPeriod get previous => shift(-1);

  int get calendarDays =>
      DateTime(end.year, end.month, end.day)
          .difference(DateTime(start.year, start.month, start.day))
          .inDays +
      1;
}

class AmountComparison {
  const AmountComparison({required this.current, required this.previous});

  final int current;
  final int previous;

  int get difference => current - previous;

  double? get changeRate {
    if (previous == 0) return current == 0 ? 0 : null;
    return difference / previous;
  }
}

class RatioComparison {
  const RatioComparison({required this.current, required this.previous});

  final double current;
  final double previous;

  double get difference => current - previous;
}

class AnalyticsSeriesPoint {
  const AnalyticsSeriesPoint({
    required this.start,
    required this.end,
    required this.label,
    required this.expense,
    required this.income,
    required this.reimbursed,
    this.cashReimbursed,
  });

  final DateTime start;
  final DateTime end;
  final String label;
  final int expense;
  final int income;
  final int reimbursed;
  final int? cashReimbursed;

  int get netExpense => max(0, expense - reimbursed);

  int get cashFlow => income + (cashReimbursed ?? 0) - expense;
}

class CategoryAnalytics {
  const CategoryAnalytics({
    required this.categoryId,
    required this.name,
    required this.amount,
    required this.previousAmount,
    required this.count,
    required this.share,
    required this.average,
  });

  final String categoryId;
  final String name;
  final int amount;
  final int previousAmount;
  final int count;
  final double share;
  final int average;

  int get difference => amount - previousAmount;

  double? get changeRate {
    if (previousAmount == 0) return amount == 0 ? 0 : null;
    return difference / previousAmount;
  }
}

class WalletAnalytics {
  const WalletAnalytics({
    required this.walletId,
    required this.name,
    required this.color,
    required this.balance,
    required this.expense,
    required this.income,
    required this.reimbursed,
    required this.expenseShare,
  });

  final String walletId;
  final String name;
  final int color;
  final int balance;
  final int expense;
  final int income;
  final int reimbursed;
  final double expenseShare;

  int get netFlow => income + reimbursed - expense;
}

class BudgetAnalytics {
  const BudgetAnalytics({
    required this.budget,
    required this.spent,
    required this.allocated,
    required this.elapsedRatio,
    required this.forecast,
    this.forecastMethod = '线性日均',
  });

  final Budget budget;
  final int spent;
  final int allocated;
  final double elapsedRatio;
  final int forecast;
  final String forecastMethod;

  int get remaining => budget.totalAmount - spent;

  double get spentRatio =>
      budget.totalAmount <= 0 ? 0 : spent / budget.totalAmount;

  double get forecastRatio =>
      budget.totalAmount <= 0 ? 0 : forecast / budget.totalAmount;

  double get allocationRatio =>
      budget.totalAmount <= 0 ? 0 : allocated / budget.totalAmount;

  bool get isOverBudget => spent > budget.totalAmount;

  bool get isForecastOverBudget => forecast > budget.totalAmount;
}

class HeatmapDay {
  const HeatmapDay({
    required this.date,
    required this.expense,
    required this.income,
    required this.count,
  });

  final DateTime date;
  final int expense;
  final int income;
  final int count;
}

class WeekdayPace {
  const WeekdayPace({
    required this.label,
    required this.expense,
    required this.count,
  });

  final String label;
  final int expense;
  final int count;
}

class CashFlowEventMarker {
  const CashFlowEventMarker({
    required this.date,
    required this.label,
    required this.amount,
  });

  final DateTime date;
  final String label;
  final int amount;
}

class FinancialInsight {
  const FinancialInsight({
    required this.title,
    required this.detail,
    required this.tone,
    required this.code,
  });

  final String title;
  final String detail;
  final InsightTone tone;
  final String code;
}

class AnalyticsSnapshot {
  const AnalyticsSnapshot({
    required this.period,
    required this.previousPeriod,
    required this.expense,
    required this.netExpense,
    required this.income,
    required this.reimbursed,
    required this.pendingReimbursement,
    required this.cashFlow,
    required this.savingsRate,
    this.savingsRateDefined = true,
    required this.transactionCount,
    required this.expenseCount,
    required this.averageExpense,
    required this.medianExpense,
    required this.averageDailyExpense,
    required this.noSpendDays,
    required this.expenseVolatility,
    required this.healthScore,
    required this.largestExpense,
    required this.highestSpendDay,
    required this.expenseComparison,
    required this.netExpenseComparison,
    required this.incomeComparison,
    required this.cashFlowComparison,
    required this.savingsRateComparison,
    required this.series,
    required this.categories,
    required this.wallets,
    required this.budgets,
    required this.heatmap,
    required this.insights,
  });

  final AnalyticsPeriod period;
  final AnalyticsPeriod previousPeriod;
  final int expense;
  final int netExpense;
  final int income;
  final int reimbursed;
  final int pendingReimbursement;
  final int cashFlow;
  final double savingsRate;
  final bool savingsRateDefined;
  String get savingsRateDisplay => savingsRateDefined
      ? '${(savingsRate * 100).toStringAsFixed(1)}%'
      : '无收入基数';
  final int transactionCount;
  final int expenseCount;
  final int averageExpense;
  final int medianExpense;
  final int averageDailyExpense;
  final int noSpendDays;
  final double expenseVolatility;
  final int healthScore;
  final LedgerEntry? largestExpense;
  final HeatmapDay? highestSpendDay;
  final AmountComparison expenseComparison;
  final AmountComparison netExpenseComparison;
  final AmountComparison incomeComparison;
  final AmountComparison cashFlowComparison;
  final RatioComparison savingsRateComparison;
  final List<AnalyticsSeriesPoint> series;
  final List<CategoryAnalytics> categories;
  final List<WalletAnalytics> wallets;
  final List<BudgetAnalytics> budgets;
  final List<HeatmapDay> heatmap;
  final List<FinancialInsight> insights;

  int get balanceAfterPeriod => cashFlow;

  CategoryAnalytics? get topCategory =>
      categories.isEmpty ? null : categories.first;

  BudgetAnalytics? get highestRiskBudget {
    if (budgets.isEmpty) return null;
    final sorted = [
      ...budgets
    ]..sort((left, right) => right.forecastRatio.compareTo(left.forecastRatio));
    return sorted.first;
  }


  List<WeekdayPace> get weekdayPace {
    const labels = <String>['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    final expenseByWeekday = List<int>.filled(7, 0);
    final countByWeekday = List<int>.filled(7, 0);
    for (final day in heatmap) {
      final index = day.date.weekday - 1;
      expenseByWeekday[index] += day.expense;
      countByWeekday[index] += day.count;
    }
    return List<WeekdayPace>.generate(
      7,
      (index) => WeekdayPace(
        label: labels[index],
        expense: expenseByWeekday[index],
        count: countByWeekday[index],
      ),
      growable: false,
    );
  }

  List<CashFlowEventMarker> get cashFlowEvents {
    if (series.isEmpty) return const <CashFlowEventMarker>[];
    final events = series
        .where((point) => point.cashFlow != 0)
        .map(
          (point) => CashFlowEventMarker(
            date: point.start,
            label: point.label,
            amount: point.cashFlow,
          ),
        );
    return events.take(3).toList(growable: false);
  }

  /// Compatibility view used by older tests and trend widgets.
  /// The current period already contains the canonical bucketed trend series.
  List<AnalyticsSeriesPoint> get rollingTrend => series;
}

class AnalyticsEngine {
  const AnalyticsEngine._();

  static AnalyticsSnapshot build({
    required AnalyticsPeriod period,
    required List<LedgerEntry> entries,
    required List<Category> categories,
    required List<Wallet> wallets,
    required List<Budget> budgets,
    required List<BudgetItem> budgetItems,
    List<ReimbursementEvent> reimbursementEvents = const [],
    DateTime? now,
  }) {
    final currentEntries = _entriesIn(entries, period.start, period.end);
    final previousPeriod = period.previous;
    final previousEntries =
        _entriesIn(entries, previousPeriod.start, previousPeriod.end);

    final currentTotals = _totals(
      currentEntries,
      allReimbursementEvents: reimbursementEvents,
      cashReimbursementEvents: _eventsIn(
        reimbursementEvents,
        period.start,
        period.end,
      ),
    );
    final previousTotals = _totals(
      previousEntries,
      allReimbursementEvents: reimbursementEvents,
      cashReimbursementEvents: _eventsIn(
        reimbursementEvents,
        previousPeriod.start,
        previousPeriod.end,
      ),
    );

    final categoryName = <String, String>{
      for (final category in categories) category.id: category.name,
    };

    final categoryBasis = currentEntries
        .where((entry) => entry.type == EntryType.expense)
        .fold<int>(0, (sum, entry) => sum + entry.budgetImpact);
    final categoryRows = _categoryRows(
      currentEntries: currentEntries,
      previousEntries: previousEntries,
      categoryName: categoryName,
      totalExpense: categoryBasis,
    );

    final walletRows = _walletRows(
      currentEntries: currentEntries,
      wallets: wallets,
      totalExpense: currentTotals.expense,
    );

    final effectiveNow = now ?? DateTime.now();
    final budgetRows = _budgetRows(
      period: period,
      entries: entries,
      budgets: budgets,
      budgetItems: budgetItems,
      now: effectiveNow,
    );

    final series = _seriesFor(period, currentEntries, reimbursementEvents);
    final heatmap = _heatmapFor(period, currentEntries);
    final expenseAmounts = currentEntries
        .where((entry) => entry.type == EntryType.expense)
        .map((entry) => entry.amount)
        .toList()
      ..sort();

    final activeDays = heatmap.where((day) => day.expense > 0).length;
    final averageDailyExpense = period.calendarDays == 0
        ? 0
        : (currentTotals.netExpense / period.calendarDays).round();
    final noSpendDays = max(0, period.calendarDays - activeDays);
    final averageExpense = expenseAmounts.isEmpty
        ? 0
        : (expenseAmounts.fold<int>(0, (sum, value) => sum + value) /
                expenseAmounts.length)
            .round();
    final medianExpense = _median(expenseAmounts);
    final volatility = _coefficientOfVariation(
      heatmap.map((day) => day.expense).toList(),
    );
    final largestExpense = _largestExpense(currentEntries);
    final highestSpendDay = heatmap.isEmpty
        ? null
        : heatmap.reduce(
            (left, right) => left.expense >= right.expense ? left : right,
          );

    final savingsRate = _savingsRate(
      currentTotals.income,
      currentTotals.cashFlow,
    );
    final previousSavingsRate = _savingsRate(
      previousTotals.income,
      previousTotals.cashFlow,
    );

    final riskyBudgets = budgetRows
        .where((row) => row.isForecastOverBudget || row.isOverBudget)
        .length;
    final stableBudgets = budgetRows
        .where((row) => !row.isForecastOverBudget && !row.isOverBudget)
        .length;
    final healthScore = FinancialCalculations.health(
      income: currentTotals.income,
      cashFlow: currentTotals.cashFlow,
      netExpense: currentTotals.netExpense,
      noSpendDays: noSpendDays,
      calendarDays: period.calendarDays,
      dailyVolatility: volatility,
      riskyBudgetCount: riskyBudgets,
      stableBudgetCount: stableBudgets,
    ).total;

    final expenseComparison = AmountComparison(
      current: currentTotals.expense,
      previous: previousTotals.expense,
    );
    final netExpenseComparison = AmountComparison(
      current: currentTotals.netExpense,
      previous: previousTotals.netExpense,
    );
    final incomeComparison = AmountComparison(
      current: currentTotals.income,
      previous: previousTotals.income,
    );
    final cashFlowComparison = AmountComparison(
      current: currentTotals.cashFlow,
      previous: previousTotals.cashFlow,
    );

    final insights = _insights(
      period: period,
      totals: currentTotals,
      previousTotals: previousTotals,
      categoryRows: categoryRows,
      budgetRows: budgetRows,
      noSpendDays: noSpendDays,
      volatility: volatility,
      highestSpendDay: highestSpendDay,
      largestExpense: largestExpense,
      savingsRate: savingsRate,
    );

    return AnalyticsSnapshot(
      period: period,
      previousPeriod: previousPeriod,
      expense: currentTotals.expense,
      netExpense: currentTotals.netExpense,
      income: currentTotals.income,
      reimbursed: currentTotals.reimbursed,
      pendingReimbursement: currentTotals.pendingReimbursement,
      cashFlow: currentTotals.cashFlow,
      savingsRate: savingsRate,
      savingsRateDefined: currentTotals.income > 0,
      transactionCount: currentEntries.length,
      expenseCount: expenseAmounts.length,
      averageExpense: averageExpense,
      medianExpense: medianExpense,
      averageDailyExpense: averageDailyExpense,
      noSpendDays: noSpendDays,
      expenseVolatility: volatility,
      healthScore: healthScore,
      largestExpense: largestExpense,
      highestSpendDay: highestSpendDay,
      expenseComparison: expenseComparison,
      netExpenseComparison: netExpenseComparison,
      incomeComparison: incomeComparison,
      cashFlowComparison: cashFlowComparison,
      savingsRateComparison: RatioComparison(
        current: savingsRate,
        previous: previousSavingsRate,
      ),
      series: series,
      categories: categoryRows,
      wallets: walletRows,
      budgets: budgetRows,
      heatmap: heatmap,
      insights: insights,
    );
  }

  static List<LedgerEntry> _entriesIn(
    List<LedgerEntry> entries,
    DateTime start,
    DateTime end,
  ) {
    return entries
        .where((entry) =>
            !entry.excludeFromAnalytics &&
            !entry.date.isBefore(start) &&
            !entry.date.isAfter(end))
        .toList(growable: false);
  }

  static _PeriodTotals _totals(
    List<LedgerEntry> entries, {
    Iterable<ReimbursementEvent> allReimbursementEvents = const [],
    Iterable<ReimbursementEvent> cashReimbursementEvents = const [],
  }) {
    final totals = FinancialCalculations.periodTotals(
      entries,
      reimbursementEvents:
          allReimbursementEvents.isEmpty ? null : allReimbursementEvents,
      cashReimbursementEvents:
          cashReimbursementEvents.isEmpty ? null : cashReimbursementEvents,
    );
    return _PeriodTotals(
      expense: totals.grossExpense,
      income: totals.ordinaryIncome,
      reimbursed: totals.totalRecovery,
      cashReimbursed: totals.cashReimbursement + totals.platformRefund,
      pendingReimbursement: totals.pendingReimbursement,
    );
  }

  static List<ReimbursementEvent> _eventsIn(
    Iterable<ReimbursementEvent> events,
    DateTime start,
    DateTime end,
  ) =>
      events
          .where((event) =>
              !event.occurredAt.isBefore(start) &&
              !event.occurredAt.isAfter(end))
          .toList(growable: false);

  static List<CategoryAnalytics> _categoryRows({
    required List<LedgerEntry> currentEntries,
    required List<LedgerEntry> previousEntries,
    required Map<String, String> categoryName,
    required int totalExpense,
  }) {
    final currentAmount = <String, int>{};
    final previousAmount = <String, int>{};
    final count = <String, int>{};

    for (final entry in currentEntries) {
      if (entry.type != EntryType.expense) continue;
      currentAmount[entry.categoryId] =
          (currentAmount[entry.categoryId] ?? 0) + entry.budgetImpact;
      count[entry.categoryId] = (count[entry.categoryId] ?? 0) + 1;
    }
    for (final entry in previousEntries) {
      if (entry.type != EntryType.expense) continue;
      previousAmount[entry.categoryId] =
          (previousAmount[entry.categoryId] ?? 0) + entry.budgetImpact;
    }

    final ids = {...currentAmount.keys, ...previousAmount.keys};
    final rows = ids
        .map((id) {
          final amount = currentAmount[id] ?? 0;
          final itemCount = count[id] ?? 0;
          return CategoryAnalytics(
            categoryId: id,
            name: categoryName[id] ?? '未分类',
            amount: amount,
            previousAmount: previousAmount[id] ?? 0,
            count: itemCount,
            share: totalExpense <= 0 ? 0 : amount / totalExpense,
            average: itemCount == 0 ? 0 : (amount / itemCount).round(),
          );
        })
        .where((row) => row.amount > 0 || row.previousAmount > 0)
        .toList();

    rows.sort((left, right) => right.amount.compareTo(left.amount));
    return rows;
  }

  static List<WalletAnalytics> _walletRows({
    required List<LedgerEntry> currentEntries,
    required List<Wallet> wallets,
    required int totalExpense,
  }) {
    final expense = <String, int>{};
    final income = <String, int>{};
    final reimbursed = <String, int>{};

    for (final entry in currentEntries) {
      if (entry.type == EntryType.expense) {
        expense[entry.walletId] = (expense[entry.walletId] ?? 0) + entry.amount;
        if (entry.reimbursedAmount > 0) {
          final walletId = entry.reimburseWalletId ?? entry.walletId;
          reimbursed[walletId] =
              (reimbursed[walletId] ?? 0) + entry.reimbursedAmount;
        }
      } else if (entry.isRefund) {
        reimbursed[entry.walletId] =
            (reimbursed[entry.walletId] ?? 0) + entry.amount;
      } else {
        income[entry.walletId] = (income[entry.walletId] ?? 0) + entry.amount;
      }
    }

    final rows = wallets.map((wallet) {
      final walletExpense = expense[wallet.id] ?? 0;
      return WalletAnalytics(
        walletId: wallet.id,
        name: wallet.name,
        color: wallet.color,
        balance: wallet.balance,
        expense: walletExpense,
        income: income[wallet.id] ?? 0,
        reimbursed: reimbursed[wallet.id] ?? 0,
        expenseShare: totalExpense <= 0 ? 0 : walletExpense / totalExpense,
      );
    }).toList();

    rows.sort((left, right) => right.expense.compareTo(left.expense));
    return rows;
  }

  static List<BudgetAnalytics> _budgetRows({
    required AnalyticsPeriod period,
    required List<LedgerEntry> entries,
    required List<Budget> budgets,
    required List<BudgetItem> budgetItems,
    required DateTime now,
  }) {
    final rows = <BudgetAnalytics>[];
    for (final budget in budgets) {
      if (budget.status != BudgetStatus.active) continue;
      if (budget.end.isBefore(period.start) ||
          budget.start.isAfter(period.end)) {
        continue;
      }

      final itemIds = budgetItems
          .where((item) => item.budgetId == budget.id)
          .map((item) => item.id)
          .toSet();
      var spent = 0;
      for (final entry in entries) {
        if (entry.type != EntryType.expense || entry.excludeFromAnalytics) {
          continue;
        }
        if (entry.date.isBefore(budget.start) ||
            entry.date.isAfter(budget.end)) {
          continue;
        }
        if (entry.budgetId == budget.id ||
            itemIds.contains(entry.budgetItemId)) {
          spent += entry.budgetImpact;
        }
      }

      final allocated = budgetItems
          .where((item) => item.budgetId == budget.id)
          .fold<int>(0, (sum, item) => sum + item.amount);
      final dailySpending = <DateTime, int>{};
      for (final entry in entries) {
        if (entry.type != EntryType.expense ||
            entry.excludeFromAnalytics ||
            entry.date.isBefore(budget.start) ||
            entry.date.isAfter(now) ||
            (entry.budgetId != budget.id &&
                !itemIds.contains(entry.budgetItemId))) {
          continue;
        }
        final day = DateTime(entry.date.year, entry.date.month, entry.date.day);
        dailySpending[day] = (dailySpending[day] ?? 0) + entry.budgetImpact;
      }
      final pace = FinancialCalculations.budgetPaceFromDailySpending(
        spent: spent,
        start: budget.start,
        end: budget.end,
        asOf: now,
        dailySpending: dailySpending,
      );

      rows.add(
        BudgetAnalytics(
          budget: budget,
          spent: spent,
          allocated: allocated,
          elapsedRatio: pace.elapsedRatio,
          forecast: pace.forecast,
          forecastMethod: pace.method,
        ),
      );
    }

    rows.sort(
      (left, right) => right.forecastRatio.compareTo(left.forecastRatio),
    );
    return rows;
  }

  static List<AnalyticsSeriesPoint> _seriesFor(
    AnalyticsPeriod period,
    List<LedgerEntry> entries,
    List<ReimbursementEvent> reimbursementEvents,
  ) {
    final buckets = <_Bucket>[];
    if (period.customRange || period.useCustomAccountingCalendar) {
      switch (period.kind) {
        case AnalyticsPeriodKind.month:
          for (var offset = 0; offset < period.calendarDays; offset++) {
            final start = DateTime(period.start.year, period.start.month, period.start.day)
                .add(Duration(days: offset));
            buckets.add(
              _Bucket(
                start: start,
                end: start
                    .add(const Duration(days: 1))
                    .subtract(const Duration(microseconds: 1)),
                label: '${start.month}/${start.day}',
              ),
            );
          }
          break;
        case AnalyticsPeriodKind.quarter:
          var cursor = DateTime(period.start.year, period.start.month, period.start.day);
          while (!cursor.isAfter(period.end)) {
            final proposedEnd = cursor
                .add(const Duration(days: 7))
                .subtract(const Duration(microseconds: 1));
            final end = proposedEnd.isAfter(period.end) ? period.end : proposedEnd;
            buckets.add(
              _Bucket(
                start: cursor,
                end: end,
                label: '${cursor.month}/${cursor.day}',
              ),
            );
            cursor = DateTime(end.year, end.month, end.day)
                .add(const Duration(days: 1));
          }
          break;
        case AnalyticsPeriodKind.year:
          var cursor = period.start;
          while (!cursor.isAfter(period.end)) {
            final nextMonth = DateTime(
              cursor.year,
              cursor.month + 1,
              period.useCustomAccountingCalendar
                  ? period.accountingCycleStartDay
                  : 1,
            );
            final proposedEnd =
                nextMonth.subtract(const Duration(microseconds: 1));
            final end = proposedEnd.isAfter(period.end) ? period.end : proposedEnd;
            buckets.add(
              _Bucket(
                start: cursor,
                end: end,
                label: '${cursor.month}/${cursor.day}',
              ),
            );
            cursor = nextMonth;
          }
          break;
      }
    } else {
      switch (period.kind) {
      case AnalyticsPeriodKind.month:
        for (var day = 1; day <= period.calendarDays; day++) {
          final start = DateTime(period.start.year, period.start.month, day);
          buckets.add(
            _Bucket(
              start: start,
              end: start
                  .add(const Duration(days: 1))
                  .subtract(const Duration(microseconds: 1)),
              label: '$day日',
            ),
          );
        }
        break;
      case AnalyticsPeriodKind.quarter:
        var cursor = period.start;
        var index = 1;
        while (!cursor.isAfter(period.end)) {
          final proposedEnd = cursor
              .add(const Duration(days: 7))
              .subtract(const Duration(microseconds: 1));
          final end =
              proposedEnd.isAfter(period.end) ? period.end : proposedEnd;
          buckets.add(
            _Bucket(
              start: cursor,
              end: end,
              label: '第$index周',
            ),
          );
          cursor = DateTime(end.year, end.month, end.day)
              .add(const Duration(days: 1));
          index++;
        }
        break;
      case AnalyticsPeriodKind.year:
        for (var month = 1; month <= 12; month++) {
          final start = DateTime(period.start.year, month);
          buckets.add(
            _Bucket(
              start: start,
              end: DateTime(period.start.year, month + 1)
                  .subtract(const Duration(microseconds: 1)),
              label: '$month月',
            ),
          );
        }
        break;
      }
    }

    return buckets.map((bucket) {
      var expense = 0;
      var income = 0;
      var reimbursed = 0;
      var cashReimbursed = 0;
      for (final entry in entries) {
        if (entry.date.isBefore(bucket.start) ||
            entry.date.isAfter(bucket.end)) {
          continue;
        }
        if (entry.type == EntryType.expense) {
          expense += entry.amount;
          reimbursed += entry.reimbursedAmount;
        } else if (entry.isRefund) {
          reimbursed += entry.amount;
          cashReimbursed += entry.amount;
        } else {
          income += entry.amount;
        }
      }
      for (final event in reimbursementEvents) {
        if (event.occurredAt.isBefore(bucket.start) ||
            event.occurredAt.isAfter(bucket.end)) {
          continue;
        }
        cashReimbursed += event.amount;
      }
      return AnalyticsSeriesPoint(
        start: bucket.start,
        end: bucket.end,
        label: bucket.label,
        expense: expense,
        income: income,
        reimbursed: reimbursed,
        cashReimbursed: reimbursementEvents.isEmpty ? null : cashReimbursed,
      );
    }).toList(growable: false);
  }

  static List<HeatmapDay> _heatmapFor(
    AnalyticsPeriod period,
    List<LedgerEntry> entries,
  ) {
    final expense = <DateTime, int>{};
    final income = <DateTime, int>{};
    final count = <DateTime, int>{};

    for (final entry in entries) {
      final day = DateTime(entry.date.year, entry.date.month, entry.date.day);
      count[day] = (count[day] ?? 0) + 1;
      if (entry.type == EntryType.expense) {
        expense[day] = (expense[day] ?? 0) + entry.amount;
      } else if (!entry.isRefund) {
        income[day] = (income[day] ?? 0) + entry.amount;
      }
    }

    final result = <HeatmapDay>[];
    var cursor =
        DateTime(period.start.year, period.start.month, period.start.day);
    final last = DateTime(period.end.year, period.end.month, period.end.day);
    while (!cursor.isAfter(last)) {
      result.add(
        HeatmapDay(
          date: cursor,
          expense: expense[cursor] ?? 0,
          income: income[cursor] ?? 0,
          count: count[cursor] ?? 0,
        ),
      );
      cursor = cursor.add(const Duration(days: 1));
    }
    return result;
  }

  static int _median(List<int> sortedValues) =>
      FinancialCalculations.median(sortedValues);

  static double _coefficientOfVariation(List<int> values) =>
      FinancialCalculations.coefficientOfVariation(values);

  static LedgerEntry? _largestExpense(List<LedgerEntry> entries) {
    LedgerEntry? result;
    for (final entry in entries) {
      if (entry.type != EntryType.expense) continue;
      if (result == null || entry.amount > result.amount) result = entry;
    }
    return result;
  }

  static double _savingsRate(int income, int cashFlow) =>
      FinancialCalculations.savingsRate(
        income: income,
        cashFlow: cashFlow,
      );

  static List<FinancialInsight> _insights({
    required AnalyticsPeriod period,
    required _PeriodTotals totals,
    required _PeriodTotals previousTotals,
    required List<CategoryAnalytics> categoryRows,
    required List<BudgetAnalytics> budgetRows,
    required int noSpendDays,
    required double volatility,
    required HeatmapDay? highestSpendDay,
    required LedgerEntry? largestExpense,
    required double savingsRate,
  }) {
    final result = <FinancialInsight>[];

    if (totals.expense == 0 && totals.income == 0 && totals.reimbursed == 0) {
      return const [
        FinancialInsight(
          title: '本期尚无流水',
          detail: '记录几笔收支后，这里会自动生成结构、趋势和预算洞察。',
          tone: InsightTone.neutral,
          code: 'empty',
        ),
      ];
    }

    if (previousTotals.expense > 0) {
      final change =
          (totals.expense - previousTotals.expense) / previousTotals.expense;
      if (change >= .2) {
        result.add(
          FinancialInsight(
            title: '支出明显上升',
            detail:
                '总支出较上一${_periodWord(period.kind)}增加 ${(change * 100).toStringAsFixed(0)}%，建议重点检查增长最快的分类。',
            tone: InsightTone.warning,
            code: 'expense-up',
          ),
        );
      } else if (change <= -.15) {
        result.add(
          FinancialInsight(
            title: '支出得到控制',
            detail:
                '总支出较上一${_periodWord(period.kind)}下降 ${(-change * 100).toStringAsFixed(0)}%，当前节奏更稳定。',
            tone: InsightTone.positive,
            code: 'expense-down',
          ),
        );
      }
    }

    if (totals.income > 0 && savingsRate >= .2) {
      result.add(
        FinancialInsight(
          title: '结余表现良好',
          detail:
              '净结余率达到 ${(savingsRate * 100).toStringAsFixed(1)}%，收入对净支出的覆盖较充分。',
          tone: InsightTone.positive,
          code: 'savings-good',
        ),
      );
    } else if (totals.income > 0 && savingsRate < 0) {
      result.add(
        FinancialInsight(
          title: '本期出现负结余',
          detail:
              '净支出超过收入 ${moneyText(totals.netExpense - totals.income)}，需要关注可延后或可压缩的消费。',
          tone: InsightTone.danger,
          code: 'negative-cashflow',
        ),
      );
    }

    if (categoryRows.isNotEmpty) {
      final top = categoryRows.first;
      if (top.share >= .4) {
        result.add(
          FinancialInsight(
            title: '${top.name}占比较高',
            detail:
                '该分类贡献了 ${(top.share * 100).toStringAsFixed(1)}% 的支出，共 ${top.count} 笔，笔均 ${moneyText(top.average)}。',
            tone: InsightTone.warning,
            code: 'category-concentration',
          ),
        );
      }
      final rising = categoryRows.where((row) {
        final rate = row.changeRate;
        return rate != null && rate >= .3 && row.amount > 0;
      }).toList();
      if (rising.isNotEmpty) {
        final item = rising.first;
        result.add(
          FinancialInsight(
            title: '${item.name}增长最快',
            detail:
                '较上一${_periodWord(period.kind)}增长 ${(item.changeRate! * 100).toStringAsFixed(0)}%，增加 ${moneyText(item.difference)}。',
            tone: InsightTone.warning,
            code: 'category-rising',
          ),
        );
      }
    }

    final riskyBudgets = budgetRows
        .where((row) => row.isForecastOverBudget || row.isOverBudget)
        .toList();
    if (riskyBudgets.isNotEmpty) {
      final row = riskyBudgets.first;
      result.add(
        FinancialInsight(
          title: '${row.budget.name}存在超支风险',
          detail:
              '按当前节奏预计支出 ${moneyText(row.forecast)}，约为预算的 ${(row.forecastRatio * 100).toStringAsFixed(0)}%。',
          tone: row.isOverBudget ? InsightTone.danger : InsightTone.warning,
          code: 'budget-risk',
        ),
      );
    }

    if (totals.pendingReimbursement > 0) {
      result.add(
        FinancialInsight(
          title: '有待回收报销款',
          detail:
              '尚有 ${moneyText(totals.pendingReimbursement)} 未到账，到账后净支出和预算占用会同步下降。',
          tone: InsightTone.neutral,
          code: 'reimbursement-pending',
        ),
      );
    }

    if (highestSpendDay != null && highestSpendDay.expense > 0) {
      result.add(
        FinancialInsight(
          title:
              '支出峰值出现在${highestSpendDay.date.month}月${highestSpendDay.date.day}日',
          detail:
              '当天支出 ${moneyText(highestSpendDay.expense)}，共 ${highestSpendDay.count} 笔流水。',
          tone: InsightTone.neutral,
          code: 'peak-day',
        ),
      );
    }

    if (largestExpense != null && totals.expense > 0) {
      final share = largestExpense.amount / totals.expense;
      if (share >= .25) {
        result.add(
          FinancialInsight(
            title: '单笔大额支出影响明显',
            detail:
                '“${largestExpense.description.isEmpty ? '未命名支出' : largestExpense.description}”占本期支出的 ${(share * 100).toStringAsFixed(1)}%。',
            tone: InsightTone.neutral,
            code: 'largest-expense',
          ),
        );
      }
    }

    if (noSpendDays >= max(3, period.calendarDays ~/ 4)) {
      result.add(
        FinancialInsight(
          title: '无支出日较多',
          detail: '本期有 $noSpendDays 天没有支出记录，有助于降低日常消费频率。',
          tone: InsightTone.positive,
          code: 'no-spend-days',
        ),
      );
    }

    if (volatility >= 2.2) {
      result.add(
        FinancialInsight(
          title: '日支出波动较大',
          detail: '消费主要集中在少数日期。查看趋势图中的峰值，可判断是否属于必要的大额支出。',
          tone: InsightTone.warning,
          code: 'high-volatility',
        ),
      );
    }

    return result.take(8).toList(growable: false);
  }

  static String _periodWord(AnalyticsPeriodKind kind) {
    switch (kind) {
      case AnalyticsPeriodKind.month:
        return '月';
      case AnalyticsPeriodKind.quarter:
        return '季度';
      case AnalyticsPeriodKind.year:
        return '年度';
    }
  }
}

class _PeriodTotals {
  const _PeriodTotals({
    required this.expense,
    required this.income,
    required this.reimbursed,
    required this.cashReimbursed,
    required this.pendingReimbursement,
  });

  final int expense;
  final int income;
  final int reimbursed;
  final int cashReimbursed;
  final int pendingReimbursement;

  int get netExpense => max(0, expense - reimbursed);

  int get cashFlow => income + cashReimbursed - expense;
}

class _Bucket {
  const _Bucket({
    required this.start,
    required this.end,
    required this.label,
  });

  final DateTime start;
  final DateTime end;
  final String label;
}
