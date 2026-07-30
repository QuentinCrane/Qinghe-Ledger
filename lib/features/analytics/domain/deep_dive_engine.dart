import 'dart:math';

import '../../../core/finance_calculations.dart';
import '../../../models/entities.dart';
import 'analytics_engine.dart';

class DeepDiveFilter {
  const DeepDiveFilter({
    required this.start,
    required this.end,
    this.walletIds = const <String>{},
    this.categoryIds = const <String>{},
    this.tags = const <String>{},
    this.sourceIds = const <String>{},
    this.useNetExpense = true,
  });

  final DateTime start;
  final DateTime end;
  final Set<String> walletIds;
  final Set<String> categoryIds;
  final Set<String> tags;
  final Set<String> sourceIds;
  final bool useNetExpense;

  bool accepts(LedgerEntry entry) {
    if (entry.excludeFromAnalytics) return false;
    if (entry.date.isBefore(start) || entry.date.isAfter(end)) return false;
    if (walletIds.isNotEmpty && !walletIds.contains(entry.walletId)) {
      return false;
    }
    if (categoryIds.isNotEmpty && !categoryIds.contains(entry.categoryId)) {
      return false;
    }
    if (tags.isNotEmpty && entry.tags.toSet().intersection(tags).isEmpty) {
      return false;
    }
    if (sourceIds.isNotEmpty && !sourceIds.contains(entry.source)) {
      return false;
    }
    return true;
  }
}

class DistributionBucket {
  const DistributionBucket({
    required this.label,
    required this.amount,
    required this.count,
  });

  final String label;
  final int amount;
  final int count;
}

class NamedAmount {
  const NamedAmount({
    required this.key,
    required this.label,
    required this.amount,
    required this.count,
    this.subtitle,
  });

  final String key;
  final String label;
  final int amount;
  final int count;
  final String? subtitle;
}

class RecurringPattern {
  const RecurringPattern({
    required this.description,
    required this.count,
    required this.total,
    required this.average,
    required this.intervalDays,
    required this.lastDate,
  });

  final String description;
  final int count;
  final int total;
  final int average;
  final double intervalDays;
  final DateTime lastDate;
}

class OutlierTransaction {
  const OutlierTransaction({
    required this.entry,
    required this.reason,
    required this.multiplier,
  });

  final LedgerEntry entry;
  final String reason;
  final double multiplier;
}

class ReimbursementAging {
  const ReimbursementAging({
    required this.label,
    required this.amount,
    required this.count,
  });

  final String label;
  final int amount;
  final int count;
}

class BudgetRiskItem {
  const BudgetRiskItem({
    required this.budget,
    required this.spent,
    required this.forecast,
    required this.elapsedRatio,
    this.forecastMethod = '线性日均',
  });

  final Budget budget;
  final int spent;
  final int forecast;
  final double elapsedRatio;
  final String forecastMethod;

  int get remaining => budget.totalAmount - spent;

  double get utilization =>
      budget.totalAmount <= 0 ? 0 : spent / budget.totalAmount;

  double get forecastRatio =>
      budget.totalAmount <= 0 ? 0 : forecast / budget.totalAmount;

  String get riskLabel {
    if (spent > budget.totalAmount) return '已超支';
    if (forecastRatio >= 1.15) return '高风险';
    if (forecastRatio >= 1.0) return '预计超支';
    if (utilization > elapsedRatio + .18) return '消耗偏快';
    return '正常';
  }
}

class DataQualitySignal {
  const DataQualitySignal({
    required this.label,
    required this.count,
    required this.detail,
  });

  final String label;
  final int count;
  final String detail;
}

class DeepDiveSnapshot {
  const DeepDiveSnapshot({
    required this.filter,
    required this.entries,
    required this.grossExpense,
    required this.reimbursed,
    required this.netExpense,
    required this.income,
    required this.cashFlow,
    required this.averageDailyExpense,
    required this.medianExpense,
    required this.volatility,
    required this.series,
    required this.weekdays,
    required this.dayParts,
    required this.categories,
    required this.wallets,
    required this.sources,
    required this.tags,
    required this.recurringPatterns,
    required this.outliers,
    required this.reimbursementAging,
    required this.pendingReimbursements,
    required this.budgetRisks,
    required this.dataQuality,
  });

  final DeepDiveFilter filter;
  final List<LedgerEntry> entries;
  final int grossExpense;
  final int reimbursed;
  final int netExpense;
  final int income;
  final int cashFlow;
  final int averageDailyExpense;
  final int medianExpense;
  final double volatility;
  final List<AnalyticsSeriesPoint> series;
  final List<DistributionBucket> weekdays;
  final List<DistributionBucket> dayParts;
  final List<NamedAmount> categories;
  final List<NamedAmount> wallets;
  final List<NamedAmount> sources;
  final List<NamedAmount> tags;
  final List<RecurringPattern> recurringPatterns;
  final List<OutlierTransaction> outliers;
  final List<ReimbursementAging> reimbursementAging;
  final List<LedgerEntry> pendingReimbursements;
  final List<BudgetRiskItem> budgetRisks;
  final List<DataQualitySignal> dataQuality;

  double get savingsRate => FinancialCalculations.savingsRate(
        income: income,
        cashFlow: cashFlow,
      );

  String get savingsRateDisplay =>
      income <= 0 ? '无收入基数' : '${(savingsRate * 100).toStringAsFixed(1)}%';

  int get transactionCount => entries.length;

  int get expenseCount =>
      entries.where((entry) => entry.type == EntryType.expense).length;

  int get incomeCount => entries
      .where((entry) => entry.type == EntryType.income && !entry.isRefund)
      .length;
}

abstract final class DeepDiveEngine {
  static DeepDiveSnapshot build({
    required DeepDiveFilter filter,
    required List<LedgerEntry> entries,
    required List<Category> categories,
    required List<Wallet> wallets,
    required List<Budget> budgets,
    required List<BudgetItem> budgetItems,
    List<ReimbursementEvent> reimbursementEvents = const [],
  }) {
    final scoped = entries.where(filter.accepts).toList(growable: false)
      ..sort((left, right) => left.date.compareTo(right.date));
    final expenseEntries = scoped
        .where((entry) => entry.type == EntryType.expense)
        .toList(growable: false);
    final cashEvents = reimbursementEvents
        .where((event) =>
            !event.occurredAt.isBefore(filter.start) &&
            !event.occurredAt.isAfter(filter.end))
        .toList(growable: false);
    final totals = FinancialCalculations.periodTotals(
      scoped,
      reimbursementEvents:
          reimbursementEvents.isEmpty ? null : reimbursementEvents,
      cashReimbursementEvents: reimbursementEvents.isEmpty ? null : cashEvents,
    );
    final grossExpense = totals.grossExpense;
    final reimbursed = totals.totalRecovery;
    final netExpense = totals.netExpense;
    final income = totals.ordinaryIncome;
    final expenseValues = expenseEntries
        .map((entry) => _expenseAmount(entry, filter.useNetExpense))
        .where((amount) => amount > 0)
        .toList(growable: false);
    final days = _calendarDays(filter.start, filter.end);
    final dailyExpenseValues = _dailyExpenseValues(
      filter: filter,
      entries: scoped,
    );

    return DeepDiveSnapshot(
      filter: filter,
      entries: scoped,
      grossExpense: grossExpense,
      reimbursed: reimbursed,
      netExpense: netExpense,
      income: income,
      cashFlow: totals.cashFlow,
      averageDailyExpense:
          ((filter.useNetExpense ? netExpense : grossExpense) / max(1, days))
              .round(),
      medianExpense: _median(expenseValues),
      volatility: _coefficientOfVariation(dailyExpenseValues),
      series: _buildSeries(filter, scoped, reimbursementEvents),
      weekdays: _weekdayDistribution(expenseEntries, filter.useNetExpense),
      dayParts: _dayPartDistribution(expenseEntries, filter.useNetExpense),
      categories: _categoryDistribution(
        expenseEntries,
        categories,
        filter.useNetExpense,
      ),
      wallets: _walletDistribution(
        expenseEntries,
        wallets,
        filter.useNetExpense,
      ),
      sources: _sourceDistribution(scoped, filter.useNetExpense),
      tags: _tagDistribution(expenseEntries, filter.useNetExpense),
      recurringPatterns: _recurringPatterns(
        expenseEntries,
        filter.useNetExpense,
      ),
      outliers: _outliers(expenseEntries, filter.useNetExpense),
      reimbursementAging: _reimbursementAging(entries, filter.end),
      pendingReimbursements: _pendingReimbursements(entries, filter.end),
      budgetRisks: _budgetRisks(
        budgets,
        budgetItems,
        entries,
        filter.end,
      ),
      dataQuality: _dataQuality(scoped),
    );
  }

  static int _expenseAmount(LedgerEntry entry, bool net) =>
      net ? entry.budgetImpact : entry.amount;

  static int _calendarDays(DateTime start, DateTime end) =>
      FinancialCalculations.calendarDays(start, end);

  static int _median(List<int> raw) => FinancialCalculations.median(raw);

  static double _coefficientOfVariation(List<int> values) =>
      FinancialCalculations.coefficientOfVariation(values);

  static List<int> _dailyExpenseValues({
    required DeepDiveFilter filter,
    required List<LedgerEntry> entries,
  }) {
    final days = _calendarDays(filter.start, filter.end);
    final values = List<int>.filled(max(0, days), 0);
    if (values.isEmpty) return values;
    for (final entry in entries) {
      final index = DateTime(entry.date.year, entry.date.month, entry.date.day)
          .difference(
            DateTime(filter.start.year, filter.start.month, filter.start.day),
          )
          .inDays;
      if (index < 0 || index >= values.length) continue;
      if (entry.type == EntryType.expense) {
        values[index] += _expenseAmount(entry, filter.useNetExpense);
      } else if (filter.useNetExpense && entry.isRefund) {
        values[index] = max(0, values[index] - entry.amount);
      }
    }
    return values;
  }

  static List<AnalyticsSeriesPoint> _buildSeries(
    DeepDiveFilter filter,
    List<LedgerEntry> entries,
    List<ReimbursementEvent> reimbursementEvents,
  ) {
    final totalDays = _calendarDays(filter.start, filter.end);
    if (totalDays <= 62) {
      return List<AnalyticsSeriesPoint>.generate(totalDays, (index) {
        final start = DateTime(
          filter.start.year,
          filter.start.month,
          filter.start.day + index,
        );
        final end =
            DateTime(start.year, start.month, start.day, 23, 59, 59, 999);
        return _seriesPoint(
          start,
          end,
          '${start.month}/${start.day}',
          entries,
          reimbursementEvents,
        );
      });
    }

    final points = <AnalyticsSeriesPoint>[];
    var cursor = DateTime(filter.start.year, filter.start.month);
    while (!cursor.isAfter(filter.end)) {
      final monthStart = cursor.isBefore(filter.start) ? filter.start : cursor;
      final monthEndCandidate = DateTime(cursor.year, cursor.month + 1)
          .subtract(const Duration(microseconds: 1));
      final monthEnd = monthEndCandidate.isAfter(filter.end)
          ? filter.end
          : monthEndCandidate;
      points.add(
        _seriesPoint(
          monthStart,
          monthEnd,
          '${cursor.year.toString().substring(2)}/${cursor.month}',
          entries,
          reimbursementEvents,
        ),
      );
      cursor = DateTime(cursor.year, cursor.month + 1);
    }
    return points;
  }

  static AnalyticsSeriesPoint _seriesPoint(
    DateTime start,
    DateTime end,
    String label,
    List<LedgerEntry> entries,
    List<ReimbursementEvent> reimbursementEvents,
  ) {
    final scoped = entries.where(
      (entry) => !entry.date.isBefore(start) && !entry.date.isAfter(end),
    );
    var expense = 0;
    var income = 0;
    var reimbursed = 0;
    var cashReimbursed = 0;
    for (final entry in scoped) {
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
      if (!event.occurredAt.isBefore(start) && !event.occurredAt.isAfter(end)) {
        cashReimbursed += event.amount;
      }
    }
    return AnalyticsSeriesPoint(
      start: start,
      end: end,
      label: label,
      expense: expense,
      income: income,
      reimbursed: reimbursed,
      cashReimbursed: reimbursementEvents.isEmpty ? null : cashReimbursed,
    );
  }

  static List<DistributionBucket> _weekdayDistribution(
    List<LedgerEntry> entries,
    bool net,
  ) {
    const labels = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    final amounts = List<int>.filled(7, 0);
    final counts = List<int>.filled(7, 0);
    for (final entry in entries) {
      final index = entry.date.weekday - 1;
      amounts[index] += _expenseAmount(entry, net);
      counts[index] += 1;
    }
    return List.generate(
      7,
      (index) => DistributionBucket(
        label: labels[index],
        amount: amounts[index],
        count: counts[index],
      ),
    );
  }

  static List<DistributionBucket> _dayPartDistribution(
    List<LedgerEntry> entries,
    bool net,
  ) {
    const labels = ['凌晨 0–6', '上午 6–12', '下午 12–18', '晚间 18–24'];
    final amounts = List<int>.filled(4, 0);
    final counts = List<int>.filled(4, 0);
    for (final entry in entries) {
      final index = entry.date.hour ~/ 6;
      amounts[index] += _expenseAmount(entry, net);
      counts[index] += 1;
    }
    return List.generate(
      4,
      (index) => DistributionBucket(
        label: labels[index],
        amount: amounts[index],
        count: counts[index],
      ),
    );
  }

  static List<NamedAmount> _categoryDistribution(
    List<LedgerEntry> entries,
    List<Category> categories,
    bool net,
  ) {
    final names = {for (final item in categories) item.id: item.name};
    final amounts = <String, int>{};
    final counts = <String, int>{};
    for (final entry in entries) {
      amounts.update(
        entry.categoryId,
        (value) => value + _expenseAmount(entry, net),
        ifAbsent: () => _expenseAmount(entry, net),
      );
      counts.update(entry.categoryId, (value) => value + 1, ifAbsent: () => 1);
    }
    final result = amounts.entries
        .map(
          (entry) => NamedAmount(
            key: entry.key,
            label: names[entry.key] ?? '未知分类',
            amount: entry.value,
            count: counts[entry.key] ?? 0,
          ),
        )
        .toList();
    result.sort((left, right) => right.amount.compareTo(left.amount));
    return result;
  }

  static List<NamedAmount> _walletDistribution(
    List<LedgerEntry> entries,
    List<Wallet> wallets,
    bool net,
  ) {
    final names = {for (final item in wallets) item.id: item.name};
    final amounts = <String, int>{};
    final counts = <String, int>{};
    for (final entry in entries) {
      amounts.update(
        entry.walletId,
        (value) => value + _expenseAmount(entry, net),
        ifAbsent: () => _expenseAmount(entry, net),
      );
      counts.update(entry.walletId, (value) => value + 1, ifAbsent: () => 1);
    }
    final result = amounts.entries
        .map(
          (entry) => NamedAmount(
            key: entry.key,
            label: names[entry.key] ?? '未知钱包',
            amount: entry.value,
            count: counts[entry.key] ?? 0,
          ),
        )
        .toList();
    result.sort((left, right) => right.amount.compareTo(left.amount));
    return result;
  }

  static List<NamedAmount> _sourceDistribution(
    List<LedgerEntry> entries,
    bool net,
  ) {
    final grossExpense = <String, int>{};
    final reimbursement = <String, int>{};
    final refund = <String, int>{};
    final counts = <String, int>{};
    for (final entry in entries) {
      final source = entry.source.trim().isEmpty ? 'manual' : entry.source;
      counts[source] = (counts[source] ?? 0) + 1;
      if (entry.type == EntryType.expense) {
        grossExpense[source] = (grossExpense[source] ?? 0) + entry.amount;
        reimbursement[source] =
            (reimbursement[source] ?? 0) + entry.reimbursedAmount;
      } else if (entry.isRefund) {
        refund[source] = (refund[source] ?? 0) + entry.amount;
      }
    }
    final sourceIds = <String>{
      ...grossExpense.keys,
      ...refund.keys,
    };
    final items = sourceIds.map((source) {
      final gross = grossExpense[source] ?? 0;
      final deducted = (reimbursement[source] ?? 0) + (refund[source] ?? 0);
      final amount = net ? max(0, gross - deducted) : gross;
      final refundText = deducted <= 0 ? '' : ' · 扣回 ${moneyText(deducted)}';
      return NamedAmount(
        key: source,
        label: switch (source) {
          'wechat' => '微信支付',
          'alipay' => '支付宝',
          'manual' => '手动记账',
          _ => source,
        },
        amount: amount,
        count: counts[source] ?? 0,
        subtitle:
            source == 'manual' ? '应用内手动创建$refundText' : '外部账单导入$refundText',
      );
    }).toList()
      ..sort((left, right) => right.amount.compareTo(left.amount));
    return items;
  }

  static List<NamedAmount> _tagDistribution(
    List<LedgerEntry> entries,
    bool net,
  ) {
    final amounts = <String, int>{};
    final counts = <String, int>{};
    for (final entry in entries) {
      final tags = entry.tags.isEmpty ? const ['未标记'] : entry.tags;
      for (final tag in tags) {
        amounts.update(
          tag,
          (value) => value + _expenseAmount(entry, net),
          ifAbsent: () => _expenseAmount(entry, net),
        );
        counts.update(tag, (value) => value + 1, ifAbsent: () => 1);
      }
    }
    final result = amounts.entries
        .map(
          (entry) => NamedAmount(
            key: entry.key,
            label: entry.key,
            amount: entry.value,
            count: counts[entry.key] ?? 0,
          ),
        )
        .toList();
    result.sort((left, right) => right.amount.compareTo(left.amount));
    return result;
  }

  static List<RecurringPattern> _recurringPatterns(
    List<LedgerEntry> entries,
    bool net,
  ) {
    final groups = <String, List<LedgerEntry>>{};
    for (final entry in entries) {
      final normalized = _normalizeDescription(entry.description);
      if (normalized.isEmpty) continue;
      groups.putIfAbsent(normalized, () => <LedgerEntry>[]).add(entry);
    }
    final result = <RecurringPattern>[];
    for (final group in groups.entries) {
      if (group.value.length < 2) continue;
      final sorted = [...group.value]
        ..sort((left, right) => left.date.compareTo(right.date));
      var intervalTotal = 0;
      for (var index = 1; index < sorted.length; index++) {
        intervalTotal +=
            sorted[index].date.difference(sorted[index - 1].date).inDays.abs();
      }
      final total = sorted.fold<int>(
        0,
        (sum, entry) => sum + _expenseAmount(entry, net),
      );
      result.add(
        RecurringPattern(
          description: sorted.first.description.trim().isEmpty
              ? group.key
              : sorted.first.description.trim(),
          count: sorted.length,
          total: total,
          average: total ~/ sorted.length,
          intervalDays: intervalTotal / max(1, sorted.length - 1),
          lastDate: sorted.last.date,
        ),
      );
    }
    result.sort((left, right) => right.total.compareTo(left.total));
    return result.take(12).toList(growable: false);
  }

  static String _normalizeDescription(String raw) => raw
      .toLowerCase()
      .replaceAll(RegExp(r'\d+'), '#')
      .replaceAll(RegExp(r'\s+'), '')
      .replaceAll(RegExp(r'[^\u4e00-\u9fa5a-z#]'), '');

  static List<OutlierTransaction> _outliers(
    List<LedgerEntry> entries,
    bool net,
  ) {
    final values = entries
        .map((entry) => _expenseAmount(entry, net))
        .where((value) => value > 0)
        .toList();
    if (values.length < 4) return const [];
    final sorted = [...values]..sort();
    final q1 = _percentile(sorted, .25);
    final q3 = _percentile(sorted, .75);
    final iqr = max(1, q3 - q1);
    final threshold = q3 + iqr * 1.5;
    final median = max(1, _median(values));
    final result = entries
        .where((entry) => _expenseAmount(entry, net) > threshold)
        .map(
          (entry) => OutlierTransaction(
            entry: entry,
            reason: '金额高于本区间常规分布',
            multiplier: _expenseAmount(entry, net) / median,
          ),
        )
        .toList();
    result.sort(
      (left, right) => _expenseAmount(right.entry, net)
          .compareTo(_expenseAmount(left.entry, net)),
    );
    return result.take(12).toList(growable: false);
  }

  static double _percentile(List<int> sorted, double ratio) {
    if (sorted.isEmpty) return 0;
    final position = (sorted.length - 1) * ratio;
    final lower = position.floor();
    final upper = position.ceil();
    if (lower == upper) return sorted[lower].toDouble();
    final weight = position - lower;
    return sorted[lower] * (1 - weight) + sorted[upper] * weight;
  }

  static List<ReimbursementAging> _reimbursementAging(
    List<LedgerEntry> entries,
    DateTime end,
  ) {
    const labels = ['0–7天', '8–30天', '31–90天', '90天以上'];
    final amounts = List<int>.filled(4, 0);
    final counts = List<int>.filled(4, 0);
    for (final entry in entries) {
      if (entry.type != EntryType.expense ||
          entry.reimbursementRemaining <= 0) {
        continue;
      }
      final days = max(0, end.difference(entry.date).inDays);
      final index = days <= 7
          ? 0
          : days <= 30
              ? 1
              : days <= 90
                  ? 2
                  : 3;
      amounts[index] += entry.reimbursementRemaining;
      counts[index] += 1;
    }
    return List.generate(
      4,
      (index) => ReimbursementAging(
        label: labels[index],
        amount: amounts[index],
        count: counts[index],
      ),
    );
  }

  static List<LedgerEntry> _pendingReimbursements(
    List<LedgerEntry> entries,
    DateTime end,
  ) {
    final result = entries
        .where(
          (entry) =>
              entry.type == EntryType.expense &&
              entry.reimbursementRemaining > 0 &&
              !entry.date.isAfter(end),
        )
        .toList();
    result.sort((left, right) => left.date.compareTo(right.date));
    return result.take(20).toList(growable: false);
  }

  static List<BudgetRiskItem> _budgetRisks(
    List<Budget> budgets,
    List<BudgetItem> budgetItems,
    List<LedgerEntry> entries,
    DateTime asOf,
  ) {
    final result = <BudgetRiskItem>[];
    for (final budget in budgets) {
      if (budget.status != BudgetStatus.active || budget.start.isAfter(asOf)) {
        continue;
      }
      final effectiveEnd = budget.end.isBefore(asOf) ? budget.end : asOf;
      final itemIds = budgetItems
          .where((item) => item.budgetId == budget.id)
          .map((item) => item.id)
          .toSet();
      final spent = entries
          .where(
            (entry) =>
                entry.type == EntryType.expense &&
                !entry.excludeFromAnalytics &&
                !entry.date.isBefore(budget.start) &&
                !entry.date.isAfter(effectiveEnd) &&
                (entry.budgetId == budget.id ||
                    itemIds.contains(entry.budgetItemId)),
          )
          .fold<int>(0, (sum, entry) => sum + entry.budgetImpact);
      final dailySpending = <DateTime, int>{};
      for (final entry in entries) {
        if (entry.type != EntryType.expense ||
            entry.excludeFromAnalytics ||
            entry.date.isBefore(budget.start) ||
            entry.date.isAfter(effectiveEnd) ||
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
        asOf: effectiveEnd,
        dailySpending: dailySpending,
      );
      result.add(
        BudgetRiskItem(
          budget: budget,
          spent: spent,
          forecast: pace.forecast,
          elapsedRatio: pace.elapsedRatio,
          forecastMethod: pace.method,
        ),
      );
    }
    result.sort(
        (left, right) => right.forecastRatio.compareTo(left.forecastRatio));
    return result;
  }

  static List<DataQualitySignal> _dataQuality(List<LedgerEntry> entries) {
    final emptyDescription =
        entries.where((entry) => entry.description.trim().isEmpty).length;
    final noTags = entries.where((entry) => entry.tags.isEmpty).length;
    final future =
        entries.where((entry) => entry.date.isAfter(DateTime.now())).length;
    final zero = entries.where((entry) => entry.amount <= 0).length;
    final duplicates = _duplicateCount(entries);
    return [
      DataQualitySignal(
        label: '缺少备注',
        count: emptyDescription,
        detail: '补充备注有助于识别固定支出和重复消费。',
      ),
      DataQualitySignal(
        label: '未添加标签',
        count: noTags,
        detail: '标签可用于项目、旅行和报销场景的交叉分析。',
      ),
      DataQualitySignal(
        label: '疑似重复流水',
        count: duplicates,
        detail: '同日、同钱包、同金额和同描述的记录可能重复。',
      ),
      DataQualitySignal(
        label: '未来日期流水',
        count: future,
        detail: '确认是否为计划流水，避免影响当前周期统计。',
      ),
      DataQualitySignal(
        label: '异常金额',
        count: zero,
        detail: '金额应当大于零。',
      ),
    ];
  }

  static int _duplicateCount(List<LedgerEntry> entries) {
    final seen = <String>{};
    var duplicates = 0;
    for (final entry in entries) {
      final key = '${entry.type.name}|${entry.walletId}|${entry.amount}|'
          '${entry.date.year}-${entry.date.month}-${entry.date.day}|'
          '${entry.description.trim().toLowerCase()}';
      if (!seen.add(key)) duplicates += 1;
    }
    return duplicates;
  }
}
