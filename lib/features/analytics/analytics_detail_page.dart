import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/qinghe_icons.dart';
import '../../core/qinghe_motion.dart';
import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import '../transactions/entry_editor.dart';
import 'analytics_charts.dart';
import 'domain/analytics_engine.dart';
import 'analytics_period_picker.dart';
import 'analytics_ui_components.dart';
import 'deep_dive_page.dart';

part 'details/legacy_detail_widgets.dart';
part 'details/shared_detail_widgets.dart';
part 'details/flow_detail_views.dart';
part 'details/behavior_detail_views.dart';
part 'details/planning_detail_views.dart';

enum AnalyticsDetailKind {
  trend,
  expense,
  income,
  cashFlow,
  savings,
  pace,
  heatmap,
  categories,
  wallets,
  budgets,
  reimbursements,
  goals,
  insights,
}

class AnalyticsDetailPage extends StatelessWidget {
  const AnalyticsDetailPage({
    super.key,
    required this.kind,
    required this.period,
  });

  final AnalyticsDetailKind kind;
  final AnalyticsPeriod period;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final snapshot = AnalyticsEngine.build(
      period: period,
      entries: store.entries,
      categories: store.categories,
      wallets: store.wallets,
      budgets: store.budgets,
      budgetItems: store.budgetItems,
      reimbursementEvents: store.reimbursementEvents,
    );
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
        surfaceTintColor: Colors.transparent,
        toolbarHeight: 42,
        title: Text(
          _title(kind),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: 18.5,
                fontWeight: FontWeight.w700,
                letterSpacing: -.14,
              ),
        ),
        actions: [
          IconButton(
            tooltip: period.customRange ? '重新选择时间段' : '选择分析周期',
            onPressed: () => _pickPeriod(context),
            icon: const Icon(QingheIcons.calendar),
          ),
          Semantics(
            button: true,
            label: '打开超级工作台',
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => Navigator.push(
                context,
                QinghePageRoute(
                  builder: (_) => DeepDiveAnalyticsPage(
                    initialStart: period.start,
                    initialEnd: period.end,
                    initialSection: _deepDiveSection(kind),
                  ),
                ),
              ),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(QingheIcons.data_exploration_rounded, size: 18),
                    SizedBox(height: 1),
                    Text(
                      '工作台',
                      style: TextStyle(
                        fontSize: 10.2,
                        height: 1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(10, 1, 10, 96),
        children: [
          ..._content(context, store, snapshot),
        ],
      ),
    );
  }

  Future<void> _pickPeriod(BuildContext context) async {
    AnalyticsPeriod? nextPeriod;
    if (period.customRange) {
      final range = await showQingheDateRangePicker(
        context: context,
        initialStart: period.start,
        initialEnd: DateTime(period.end.year, period.end.month, period.end.day),
        title: '重新选择分析时间段',
      );
      if (range != null) {
        nextPeriod = AnalyticsPeriod.customRange(range.start, range.end);
      }
    } else {
      final picked = await showQingheAnalyticsPeriodPicker(
        context: context,
        initialAnchor: period.anchor,
        kind: period.kind,
        useCustomAccountingCalendar: period.useCustomAccountingCalendar,
        accountingCycleStartDay: period.accountingCycleStartDay,
        fiscalYearStartMonth: period.fiscalYearStartMonth,
      );
      if (picked != null) {
        nextPeriod = AnalyticsPeriod.fromAnchor(
          period.kind,
          picked,
          useCustomAccountingCalendar: period.useCustomAccountingCalendar,
          accountingCycleStartDay: period.accountingCycleStartDay,
          fiscalYearStartMonth: period.fiscalYearStartMonth,
        );
      }
    }
    if (nextPeriod == null || !context.mounted) return;
    Navigator.pushReplacement(
      context,
      QinghePageRoute(
        builder: (_) => AnalyticsDetailPage(
          kind: kind,
          period: nextPeriod!,
        ),
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    dynamic store,
    AnalyticsSnapshot snapshot,
  ) {
    switch (kind) {
      case AnalyticsDetailKind.trend:
        return [
          _PremiumTrendView(snapshot: snapshot, store: store),
        ];
      case AnalyticsDetailKind.expense:
        return [
          _PremiumExpenseView(snapshot: snapshot, store: store),
        ];
      case AnalyticsDetailKind.income:
        return [
          _PremiumIncomeView(snapshot: snapshot, store: store),
        ];
      case AnalyticsDetailKind.cashFlow:
        return [
          _PremiumCashFlowView(snapshot: snapshot),
        ];
      case AnalyticsDetailKind.savings:
        return [
          _PremiumSavingsView(snapshot: snapshot),
        ];
      case AnalyticsDetailKind.pace:
        return [
          _PremiumPaceView(snapshot: snapshot),
        ];
      case AnalyticsDetailKind.heatmap:
        return [
          _PremiumCalendarView(snapshot: snapshot),
        ];
      case AnalyticsDetailKind.categories:
        return [
          _PremiumCategoryView(snapshot: snapshot, store: store),
        ];
      case AnalyticsDetailKind.wallets:
        return [
          _PremiumWalletView(snapshot: snapshot),
        ];
      case AnalyticsDetailKind.budgets:
        return [
          _PremiumBudgetView(snapshot: snapshot),
        ];
      case AnalyticsDetailKind.reimbursements:
        return [
          _PremiumReimbursementView(snapshot: snapshot, store: store),
        ];
      case AnalyticsDetailKind.goals:
        return [
          _PremiumGoalsView(
            snapshot: snapshot,
            goals: store.goals as List<Goal>,
          ),
        ];
      case AnalyticsDetailKind.insights:
        return [
          _PremiumInsightsView(snapshot: snapshot),
        ];
    }
  }

  List<Widget> _trendContent(
    BuildContext context,
    dynamic store,
    AnalyticsSnapshot snapshot,
  ) {
    AnalyticsSeriesPoint? peakIncome;
    AnalyticsSeriesPoint? peakExpense;
    for (final point in snapshot.series) {
      if (peakIncome == null || point.income > peakIncome.income) {
        peakIncome = point;
      }
      if (peakExpense == null || point.expense > peakExpense.expense) {
        peakExpense = point;
      }
    }
    if (peakIncome?.income == 0) peakIncome = null;
    if (peakExpense?.expense == 0) peakExpense = null;
    final days = max(1, snapshot.period.calendarDays);
    final entries = _periodEntries(store.entries, snapshot.period)
        .where(
          (entry) =>
              entry.type == EntryType.expense ||
              (entry.type == EntryType.income && !entry.isRefund),
        )
        .toList(growable: false);

    return [
      _TrendDetailHero(snapshot: snapshot),
      const _DetailSectionHeader(title: '收支走势', unit: '收入与支出'),
      AnalyticsSurfaceCard(
        radius: 18,
        padding: const EdgeInsets.fromLTRB(9, 8, 9, 5),
        child: Column(
          children: [
            Row(
              children: [
                const _TrendLegend(
                  label: '收入',
                  color: AnalyticsPalette.income,
                ),
                const SizedBox(width: 12),
                const _TrendLegend(
                  label: '支出',
                  color: AnalyticsPalette.expense,
                ),
                const Spacer(),
                Text(
                  '轻点曲线查看节点',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 10.1,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            InteractiveTrendChart(
              series: snapshot.series,
              height: 184,
            ),
          ],
        ),
      ),
      const _DetailSectionHeader(title: '阶段概览'),
      _TrendComparisonPanel(snapshot: snapshot),
      const _DetailSectionHeader(title: '关键节点'),
      _TrendNodeGrid(
        peakIncome: peakIncome,
        peakExpense: peakExpense,
        averageIncome: snapshot.income ~/ days,
        averageExpense: snapshot.netExpense ~/ days,
      ),
      const _DetailSectionHeader(title: '本期收支流水'),
      _EntryList(entries: entries, store: store),
    ];
  }

  static List<LedgerEntry> _periodEntries(
    List<LedgerEntry> entries,
    AnalyticsPeriod period,
  ) {
    final result = entries
        .where((entry) =>
            !entry.date.isBefore(period.start) &&
            !entry.date.isAfter(period.end) &&
            !entry.excludeFromAnalytics)
        .toList();
    result.sort((left, right) => right.date.compareTo(left.date));
    return result;
  }

  static List<AnalyticsSeriesPoint> _rollingAverage(
    List<AnalyticsSeriesPoint> series, {
    required int window,
  }) {
    if (series.isEmpty) return const <AnalyticsSeriesPoint>[];
    final result = <AnalyticsSeriesPoint>[];
    for (var index = 0; index < series.length; index++) {
      final from = max(0, index - window + 1);
      final values = series.sublist(from, index + 1);
      final expense = (values.fold<int>(0, (sum, item) => sum + item.expense) /
              values.length)
          .round();
      result.add(
        AnalyticsSeriesPoint(
          start: series[index].start,
          end: series[index].end,
          label: series[index].label,
          expense: expense,
          income: 0,
          reimbursed: 0,
        ),
      );
    }
    return result;
  }

  static List<RankedAmountDatum> _weekdayRanking(List<HeatmapDay> days) {
    const labels = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
    final totals = List<int>.filled(7, 0);
    final counts = List<int>.filled(7, 0);
    for (final day in days) {
      final index = day.date.weekday - 1;
      totals[index] += day.expense;
      if (day.expense > 0) counts[index]++;
    }
    final result = List.generate(
      7,
      (index) => RankedAmountDatum(
        label: labels[index],
        amount: totals[index],
        subtitle: '${counts[index]} 个有支出日期',
      ),
    );
    result.sort((left, right) => right.amount.compareTo(left.amount));
    return result;
  }

  static String _title(AnalyticsDetailKind kind) => switch (kind) {
        AnalyticsDetailKind.trend => '收支趋势',
        AnalyticsDetailKind.expense => '支出详情',
        AnalyticsDetailKind.income => '收入详情',
        AnalyticsDetailKind.cashFlow => '现金流详情',
        AnalyticsDetailKind.savings => '结余详情',
        AnalyticsDetailKind.pace => '消费节奏',
        AnalyticsDetailKind.heatmap => '支出日历',
        AnalyticsDetailKind.categories => '分类分析',
        AnalyticsDetailKind.wallets => '钱包分析',
        AnalyticsDetailKind.budgets => '预算分析',
        AnalyticsDetailKind.reimbursements => '报销与退款',
        AnalyticsDetailKind.goals => '储蓄目标',
        AnalyticsDetailKind.insights => '自动洞察',
      };

  static DeepDiveSection _deepDiveSection(AnalyticsDetailKind kind) =>
      switch (kind) {
        AnalyticsDetailKind.trend ||
        AnalyticsDetailKind.expense ||
        AnalyticsDetailKind.income ||
        AnalyticsDetailKind.cashFlow ||
        AnalyticsDetailKind.savings ||
        AnalyticsDetailKind.categories ||
        AnalyticsDetailKind.wallets =>
          DeepDiveSection.overview,
        AnalyticsDetailKind.pace ||
        AnalyticsDetailKind.heatmap =>
          DeepDiveSection.behavior,
        AnalyticsDetailKind.budgets ||
        AnalyticsDetailKind.reimbursements ||
        AnalyticsDetailKind.goals =>
          DeepDiveSection.risk,
        AnalyticsDetailKind.insights => DeepDiveSection.quality,
      };
}
