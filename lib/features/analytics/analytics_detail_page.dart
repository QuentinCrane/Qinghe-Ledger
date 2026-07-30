import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/qinghe_icons.dart';
import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import '../transactions/entry_editor.dart';
import 'analytics_charts.dart';
import 'domain/analytics_engine.dart';
import 'analytics_period_picker.dart';
import 'analytics_ui_components.dart';
import 'deep_dive_page.dart';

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
                fontWeight: FontWeight.w800,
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
                MaterialPageRoute(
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
      );
      if (picked != null) {
        nextPeriod = AnalyticsPeriod.fromAnchor(period.kind, picked);
      }
    }
    if (nextPeriod == null || !context.mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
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
          (entry) => entry.type == EntryType.expense ||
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

class _TrendDetailHero extends StatelessWidget {
  const _TrendDetailHero({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final positive = snapshot.cashFlow >= 0;
    final cashFlowColor =
        positive ? AnalyticsPalette.positive : AnalyticsPalette.expense;
    final signedCashFlow =
        '${positive ? '+' : '-'}${moneyText(snapshot.cashFlow.abs())}';

    return AnalyticsSurfaceCard(
      radius: 17,
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 8),
      backgroundColor: Color.alphaBlend(
        scheme.primary.withValues(alpha: .035),
        scheme.surfaceContainerLowest,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '统计周期',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                            fontSize: 11.5,
                            height: 1,
                          ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      snapshot.period.label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontSize: 12.4,
                            height: 1,
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: cashFlowColor.withValues(alpha: .11),
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Icon(
                  QingheIcons.show_chart_rounded,
                  size: 16,
                  color: cashFlowColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            '本期净现金流',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  fontSize: 10,
                  height: 1,
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            signedCashFlow,
            maxLines: 1,
            style: TextStyle(
              color: cashFlowColor,
              fontSize: 24.5,
              height: 1,
              fontWeight: FontWeight.w900,
              letterSpacing: -.8,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: .52),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _TrendHeroMetric(
                  label: '收入',
                  value: moneyText(snapshot.income),
                  color: AnalyticsPalette.income,
                ),
              ),
              const _TrendHeroDivider(),
              Expanded(
                child: _TrendHeroMetric(
                  label: '净支出',
                  value: moneyText(snapshot.netExpense),
                  color: AnalyticsPalette.expense,
                ),
              ),
              const _TrendHeroDivider(),
              Expanded(
                child: _TrendHeroMetric(
                  label: '净结余率',
                  value: snapshot.savingsRateDisplay,
                  color: cashFlowColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrendHeroMetric extends StatelessWidget {
  const _TrendHeroMetric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  fontSize: 10.1,
                  height: 1,
                ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: TextStyle(
                color: color,
                fontSize: 12,
                height: 1,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TrendHeroDivider extends StatelessWidget {
  const _TrendHeroDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 29,
      color: Theme.of(context)
          .colorScheme
          .outlineVariant
          .withValues(alpha: .55),
    );
  }
}

class _TrendLegend extends StatelessWidget {
  const _TrendLegend({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                fontSize: 10.6,
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

class _TrendComparisonPanel extends StatelessWidget {
  const _TrendComparisonPanel({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final maximum = max(1, max(snapshot.income, snapshot.netExpense));
    final scheme = Theme.of(context).colorScheme;
    return AnalyticsSurfaceCard(
      radius: 21,
      padding: const EdgeInsets.fromLTRB(13, 12, 13, 12),
      child: Column(
        children: [
          _TrendAmountBar(
            label: '收入',
            value: snapshot.income,
            ratio: snapshot.income / maximum,
            color: AnalyticsPalette.income,
          ),
          const SizedBox(height: 8),
          _TrendAmountBar(
            label: '净支出',
            value: snapshot.netExpense,
            ratio: snapshot.netExpense / maximum,
            color: AnalyticsPalette.expense,
          ),
          const SizedBox(height: 8),
          Container(
            height: 1,
            color: scheme.outlineVariant.withValues(alpha: .5),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  snapshot.cashFlow >= 0
                      ? '本期收入覆盖支出后仍有结余'
                      : '本期支出高于收入，形成现金流缺口',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 11,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${snapshot.cashFlow >= 0 ? '+' : '-'}${moneyText(snapshot.cashFlow.abs())}',
                style: TextStyle(
                  color: snapshot.cashFlow >= 0
                      ? AnalyticsPalette.positive
                      : AnalyticsPalette.expense,
                  fontSize: 14,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrendAmountBar extends StatelessWidget {
  const _TrendAmountBar({
    required this.label,
    required this.value,
    required this.ratio,
    required this.color,
  });

  final String label;
  final int value;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const Spacer(),
            Text(
              moneyText(value),
              style: TextStyle(
                color: color,
                fontSize: 13,
                height: 1,
                fontWeight: FontWeight.w900,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: SizedBox(
            height: 7,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: scheme.surfaceContainerHighest.withValues(alpha: .72),
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: ratio.clamp(0.0, 1.0).toDouble(),
                    child: ColoredBox(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _TrendNodeGrid extends StatelessWidget {
  const _TrendNodeGrid({
    required this.peakIncome,
    required this.peakExpense,
    required this.averageIncome,
    required this.averageExpense,
  });

  final AnalyticsSeriesPoint? peakIncome;
  final AnalyticsSeriesPoint? peakExpense;
  final int averageIncome;
  final int averageExpense;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 9,
      mainAxisSpacing: 9,
      childAspectRatio: 1.75,
      children: [
        _TrendNodeTile(
          label: '收入峰值',
          value: peakIncome == null ? '—' : moneyText(peakIncome!.income),
          subtitle: peakIncome == null ? '暂无收入' : peakIncome!.label,
          color: AnalyticsPalette.income,
          icon: QingheIcons.trending_up_rounded,
        ),
        _TrendNodeTile(
          label: '支出峰值',
          value: peakExpense == null ? '—' : moneyText(peakExpense!.expense),
          subtitle: peakExpense == null ? '暂无支出' : peakExpense!.label,
          color: AnalyticsPalette.expense,
          icon: QingheIcons.trending_down_rounded,
        ),
        _TrendNodeTile(
          label: '日均收入',
          value: moneyText(averageIncome),
          subtitle: '按周期自然日计算',
          color: AnalyticsPalette.income,
          icon: QingheIcons.income,
        ),
        _TrendNodeTile(
          label: '日均净支出',
          value: moneyText(averageExpense),
          subtitle: '已扣除报销与退款',
          color: AnalyticsPalette.expense,
          icon: QingheIcons.expense,
        ),
      ],
    );
  }
}

class _TrendNodeTile extends StatelessWidget {
  const _TrendNodeTile({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.icon,
  });

  final String label;
  final String value;
  final String subtitle;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnalyticsSurfaceCard(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(11, 10, 10, 9),
      showShadow: false,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 29,
            height: 29,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .11),
              borderRadius: BorderRadius.circular(9),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontSize: 10.0,
                        height: 1,
                      ),
                ),
                const SizedBox(height: 4),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: TextStyle(
                      color: color,
                      fontSize: 13,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 10.5,
                        height: 1,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailHero extends StatelessWidget {
  const _DetailHero({required this.kind, required this.snapshot});

  final AnalyticsDetailKind kind;
  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final data = switch (kind) {
      AnalyticsDetailKind.trend => (
          '收支变化',
          snapshot.cashFlow,
          snapshot.cashFlow >= 0
              ? AnalyticsPalette.positive
              : AnalyticsPalette.expense
        ),
      AnalyticsDetailKind.expense => (
          '原始支出',
          snapshot.expense,
          AnalyticsPalette.expense
        ),
      AnalyticsDetailKind.income => (
          '普通收入',
          snapshot.income,
          AnalyticsPalette.income
        ),
      AnalyticsDetailKind.cashFlow => (
          '净现金流',
          snapshot.cashFlow,
          snapshot.cashFlow >= 0
              ? AnalyticsPalette.positive
              : AnalyticsPalette.expense
        ),
      AnalyticsDetailKind.savings => (
          '净结余',
          snapshot.cashFlow,
          snapshot.cashFlow >= 0
              ? AnalyticsPalette.positive
              : AnalyticsPalette.expense
        ),
      AnalyticsDetailKind.reimbursements => (
          '已扣回',
          snapshot.reimbursed,
          AnalyticsPalette.reimbursement
        ),
      _ => ('统计周期', snapshot.netExpense, Theme.of(context).colorScheme.primary),
    };
    return GlassPanel(
      radius: 16,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  data.$1,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 11.2,
                        height: 1,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 3),
                MoneyText(
                  data.$2,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontSize: 23,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.7,
                        color: data.$3,
                      ),
                ),
                const SizedBox(height: 3),
                Text(
                  snapshot.period.label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 10,
                        height: 1,
                      ),
                ),
              ],
            ),
          ),
          Container(
            width: 35,
            height: 35,
            decoration: BoxDecoration(
              color: data.$3.withValues(alpha: .13),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(_icon(kind), color: data.$3, size: 17),
          ),
        ],
      ),
    );
  }

  static IconData _icon(AnalyticsDetailKind kind) => switch (kind) {
        AnalyticsDetailKind.trend => QingheIcons.show_chart_rounded,
        AnalyticsDetailKind.expense => QingheIcons.expense,
        AnalyticsDetailKind.income => QingheIcons.income,
        AnalyticsDetailKind.cashFlow => QingheIcons.transfer,
        AnalyticsDetailKind.savings => QingheIcons.savings,
        AnalyticsDetailKind.pace => QingheIcons.gauge,
        AnalyticsDetailKind.heatmap => QingheIcons.calendar,
        AnalyticsDetailKind.categories => QingheIcons.donut,
        AnalyticsDetailKind.wallets => QingheIcons.wallet,
        AnalyticsDetailKind.budgets => QingheIcons.calculator,
        AnalyticsDetailKind.reimbursements => QingheIcons.repeat,
        AnalyticsDetailKind.goals => QingheIcons.target,
        AnalyticsDetailKind.insights => QingheIcons.lightbulb,
      };
}

class _PaceSummaryCard extends StatelessWidget {
  const _PaceSummaryCard({
    required this.snapshot,
    required this.period,
    required this.onPeriodTap,
  });

  final AnalyticsSnapshot snapshot;
  final AnalyticsPeriod period;
  final VoidCallback onPeriodTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnalyticsSurfaceCard(
      radius: 16,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('统计周期', style: Theme.of(context).textTheme.labelSmall),
                    const SizedBox(height: 3),
                    InkWell(
                      onTap: onPeriodTap,
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              period.label,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w900),
                            ),
                            const SizedBox(width: 3),
                            Icon(
                              QingheIcons.chevron_down,
                              size: 14,
                              color: scheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('净支出', style: Theme.of(context).textTheme.labelSmall),
                  const SizedBox(height: 2),
                  Text(
                    moneyText(snapshot.netExpense),
                    style: const TextStyle(
                      color: AnalyticsPalette.positive,
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(11),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _PaceMetricCell(
                        label: '日均支出',
                        value: moneyText(snapshot.averageDailyExpense),
                      ),
                    ),
                    Container(width: 1, height: 43, color: scheme.outlineVariant),
                    Expanded(
                      child: _PaceMetricCell(
                        label: '单笔中位数',
                        value: moneyText(snapshot.medianExpense),
                      ),
                    ),
                  ],
                ),
                Divider(height: 1, color: scheme.outlineVariant),
                Row(
                  children: [
                    Expanded(
                      child: _PaceMetricCell(
                        label: '无支出日',
                        value: '${snapshot.noSpendDays} 天',
                      ),
                    ),
                    Container(width: 1, height: 43, color: scheme.outlineVariant),
                    Expanded(
                      child: _PaceMetricCell(
                        label: '波动系数',
                        value: snapshot.expenseVolatility.toStringAsFixed(2),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaceMetricCell extends StatelessWidget {
  const _PaceMetricCell({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 43,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w900,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailSectionHeader extends StatelessWidget {
  const _DetailSectionHeader({required this.title, this.unit});

  final String title;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 9, 2, 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 17.0,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
            ),
          ),
          if (unit != null)
            Text(unit!, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _PaceMetrics extends StatelessWidget {
  const _PaceMetrics({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 7) / 2;
        return Wrap(
          spacing: 7,
          runSpacing: 7,
          children: [
            SizedBox(
              width: width,
              child: _PaceMetricTile(
                label: '日均支出',
                value: moneyText(snapshot.averageDailyExpense),
                icon: QingheIcons.calendar,
              ),
            ),
            SizedBox(
              width: width,
              child: _PaceMetricTile(
                label: '单笔中位数',
                value: moneyText(snapshot.medianExpense),
                icon: QingheIcons.scales,
              ),
            ),
            SizedBox(
              width: width,
              child: _PaceMetricTile(
                label: '无支出日',
                value: '${snapshot.noSpendDays} 天',
                icon: QingheIcons.calendarCheck,
              ),
            ),
            SizedBox(
              width: width,
              child: _PaceMetricTile(
                label: '波动系数',
                value: snapshot.expenseVolatility.toStringAsFixed(2),
                icon: QingheIcons.chartLine,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _PaceMetricTile extends StatelessWidget {
  const _PaceMetricTile({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnalyticsSurfaceCard(
      radius: 14,
      padding: const EdgeInsets.fromLTRB(9, 8, 9, 8),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: .09),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 15, color: scheme.primary),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14.2,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 10.3,
                    height: 1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SavingsPanel extends StatelessWidget {
  const _SavingsPanel({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final rate = snapshot.savingsRate;
    return GlassPanel(
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                  child: Text('净结余率',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w900))),
              Text(snapshot.savingsRateDisplay,
                  style: const TextStyle(
                      fontWeight: FontWeight.w900, fontSize: 22)),
            ],
          ),
          const SizedBox(height: 8),
          ProgressBar(value: rate.clamp(0.0, 1.0)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: _MiniValue(label: '收入', value: snapshot.income)),
              Expanded(
                  child: _MiniValue(label: '净支出', value: snapshot.netExpense)),
              Expanded(
                  child: _MiniValue(label: '净结余', value: snapshot.cashFlow)),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniValue extends StatelessWidget {
  const _MiniValue({required this.label, required this.value});
  final String label;
  final int value;
  @override
  Widget build(BuildContext context) => Column(
        children: [
          Text(label, style: Theme.of(context).textTheme.labelSmall),
          Text(moneyText(value),
              style: const TextStyle(fontWeight: FontWeight.w900)),
        ],
      );
}

class _CategoryRankHeader extends StatelessWidget {
  const _CategoryRankHeader();

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w700,
        );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        children: [
          Expanded(flex: 34, child: Text('类别', style: style)),
          Expanded(flex: 28, child: Text('金额 / 笔数', style: style)),
          Expanded(flex: 21, child: Text('笔均金额', style: style)),
          Expanded(
            flex: 17,
            child: Text('环比', textAlign: TextAlign.end, style: style),
          ),
        ],
      ),
    );
  }
}

class _CategoryList extends StatefulWidget {
  const _CategoryList({
    required this.categories,
    required this.period,
    required this.store,
  });

  final List<CategoryAnalytics> categories;
  final AnalyticsPeriod period;
  final dynamic store;

  @override
  State<_CategoryList> createState() => _CategoryListState();
}

class _CategoryListState extends State<_CategoryList> {
  int? expandedIndex;

  @override
  Widget build(BuildContext context) {
    if (widget.categories.isEmpty) {
      return const AnalyticsSurfaceCard(child: Text('暂无分类数据。'));
    }
    return Column(
      key: const ValueKey('category-rank-list'),
      children: List.generate(widget.categories.length, (index) {
        final item = widget.categories[index];
        final expanded = expandedIndex == index;
        final color = analyticsCategoryColor(item, index);
        final category = widget.store.categoryById(item.categoryId);
        return Padding(
          padding: const EdgeInsets.only(bottom: 6),
          child: AnalyticsSurfaceCard(
            padding: const EdgeInsets.fromLTRB(7, 6, 7, 6),
            radius: 13,
            onTap: () => setState(
              () => expandedIndex = expanded ? null : index,
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 34,
                      child: Row(
                        children: [
                          Container(
                            width: 25,
                            height: 25,
                            decoration: BoxDecoration(
                              color: color.withValues(alpha: .12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            alignment: Alignment.center,
                            child: Icon(
                              QingheIconCatalog.fromStoredName(
                                category?.icon ?? item.categoryId,
                              ),
                              size: 14,
                              color: color,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text(
                              item.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 28,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              moneyText(item.amount),
                              style: const TextStyle(
                                fontSize: 10.4,
                                fontWeight: FontWeight.w800,
                                fontFeatures: [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                          Text(
                            '${item.count}笔',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      flex: 21,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          moneyText(item.average),
                          style: const TextStyle(
                            fontSize: 12.2,
                            fontWeight: FontWeight.w700,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 17,
                      child: Text(
                        _changeText(item),
                        textAlign: TextAlign.end,
                        maxLines: 1,
                        style: TextStyle(
                          color: _changeColor(item),
                          fontSize: 10.6,
                          fontWeight: FontWeight.w900,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                AnimatedSize(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  child: !expanded
                      ? const SizedBox.shrink()
                      : Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: FilledButton.icon(
                              onPressed: () => _showEntries(context, item),
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(0, 27),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 4,
                                ),
                                visualDensity: VisualDensity.compact,
                              ),
                              icon: const Icon(
                                QingheIcons.receipt_long_outlined,
                                size: 14,
                              ),
                              label: const Text('查看相关流水'),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  static String _changeText(CategoryAnalytics item) {
    final rate = item.changeRate;
    if (rate == null) return '新增';
    if (rate.abs() < .0005) return '0%';
    return '${rate > 0 ? '+' : ''}${(rate * 100).toStringAsFixed(0)}%';
  }

  static Color _changeColor(CategoryAnalytics item) {
    final rate = item.changeRate;
    if (rate == null || rate > 0) return AnalyticsPalette.expense;
    if (rate < 0) return AnalyticsPalette.positive;
    return Colors.grey;
  }

  void _showEntries(BuildContext context, CategoryAnalytics item) {
    final entries = AnalyticsDetailPage._periodEntries(
      widget.store.entries as List<LedgerEntry>,
      widget.period,
    ).where((entry) => entry.categoryId == item.categoryId).toList();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            0,
            16,
            16 + MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * .72,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.name}相关流水',
                  style: Theme.of(sheetContext)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: SingleChildScrollView(
                    child: _EntryList(entries: entries, store: widget.store),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EntryList extends StatelessWidget {
  const _EntryList({required this.entries, required this.store});
  final List<LedgerEntry> entries;
  final dynamic store;
  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const GlassPanel(child: Text('暂无符合条件的流水。'));
    return GlassPanel(
      padding: const EdgeInsets.all(4),
      child: Column(
        children: entries
            .take(30)
            .map((entry) => EntryTile(
                  entry: entry,
                  categoryName:
                      store.categoryById(entry.categoryId)?.name ?? '未分类',
                  walletName: store.walletById(entry.walletId)?.name ?? '未知钱包',
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => EntryEditorPage(existing: entry))),
                ))
            .toList(),
      ),
    );
  }
}

class _BudgetDetailCard extends StatelessWidget {
  const _BudgetDetailCard({required this.row});
  final BudgetAnalytics row;
  @override
  Widget build(BuildContext context) {
    final color = row.isOverBudget
        ? AnalyticsPalette.expense
        : row.isForecastOverBudget
            ? AnalyticsPalette.warning
            : AnalyticsPalette.positive;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Expanded(
                  child: Text(row.budget.name,
                      style: const TextStyle(fontWeight: FontWeight.w900))),
              Text('${(row.spentRatio * 100).toStringAsFixed(0)}%',
                  style: TextStyle(color: color, fontWeight: FontWeight.w900)),
            ]),
            const SizedBox(height: 10),
            ProgressBar(value: row.spentRatio, color: color),
            const SizedBox(height: 10),
            Text(
                '已用 ${moneyText(row.spent)} / ${moneyText(row.budget.totalAmount)}'),
            Text(
              '预测 ${moneyText(row.forecast)} · ${row.forecastMethod}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _ReimbursementSummary extends StatelessWidget {
  const _ReimbursementSummary({required this.snapshot});
  final AnalyticsSnapshot snapshot;
  @override
  Widget build(BuildContext context) => GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.8,
        children: [
          StatCard(
              label: '已扣回',
              value: moneyText(snapshot.reimbursed),
              icon: QingheIcons.repeat),
          StatCard(
              label: '待报销',
              value: moneyText(snapshot.pendingReimbursement),
              icon: QingheIcons.clock),
        ],
      );
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal});
  final Goal goal;
  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final currentAmount = store.goalCurrentAmount(goal);
    final ratio =
        goal.targetAmount <= 0 ? 0.0 : currentAmount / goal.targetAmount;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassPanel(
        child: Column(
          children: [
            Row(children: [
              Icon(iconFromName(goal.icon), color: Color(goal.color)),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(goal.name,
                      style: const TextStyle(fontWeight: FontWeight.w900))),
              Text('${(ratio * 100).clamp(0, 999).toStringAsFixed(0)}%'),
            ]),
            const SizedBox(height: 10),
            ProgressBar(value: ratio, color: Color(goal.color)),
            const SizedBox(height: 8),
            Align(
                alignment: Alignment.centerLeft,
                child: Text(
                    '${moneyText(currentAmount)} / ${moneyText(goal.targetAmount)}')),
          ],
        ),
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.insight});
  final FinancialInsight insight;
  @override
  Widget build(BuildContext context) {
    final color = switch (insight.tone) {
      InsightTone.positive => AnalyticsPalette.positive,
      InsightTone.warning => AnalyticsPalette.warning,
      InsightTone.danger => AnalyticsPalette.expense,
      InsightTone.neutral => Theme.of(context).colorScheme.primary,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GlassPanel(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
                backgroundColor: color.withValues(alpha: .14),
                child: Icon(QingheIcons.lightbulb, color: color)),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(insight.title,
                      style: const TextStyle(fontWeight: FontWeight.w900)),
                  const SizedBox(height: 4),
                  Text(insight.detail),
                ])),
          ],
        ),
      ),
    );
  }
}

class _PremiumSectionTitle extends StatelessWidget {
  const _PremiumSectionTitle({
    required this.title,
    this.trailing,
    this.top = 12,
  });

  final String title;
  final Widget? trailing;
  final double top;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(2, top, 2, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 15.8,
                    height: 1,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.2,
                  ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class _PremiumHero extends StatelessWidget {
  const _PremiumHero({
    required this.eyebrow,
    required this.amount,
    required this.period,
    required this.color,
    required this.icon,
    this.subtitle,
  });

  final String eyebrow;
  final String amount;
  final String period;
  final Color color;
  final IconData icon;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnalyticsSurfaceCard(
      radius: 17,
      padding: const EdgeInsets.fromLTRB(12, 10, 11, 10),
      backgroundColor: Color.alphaBlend(
        color.withValues(alpha: .035),
        scheme.surfaceContainerLowest,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  eyebrow,
                  style: TextStyle(
                    color: color,
                    fontSize: 10.6,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  amount,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: color,
                    fontSize: 28.0,
                    height: .98,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.75,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Text(
                      period,
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 10,
                        height: 1,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          subtitle!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 11.2,
                            height: 1,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          Container(
            width: 46,
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .10),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 23),
          ),
        ],
      ),
    );
  }
}

class _PremiumMetricGrid extends StatelessWidget {
  const _PremiumMetricGrid({required this.items});

  final List<_PremiumMetricData> items;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 1.48,
      ),
      itemBuilder: (context, index) => _PremiumMetricTile(data: items[index]),
    );
  }
}

class _PremiumMetricData {
  const _PremiumMetricData({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.note,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final String? note;
}

class _PremiumMetricTile extends StatelessWidget {
  const _PremiumMetricTile({required this.data});

  final _PremiumMetricData data;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnalyticsSurfaceCard(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(12, 11, 11, 10),
      showShadow: false,
      backgroundColor: Color.alphaBlend(
        data.color.withValues(alpha: .03),
        scheme.surfaceContainerLowest,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: data.color.withValues(alpha: .11),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(data.icon, size: 18, color: data.color),
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              data.value,
              style: const TextStyle(
                fontSize: 20.0,
                height: 1,
                fontWeight: FontWeight.w900,
                letterSpacing: -.25,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 3),
          Row(
            children: [
              Expanded(
                child: Text(
                  data.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 12.2,
                    height: 1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              if (data.note != null)
                Text(
                  data.note!,
                  style: TextStyle(
                    color: data.color,
                    fontSize: 10.8,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PremiumNotice extends StatelessWidget {
  const _PremiumNotice({
    required this.title,
    required this.message,
    required this.color,
    this.icon = QingheIcons.leaf,
  });

  final String title;
  final String message;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 9, 10, 9),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          color.withValues(alpha: .07),
          scheme.surfaceContainerLowest,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: .14)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontSize: 11.2,
                    height: 1,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  message,
                  style: TextStyle(
                    color: scheme.onSurfaceVariant,
                    fontSize: 10.1,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumLegend extends StatelessWidget {
  const _PremiumLegend({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 10.3,
            height: 1,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _PremiumEntryList extends StatelessWidget {
  const _PremiumEntryList({required this.entries, required this.store});

  final List<LedgerEntry> entries;
  final dynamic store;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) {
      return const EmptyState(
        icon: QingheIcons.transactions,
        title: '当前周期暂无流水',
        message: '切换统计周期后再查看。',
      );
    }
    return AnalyticsSurfaceCard(
      padding: EdgeInsets.zero,
      radius: 17,
      child: Column(
        children: [
          for (var index = 0; index < min(8, entries.length); index++) ...[
            _PremiumEntryRow(entry: entries[index], store: store),
            if (index < min(8, entries.length) - 1)
              Divider(
                height: 1,
                indent: 47,
                color: Theme.of(context)
                    .colorScheme
                    .outlineVariant
                    .withValues(alpha: .42),
              ),
          ],
        ],
      ),
    );
  }
}

class _PremiumEntryRow extends StatelessWidget {
  const _PremiumEntryRow({required this.entry, required this.store});

  final LedgerEntry entry;
  final dynamic store;

  @override
  Widget build(BuildContext context) {
    final income = entry.type == EntryType.income && !entry.isRefund;
    final color = income ? AnalyticsPalette.income : AnalyticsPalette.expense;
    final category = store.categoryById(entry.categoryId)?.name ?? '未分类';
    final title = entry.counterparty?.trim().isNotEmpty == true
        ? entry.counterparty!.trim()
        : entry.description.trim().isNotEmpty
            ? entry.description.trim()
            : category;
    return Padding(
      padding: const EdgeInsets.fromLTRB(9, 7, 9, 7),
      child: Row(
        children: [
          Container(
            width: 29,
            height: 29,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .10),
              shape: BoxShape.circle,
            ),
            child: Icon(
              income ? QingheIcons.income : QingheIcons.expense,
              size: 15,
              color: color,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.8,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$category · ${entry.date.month}/${entry.date.day} · ${entry.source}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 10.5,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${income ? '+' : '-'}${moneyText(entry.amount)}',
            style: TextStyle(
              color: color,
              fontSize: 11.3,
              height: 1,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

List<LedgerEntry> _premiumPeriodEntries(dynamic store, AnalyticsPeriod period) {
  final result = (store.entries as List<LedgerEntry>)
      .where(
        (entry) =>
            !entry.date.isBefore(period.start) &&
            !entry.date.isAfter(period.end) &&
            !entry.excludeFromAnalytics,
      )
      .toList(growable: false);
  final sorted = [...result]..sort((a, b) => b.date.compareTo(a.date));
  return sorted;
}

class _PremiumTrendView extends StatelessWidget {
  const _PremiumTrendView({required this.snapshot, required this.store});

  final AnalyticsSnapshot snapshot;
  final dynamic store;

  @override
  Widget build(BuildContext context) {
    final entries = _premiumPeriodEntries(store, snapshot.period)
        .where(
          (entry) =>
              entry.type == EntryType.expense ||
              (entry.type == EntryType.income && !entry.isRefund),
        )
        .toList(growable: false);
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '本期净现金流',
          amount: '${snapshot.cashFlow >= 0 ? '+' : '-'}${moneyText(snapshot.cashFlow.abs())}',
          period: snapshot.period.label,
          color: snapshot.cashFlow >= 0
              ? AnalyticsPalette.positive
              : AnalyticsPalette.expense,
          icon: QingheIcons.trend,
          subtitle: '${snapshot.transactionCount} 笔有效流水',
        ),
        const _PremiumSectionTitle(title: '收支走势'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(9, 8, 9, 4),
          child: Column(
            children: [
              const Row(
                children: [
                  _PremiumLegend(
                    label: '收入',
                    color: AnalyticsPalette.income,
                  ),
                  SizedBox(width: 11),
                  _PremiumLegend(
                    label: '支出',
                    color: AnalyticsPalette.expense,
                  ),
                ],
              ),
              const SizedBox(height: 1),
              InteractiveTrendChart(series: snapshot.series, height: 178),
            ],
          ),
        ),
        const _PremiumSectionTitle(title: '阶段概览'),
        _PremiumMetricGrid(
          items: [
            _PremiumMetricData(
              label: '收入',
              value: moneyText(snapshot.income),
              icon: QingheIcons.income,
              color: AnalyticsPalette.income,
              note: _comparisonText(snapshot.incomeComparison),
            ),
            _PremiumMetricData(
              label: '净支出',
              value: moneyText(snapshot.netExpense),
              icon: QingheIcons.expense,
              color: AnalyticsPalette.expense,
              note: _comparisonText(snapshot.netExpenseComparison),
            ),
            _PremiumMetricData(
              label: '收入峰值',
              value: moneyText(peakIncome?.income ?? 0),
              icon: QingheIcons.trendUp,
              color: AnalyticsPalette.income,
              note: peakIncome?.label,
            ),
            _PremiumMetricData(
              label: '支出峰值',
              value: moneyText(peakExpense?.expense ?? 0),
              icon: QingheIcons.trendDown,
              color: AnalyticsPalette.expense,
              note: peakExpense?.label,
            ),
          ],
        ),
        const _PremiumSectionTitle(title: '本期收支流水'),
        _PremiumEntryList(entries: entries, store: store),
      ],
    );
  }
}

class _PremiumExpenseView extends StatelessWidget {
  const _PremiumExpenseView({required this.snapshot, required this.store});

  final AnalyticsSnapshot snapshot;
  final dynamic store;

  @override
  Widget build(BuildContext context) {
    final entries = _premiumPeriodEntries(store, snapshot.period)
        .where((entry) => entry.type == EntryType.expense)
        .toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '原始支出',
          amount: moneyText(snapshot.expense),
          period: snapshot.period.label,
          color: AnalyticsPalette.expense,
          icon: QingheIcons.expense,
          subtitle: '净支出 ${moneyText(snapshot.netExpense)}',
        ),
        const _PremiumSectionTitle(title: '支出趋势'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(8, 7, 8, 4),
          child: InteractiveTrendChart(
            series: snapshot.series,
            height: 188,
            showIncome: false,
          ),
        ),
        const _PremiumSectionTitle(title: '最大支出与消费节奏'),
        _PremiumMetricGrid(
          items: [
            _PremiumMetricData(
              label: '日均支出',
              value: moneyText(snapshot.averageDailyExpense),
              icon: QingheIcons.calendar,
              color: AnalyticsPalette.expense,
            ),
            _PremiumMetricData(
              label: '单笔中位数',
              value: moneyText(snapshot.medianExpense),
              icon: QingheIcons.scales,
              color: AnalyticsPalette.warning,
            ),
            _PremiumMetricData(
              label: '无支出日',
              value: '${snapshot.noSpendDays} 天',
              icon: QingheIcons.calendarCheck,
              color: AnalyticsPalette.positive,
            ),
            _PremiumMetricData(
              label: '波动系数',
              value: snapshot.expenseVolatility.toStringAsFixed(2),
              icon: QingheIcons.wave,
              color: AnalyticsPalette.income,
            ),
          ],
        ),
        const _PremiumSectionTitle(title: '本期支出流水'),
        _PremiumEntryList(entries: entries, store: store),
      ],
    );
  }
}

class _PremiumIncomeView extends StatelessWidget {
  const _PremiumIncomeView({required this.snapshot, required this.store});

  final AnalyticsSnapshot snapshot;
  final dynamic store;

  @override
  Widget build(BuildContext context) {
    final entries = _premiumPeriodEntries(store, snapshot.period)
        .where((entry) => entry.type == EntryType.income && !entry.isRefund)
        .toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '普通收入',
          amount: moneyText(snapshot.income),
          period: snapshot.period.label,
          color: AnalyticsPalette.income,
          icon: QingheIcons.income,
          subtitle: '${entries.length} 笔收入',
        ),
        const _PremiumSectionTitle(title: '收入趋势'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(8, 7, 8, 4),
          child: InteractiveTrendChart(
            series: snapshot.series,
            height: 188,
            showExpense: false,
          ),
        ),
        const _PremiumSectionTitle(title: '收入质量'),
        _PremiumMetricGrid(
          items: [
            _PremiumMetricData(
              label: '收入笔数',
              value: '${entries.length} 笔',
              icon: QingheIcons.transactions,
              color: AnalyticsPalette.income,
            ),
            _PremiumMetricData(
              label: '现金回流',
              value: moneyText(snapshot.reimbursed),
              icon: QingheIcons.repeat,
              color: AnalyticsPalette.reimbursement,
            ),
            _PremiumMetricData(
              label: '本期结余',
              value: moneyText(snapshot.cashFlow),
              icon: QingheIcons.savings,
              color: snapshot.cashFlow >= 0
                  ? AnalyticsPalette.positive
                  : AnalyticsPalette.expense,
            ),
            _PremiumMetricData(
              label: '结余率',
              value: snapshot.savingsRateDisplay,
              icon: QingheIcons.donut,
              color: AnalyticsPalette.positive,
            ),
          ],
        ),
        const _PremiumSectionTitle(title: '收入来源流水'),
        _PremiumEntryList(entries: entries, store: store),
      ],
    );
  }
}

class _PremiumCashFlowView extends StatelessWidget {
  const _PremiumCashFlowView({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final positive = snapshot.cashFlow >= 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '净现金流',
          amount: '${positive ? '+' : '-'}${moneyText(snapshot.cashFlow.abs())}',
          period: snapshot.period.label,
          color: positive ? AnalyticsPalette.positive : AnalyticsPalette.expense,
          icon: QingheIcons.transfer,
          subtitle: positive ? '本期保持净流入' : '本期存在现金流缺口',
        ),
        const _PremiumSectionTitle(title: '现金流桥'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(7, 8, 7, 5),
          child: CashFlowBridgeChart(
            income: snapshot.income,
            expense: snapshot.expense,
            reimbursed: snapshot.reimbursed,
            height: 176,
          ),
        ),
        const _PremiumSectionTitle(title: '累计现金流'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(7, 7, 7, 4),
          child: CumulativeCashFlowChart(
            series: snapshot.series,
            height: 184,
          ),
        ),
        const SizedBox(height: 9),
        _PremiumNotice(
          title: positive ? '现金流正在恢复' : '优先核对大额支出',
          message: positive
              ? '普通收入和报销回流已经覆盖本期支出，建议继续观察结余是否稳定。'
              : '当前净流出较明显，建议检查大额支出、退款匹配和待报销流水。',
          color: positive ? AnalyticsPalette.positive : AnalyticsPalette.expense,
        ),
      ],
    );
  }
}

class _PremiumSavingsView extends StatelessWidget {
  const _PremiumSavingsView({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final positive = snapshot.cashFlow >= 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '净结余',
          amount: '${positive ? '+' : '-'}${moneyText(snapshot.cashFlow.abs())}',
          period: snapshot.period.label,
          color: positive ? AnalyticsPalette.positive : AnalyticsPalette.expense,
          icon: QingheIcons.savings,
          subtitle: '净结余率 ${snapshot.savingsRateDisplay}',
        ),
        const _PremiumSectionTitle(title: '结余能力'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
          child: Row(
            children: [
              SizedBox(
                width: 118,
                height: 118,
                child: CustomPaint(
                  painter: _PremiumSavingsRingPainter(
                    value: snapshot.savingsRateDefined
                        ? snapshot.savingsRate.clamp(0.0, 1.0).toDouble()
                        : 0,
                    color: AnalyticsPalette.positive,
                    trackColor: Theme.of(context)
                        .colorScheme
                        .surfaceContainerHighest,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          snapshot.savingsRateDisplay,
                          style: const TextStyle(
                            fontSize: 24,
                            height: 1,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '净结余率',
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                            fontSize: 10.5,
                            height: 1,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    _PremiumAmountLine(
                      label: '收入',
                      value: moneyText(snapshot.income),
                      color: AnalyticsPalette.income,
                    ),
                    _PremiumAmountLine(
                      label: '净支出',
                      value: moneyText(snapshot.netExpense),
                      color: AnalyticsPalette.expense,
                    ),
                    _PremiumAmountLine(
                      label: '结余',
                      value: moneyText(snapshot.cashFlow),
                      color: positive
                          ? AnalyticsPalette.positive
                          : AnalyticsPalette.expense,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const _PremiumSectionTitle(title: '累计结余变化'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(7, 7, 7, 4),
          child: CumulativeCashFlowChart(
            series: snapshot.series,
            height: 184,
          ),
        ),
        const SizedBox(height: 9),
        _PremiumNotice(
          title: positive ? '本期结余能力稳定' : '本期结余承压',
          message: positive
              ? '当前收入能够覆盖净支出，月末储蓄空间相对充足。'
              : '净支出已经超过普通收入，需要结合报销和退款回流重新检查。',
          color: positive ? AnalyticsPalette.positive : AnalyticsPalette.expense,
        ),
      ],
    );
  }
}

class _PremiumAmountLine extends StatelessWidget {
  const _PremiumAmountLine({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 12.2,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumSavingsRingPainter extends CustomPainter {
  const _PremiumSavingsRingPainter({
    required this.value,
    required this.color,
    required this.trackColor,
  });

  final double value;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2 - 9;
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(
      rect,
      0,
      pi * 2,
      false,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      rect,
      -pi / 2,
      pi * 2 * value,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PremiumSavingsRingPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor;
}

String _comparisonText(AmountComparison comparison) {
  final rate = comparison.changeRate;
  if (rate == null) return comparison.current == 0 ? '持平' : '新增';
  if (rate.abs() < .001) return '持平';
  return '${rate > 0 ? '+' : ''}${(rate * 100).toStringAsFixed(0)}%';
}

class _PremiumPaceView extends StatelessWidget {
  const _PremiumPaceView({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final rolling = _premiumRollingAverage(snapshot.series, 3);
    final weekday = _premiumWeekdayRanking(snapshot.heatmap);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '统计周期',
          amount: moneyText(snapshot.netExpense),
          period: snapshot.period.label,
          color: AnalyticsPalette.positive,
          icon: QingheIcons.gauge,
          subtitle: '净支出',
        ),
        const _PremiumSectionTitle(title: '消费节奏'),
        _PremiumMetricGrid(
          items: [
            _PremiumMetricData(
              label: '日均支出',
              value: moneyText(snapshot.averageDailyExpense),
              icon: QingheIcons.calendar,
              color: AnalyticsPalette.positive,
            ),
            _PremiumMetricData(
              label: '单笔中位数',
              value: moneyText(snapshot.medianExpense),
              icon: QingheIcons.scales,
              color: AnalyticsPalette.positive,
            ),
            _PremiumMetricData(
              label: '无支出日',
              value: '${snapshot.noSpendDays} 天',
              icon: QingheIcons.calendarCheck,
              color: AnalyticsPalette.positive,
            ),
            _PremiumMetricData(
              label: '波动系数',
              value: snapshot.expenseVolatility.toStringAsFixed(2),
              icon: QingheIcons.wave,
              color: AnalyticsPalette.positive,
            ),
          ],
        ),
        const _PremiumSectionTitle(title: '每日收支分布'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(7, 7, 7, 4),
          child: DailySpendingBarChart(
            days: snapshot.heatmap,
            height: 176,
            showIncome: false,
            showAllDays: true,
          ),
        ),
        const _PremiumSectionTitle(title: '平滑支出趋势'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(7, 7, 7, 4),
          child: InteractiveTrendChart(
            series: rolling,
            height: 176,
            showIncome: false,
          ),
        ),
        const _PremiumSectionTitle(title: '星期消费偏好'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(10, 9, 10, 8),
          child: RankedAmountBarChart(
            items: weekday,
            maxItems: 7,
            color: AnalyticsPalette.positive,
            compact: true,
            showRank: true,
            emptyText: '当前周期暂无星期消费数据',
          ),
        ),
      ],
    );
  }
}

List<AnalyticsSeriesPoint> _premiumRollingAverage(
  List<AnalyticsSeriesPoint> series,
  int window,
) {
  if (series.isEmpty) return const [];
  return List.generate(series.length, (index) {
    final from = max(0, index - window + 1);
    final values = series.sublist(from, index + 1);
    final expense =
        (values.fold<int>(0, (sum, item) => sum + item.expense) / values.length)
            .round();
    return AnalyticsSeriesPoint(
      start: series[index].start,
      end: series[index].end,
      label: series[index].label,
      expense: expense,
      income: 0,
      reimbursed: 0,
    );
  });
}

List<RankedAmountDatum> _premiumWeekdayRanking(List<HeatmapDay> days) {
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
      subtitle: '${counts[index]} 个支出日',
    ),
  );
  result.sort((a, b) => b.amount.compareTo(a.amount));
  return result;
}

class _PremiumCalendarView extends StatelessWidget {
  const _PremiumCalendarView({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final topDays = [...snapshot.heatmap]
      ..sort((a, b) => b.expense.compareTo(a.expense));
    final active = topDays.where((day) => day.expense > 0).take(3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '峰值日期',
          amount: snapshot.highestSpendDay == null
              ? '暂无支出'
              : '${snapshot.highestSpendDay!.date.month}月${snapshot.highestSpendDay!.date.day}日',
          period: snapshot.period.label,
          color: AnalyticsPalette.expense,
          icon: QingheIcons.calendar,
          subtitle: snapshot.highestSpendDay == null
              ? null
              : moneyText(snapshot.highestSpendDay!.expense),
        ),
        const _PremiumSectionTitle(title: '支出日历'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.all(10),
          child: SpendingCalendarHeatmap(
            days: snapshot.heatmap,
            firstDay: snapshot.period.start,
            lastDay: snapshot.period.end,
            initialFocusedDay: snapshot.highestSpendDay?.date ?? snapshot.period.start,
          ),
        ),
        const _PremiumSectionTitle(title: '支出 Top3 日期'),
        if (active.isEmpty)
          const EmptyState(
            icon: QingheIcons.calendarCheck,
            title: '没有支出峰值',
            message: '当前周期没有可统计的支出记录。',
          )
        else
          AnalyticsSurfaceCard(
            radius: 17,
            padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
            child: Column(
              children: [
                for (var index = 0; index < active.length; index++)
                  _PremiumRankLine(
                    rank: index + 1,
                    label: '${active[index].date.month}月${active[index].date.day}日',
                    value: moneyText(active[index].expense),
                    ratio: active.first.expense == 0
                        ? 0
                        : active[index].expense / active.first.expense,
                    color: index == 0
                        ? AnalyticsPalette.expense
                        : AnalyticsPalette.positive,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PremiumCategoryView extends StatelessWidget {
  const _PremiumCategoryView({required this.snapshot, required this.store});

  final AnalyticsSnapshot snapshot;
  final dynamic store;

  @override
  Widget build(BuildContext context) {
    final categories = snapshot.categories
        .where((item) => item.amount > 0)
        .toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(10, 9, 10, 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '分类结构',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 15.5,
                      height: 1,
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 3),
              Text(
                '${snapshot.period.label} · 净支出 ${moneyText(snapshot.netExpense)}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 10.3,
                  height: 1,
                ),
              ),
              DonutBreakdownChart(items: categories, height: 168),
            ],
          ),
        ),
        const _PremiumSectionTitle(title: '分类排行'),
        if (categories.isEmpty)
          const EmptyState(
            icon: QingheIcons.category,
            title: '暂无分类支出',
            message: '当前周期没有可统计的支出分类。',
          )
        else
          AnalyticsSurfaceCard(
            radius: 17,
            padding: const EdgeInsets.fromLTRB(8, 3, 8, 3),
            child: Column(
              children: [
                for (var index = 0; index < categories.length; index++)
                  _PremiumCategoryRankRow(
                    rank: index + 1,
                    item: categories[index],
                    color: analyticsCategoryColor(categories[index], index),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PremiumCategoryRankRow extends StatelessWidget {
  const _PremiumCategoryRankRow({
    required this.rank,
    required this.item,
    required this.color,
  });

  final int rank;
  final CategoryAnalytics item;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final rate = item.changeRate;
    final rateColor = rate != null && rate > 0
        ? AnalyticsPalette.expense
        : AnalyticsPalette.positive;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 31,
            height: 31,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .11),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$rank',
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.6,
                          height: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      moneyText(item.amount),
                      style: const TextStyle(
                        fontSize: 11.3,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.count} 笔 · 笔均 ${moneyText(item.average)}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 10.5,
                          height: 1,
                        ),
                      ),
                    ),
                    Text(
                      rate == null
                          ? '新增'
                          : '${rate >= 0 ? '+' : ''}${(rate * 100).toStringAsFixed(0)}%',
                      style: TextStyle(
                        color: rateColor,
                        fontSize: 10.5,
                        height: 1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    minHeight: 3.5,
                    value: item.share.clamp(0.0, 1.0).toDouble(),
                    color: color,
                    backgroundColor: color.withValues(alpha: .09),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumRankLine extends StatelessWidget {
  const _PremiumRankLine({
    required this.rank,
    required this.label,
    required this.value,
    required this.ratio,
    required this.color,
  });

  final int rank;
  final String label;
  final String value;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            child: Text(
              '$rank',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
            ),
          ),
          SizedBox(
            width: 62,
            child: Text(
              label,
              style: const TextStyle(fontSize: 10.4, fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                minHeight: 5,
                value: ratio.clamp(0.0, 1.0).toDouble(),
                color: color,
                backgroundColor: color.withValues(alpha: .10),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 70,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 10.8,
                fontWeight: FontWeight.w900,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumWalletView extends StatelessWidget {
  const _PremiumWalletView({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final positive = snapshot.cashFlow >= 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '本期净流量',
          amount: '${positive ? '+' : '-'}${moneyText(snapshot.cashFlow.abs())}',
          period: snapshot.period.label,
          color: positive ? AnalyticsPalette.positive : AnalyticsPalette.expense,
          icon: QingheIcons.wallet,
          subtitle: '${snapshot.wallets.length} 个钱包参与统计',
        ),
        const _PremiumSectionTitle(title: '钱包流向'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 5),
          child: WalletFlowBars(wallets: snapshot.wallets),
        ),
        const _PremiumSectionTitle(title: '当前钱包余额'),
        if (snapshot.wallets.isEmpty)
          const EmptyState(
            icon: QingheIcons.wallet,
            title: '暂无钱包数据',
            message: '创建钱包后即可查看本期流向和余额。',
          )
        else
          AnalyticsSurfaceCard(
            radius: 17,
            padding: const EdgeInsets.fromLTRB(9, 4, 9, 4),
            child: Column(
              children: [
                for (final wallet in snapshot.wallets)
                  _PremiumWalletRow(wallet: wallet),
              ],
            ),
          ),
      ],
    );
  }
}

class _PremiumWalletRow extends StatelessWidget {
  const _PremiumWalletRow({required this.wallet});

  final WalletAnalytics wallet;

  @override
  Widget build(BuildContext context) {
    final color = Color(wallet.color);
    final netColor = wallet.netFlow >= 0
        ? AnalyticsPalette.positive
        : AnalyticsPalette.expense;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 31,
            height: 31,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .11),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(QingheIcons.wallet, size: 16, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  wallet.name,
                  style: const TextStyle(
                    fontSize: 11.6,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '本期净流量 ${wallet.netFlow >= 0 ? '+' : '-'}${moneyText(wallet.netFlow.abs())}',
                  style: TextStyle(
                    color: netColor,
                    fontSize: 10.0,
                    height: 1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '余额',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 10.5,
                  height: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                moneyText(wallet.balance),
                style: const TextStyle(
                  fontSize: 11.8,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PremiumBudgetView extends StatelessWidget {
  const _PremiumBudgetView({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final riskCount = snapshot.budgets
        .where((row) => row.isOverBudget || row.isForecastOverBudget)
        .length;
    final allocated = snapshot.budgets.fold<int>(
      0,
      (sum, row) => sum + row.budget.totalAmount,
    );
    final spent = snapshot.budgets.fold<int>(0, (sum, row) => sum + row.spent);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '预算进度与预测',
          amount: moneyText(max(0, allocated - spent)),
          period: snapshot.period.label,
          color: riskCount == 0
              ? AnalyticsPalette.positive
              : AnalyticsPalette.warning,
          icon: QingheIcons.calculator,
          subtitle: riskCount == 0 ? '剩余预算' : '$riskCount 个预算需要关注',
        ),
        const _PremiumSectionTitle(title: '预算进度与预测'),
        if (snapshot.budgets.isEmpty)
          const EmptyState(
            icon: QingheIcons.calculator,
            title: '暂无活动预算',
            message: '创建预算后，这里会对比实际进度、时间进度和预计期末消耗。',
          )
        else
          Column(
            children: [
              for (final row in snapshot.budgets)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _PremiumBudgetCard(row: row),
                ),
            ],
          ),
      ],
    );
  }
}

class _PremiumBudgetCard extends StatelessWidget {
  const _PremiumBudgetCard({required this.row});

  final BudgetAnalytics row;

  @override
  Widget build(BuildContext context) {
    final over = row.isOverBudget;
    final forecastRisk = row.isForecastOverBudget;
    final color = over
        ? AnalyticsPalette.expense
        : forecastRisk
            ? AnalyticsPalette.warning
            : AnalyticsPalette.positive;
    final status = over
        ? '已超支'
        : forecastRisk
            ? '可能超支'
            : '安全';
    return AnalyticsSurfaceCard(
      radius: 17,
      padding: const EdgeInsets.fromLTRB(11, 10, 11, 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 31,
                height: 31,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  shape: BoxShape.circle,
                ),
                child: Icon(QingheIcons.calculator, size: 16, color: color),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.budget.name,
                      style: const TextStyle(
                        fontSize: 12.2,
                        height: 1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '预算 ${moneyText(row.budget.totalAmount)}',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 10.1,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: color.withValues(alpha: .22)),
                ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: color,
                    fontSize: 10.1,
                    height: 1,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _PremiumBudgetNumber(
                  label: '已用',
                  value: '${(row.spentRatio * 100).toStringAsFixed(0)}%',
                ),
              ),
              Expanded(
                child: _PremiumBudgetNumber(
                  label: '时间进度',
                  value: '${(row.elapsedRatio * 100).toStringAsFixed(0)}%',
                ),
              ),
              Expanded(
                child: _PremiumBudgetNumber(
                  label: '预计期末',
                  value: moneyText(row.forecast),
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          LayoutBuilder(
            builder: (context, constraints) {
              final marker = (row.elapsedRatio.clamp(0.0, 1.0) *
                      constraints.maxWidth)
                  .toDouble();
              return Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      minHeight: 7,
                      value:
                          row.spentRatio.clamp(0.0, 1.5).toDouble() / 1.5,
                      color: color,
                      backgroundColor: color.withValues(alpha: .10),
                    ),
                  ),
                  Positioned(
                    left: marker,
                    top: 0,
                    child: Container(
                      width: 1,
                      height: 7,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Text(
                '0%',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const Spacer(),
              Text(
                '100%',
                style: Theme.of(context).textTheme.labelSmall,
              ),
              const Spacer(),
              Text(
                '150%',
                style: Theme.of(context).textTheme.labelSmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PremiumBudgetNumber extends StatelessWidget {
  const _PremiumBudgetNumber({
    required this.label,
    required this.value,
    this.color,
  });

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 10.5,
            height: 1,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 13,
              height: 1,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _PremiumReimbursementView extends StatelessWidget {
  const _PremiumReimbursementView({
    required this.snapshot,
    required this.store,
  });

  final AnalyticsSnapshot snapshot;
  final dynamic store;

  @override
  Widget build(BuildContext context) {
    final pending = (store.pendingReimbursements as List<LedgerEntry>)
        .toList(growable: false)
      ..sort((a, b) => a.date.compareTo(b.date));
    final refunds = (store.entries as List<LedgerEntry>)
        .where(
          (entry) =>
              entry.isRefund &&
              !entry.date.isBefore(snapshot.period.start) &&
              !entry.date.isAfter(snapshot.period.end),
        )
        .fold<int>(0, (sum, entry) => sum + entry.amount);
    final aging = _premiumReimbursementAging(pending);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(9, 10, 9, 9),
          child: Row(
            children: [
              Expanded(
                child: _PremiumSummaryColumn(
                  label: '已扣回',
                  value: moneyText(snapshot.reimbursed),
                  icon: QingheIcons.checks,
                  color: AnalyticsPalette.positive,
                ),
              ),
              const _PremiumSummaryDivider(),
              Expanded(
                child: _PremiumSummaryColumn(
                  label: '待报销',
                  value: moneyText(snapshot.pendingReimbursement),
                  icon: QingheIcons.report,
                  color: AnalyticsPalette.warning,
                ),
              ),
              const _PremiumSummaryDivider(),
              Expanded(
                child: _PremiumSummaryColumn(
                  label: '平台退款',
                  value: moneyText(refunds),
                  icon: QingheIcons.repeat,
                  color: AnalyticsPalette.income,
                ),
              ),
            ],
          ),
        ),
        const _PremiumSectionTitle(title: '待报销流水'),
        if (pending.isEmpty)
          const EmptyState(
            icon: QingheIcons.check,
            title: '没有待报销流水',
            message: '当前所有报销项目都已处理。',
          )
        else
          AnalyticsSurfaceCard(
            radius: 17,
            padding: const EdgeInsets.fromLTRB(9, 3, 9, 3),
            child: Column(
              children: [
                for (final entry in pending.take(8))
                  _PremiumReimbursementRow(entry: entry, store: store),
              ],
            ),
          ),
        const _PremiumSectionTitle(title: '账龄分布'),
        Row(
          children: [
            for (var index = 0; index < aging.length; index++) ...[
              Expanded(
                child: _PremiumAgingCell(
                  label: aging[index].label,
                  amount: aging[index].amount,
                  share: aging[index].share,
                  color: aging[index].color,
                ),
              ),
              if (index < aging.length - 1) const SizedBox(width: 5),
            ],
          ],
        ),
        const SizedBox(height: 9),
        _PremiumNotice(
          title: pending.isEmpty ? '报销状态良好' : '及时处理高账龄项目',
          message: pending.isEmpty
              ? '当前没有积压的待报销流水。'
              : '待报销金额不会计入普通收入，完成报销后会从支出负担中扣回。',
          color: pending.isEmpty
              ? AnalyticsPalette.positive
              : AnalyticsPalette.warning,
        ),
      ],
    );
  }
}

class _PremiumSummaryColumn extends StatelessWidget {
  const _PremiumSummaryColumn({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            fontSize: 10.4,
            height: 1,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 15,
              height: 1,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 7),
        Icon(icon, color: color, size: 18),
      ],
    );
  }
}

class _PremiumSummaryDivider extends StatelessWidget {
  const _PremiumSummaryDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 48,
      color: Theme.of(context).colorScheme.outlineVariant,
    );
  }
}

class _PremiumReimbursementRow extends StatelessWidget {
  const _PremiumReimbursementRow({required this.entry, required this.store});

  final LedgerEntry entry;
  final dynamic store;

  @override
  Widget build(BuildContext context) {
    final category = store.categoryById(entry.categoryId)?.name ?? '未分类';
    final expected = max(
      0,
      entry.reimbursementExpected > 0
          ? entry.reimbursementExpected - entry.reimbursedAmount
          : entry.amount - entry.reimbursedAmount,
    );
    final age = max(0, DateTime.now().difference(entry.date).inDays);
    final color = age >= 30
        ? AnalyticsPalette.expense
        : age >= 15
            ? AnalyticsPalette.warning
            : AnalyticsPalette.positive;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .10),
              shape: BoxShape.circle,
            ),
            child: Icon(QingheIcons.report, size: 15, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.description.trim().isEmpty
                      ? category
                      : entry.description.trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$category · ${entry.date.year}/${entry.date.month.toString().padLeft(2, '0')}/${entry.date.day.toString().padLeft(2, '0')}',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 10.5,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '$age天',
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            moneyText(expected),
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w900,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumAgingData {
  const _PremiumAgingData({
    required this.label,
    required this.amount,
    required this.share,
    required this.color,
  });

  final String label;
  final int amount;
  final double share;
  final Color color;
}

List<_PremiumAgingData> _premiumReimbursementAging(
  List<LedgerEntry> pending,
) {
  final amounts = List<int>.filled(4, 0);
  for (final entry in pending) {
    final age = max(0, DateTime.now().difference(entry.date).inDays);
    final amount = max(
      0,
      entry.reimbursementExpected > 0
          ? entry.reimbursementExpected - entry.reimbursedAmount
          : entry.amount - entry.reimbursedAmount,
    );
    final index = age <= 7
        ? 0
        : age <= 15
            ? 1
            : age <= 30
                ? 2
                : 3;
    amounts[index] += amount;
  }
  final total = max(1, amounts.fold<int>(0, (sum, value) => sum + value));
  const labels = ['0–7 天', '8–15 天', '16–30 天', '30 天以上'];
  const colors = [
    AnalyticsPalette.positive,
    AnalyticsPalette.warning,
    AnalyticsPalette.expense,
    Color(0xFF777777),
  ];
  return List.generate(
    4,
    (index) => _PremiumAgingData(
      label: labels[index],
      amount: amounts[index],
      share: amounts[index] / total,
      color: colors[index],
    ),
  );
}

class _PremiumAgingCell extends StatelessWidget {
  const _PremiumAgingCell({
    required this.label,
    required this.amount,
    required this.share,
    required this.color,
  });

  final String label;
  final int amount;
  final double share;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(5, 8, 5, 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .055),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: .16)),
      ),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              height: 1,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              moneyText(amount),
              style: TextStyle(
                color: color,
                fontSize: 11.4,
                height: 1,
                fontWeight: FontWeight.w900,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            '${(share * 100).toStringAsFixed(1)}%',
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              fontSize: 10.5,
              height: 1,
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumGoalsView extends StatelessWidget {
  const _PremiumGoalsView({required this.snapshot, required this.goals});

  final AnalyticsSnapshot snapshot;
  final List<Goal> goals;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
          backgroundColor: Color.alphaBlend(
            AnalyticsPalette.positive.withValues(alpha: .06),
            Theme.of(context).colorScheme.surfaceContainerLowest,
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          QingheIcons.leaf,
                          size: 16,
                          color: AnalyticsPalette.positive,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '本月可用于目标结余',
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                            fontSize: 12.2,
                            height: 1,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 9),
                    Text(
                      '${snapshot.cashFlow >= 0 ? '+' : '-'}${moneyText(snapshot.cashFlow.abs())}',
                      style: TextStyle(
                        color: snapshot.cashFlow >= 0
                            ? AnalyticsPalette.positive
                            : AnalyticsPalette.expense,
                        fontSize: 25,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.7,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      snapshot.period.label,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        fontSize: 10.3,
                        height: 1,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 76,
                height: 76,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AnalyticsPalette.positive.withValues(alpha: .09),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  QingheIcons.savings,
                  size: 36,
                  color: AnalyticsPalette.positive,
                ),
              ),
            ],
          ),
        ),
        const _PremiumSectionTitle(title: '我的目标'),
        if (goals.isEmpty)
          const EmptyState(
            icon: QingheIcons.target,
            title: '尚未设置储蓄目标',
            message: '可以从首页快捷入口创建旅行基金、备用金或设备更新目标。',
          )
        else
          Column(
            children: [
              for (final goal in goals)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _PremiumGoalCard(goal: goal),
                ),
            ],
          ),
      ],
    );
  }
}

class _PremiumGoalCard extends StatelessWidget {
  const _PremiumGoalCard({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final color = Color(goal.color);
    final ratio = goal.targetAmount <= 0
        ? 0.0
        : (goal.currentAmount / goal.targetAmount).clamp(0.0, 1.0).toDouble();
    final deadline = goal.deadline;
    final complete = ratio >= 1;
    return AnalyticsSurfaceCard(
      radius: 17,
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 9),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .11),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(QingheIcons.target, size: 22, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        goal.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12.1,
                          height: 1,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    Text(
                      '${(ratio * 100).toStringAsFixed(0)}%',
                      style: TextStyle(
                        color: color,
                        fontSize: 14,
                        height: 1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '目标 ${moneyText(goal.targetAmount)}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 10.0,
                          height: 1,
                        ),
                      ),
                    ),
                    Text(
                      '已存 ${moneyText(goal.currentAmount)}',
                      style: const TextStyle(
                        fontSize: 10.0,
                        height: 1,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: ratio,
                    minHeight: 5,
                    color: color,
                    backgroundColor: color.withValues(alpha: .10),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        deadline == null
                            ? '未设置截止日期'
                            : '截止 ${deadline.year}.${deadline.month.toString().padLeft(2, '0')}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 10.5,
                          height: 1,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: .09),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        complete ? '已完成' : ratio >= .8 ? '接近完成' : '进度稳定',
                        style: TextStyle(
                          color: color,
                          fontSize: 10.5,
                          height: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumInsightsView extends StatelessWidget {
  const _PremiumInsightsView({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final values = snapshot.series.map((point) => point.expense).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '近周期自动洞察',
          amount: '${snapshot.insights.length} 条',
          period: snapshot.period.label,
          color: AnalyticsPalette.positive,
          icon: QingheIcons.lightbulb,
          subtitle: '由趋势、分类、预算和报销规则生成',
        ),
        const _PremiumSectionTitle(title: '自动洞察'),
        if (snapshot.insights.isEmpty)
          const EmptyState(
            icon: QingheIcons.lightbulb,
            title: '暂时没有明显洞察',
            message: '继续记录流水，或切换到更长的统计周期。',
          )
        else
          Column(
            children: [
              for (var index = 0; index < snapshot.insights.length; index++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _PremiumInsightCard(
                    insight: snapshot.insights[index],
                    values: values,
                    index: index,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _PremiumInsightCard extends StatelessWidget {
  const _PremiumInsightCard({
    required this.insight,
    required this.values,
    required this.index,
  });

  final FinancialInsight insight;
  final List<int> values;
  final int index;

  @override
  Widget build(BuildContext context) {
    final color = switch (insight.tone) {
      InsightTone.positive => AnalyticsPalette.positive,
      InsightTone.neutral => AnalyticsPalette.income,
      InsightTone.warning => AnalyticsPalette.warning,
      InsightTone.danger => AnalyticsPalette.expense,
    };
    final icon = switch (insight.tone) {
      InsightTone.positive => QingheIcons.check,
      InsightTone.neutral => QingheIcons.lightbulb,
      InsightTone.warning => QingheIcons.warning,
      InsightTone.danger => QingheIcons.error,
    };
    final sparkValues = values.isEmpty
        ? const <int>[]
        : [
            for (var i = 0; i < values.length; i++)
              values[(i + index) % values.length],
          ];
    return AnalyticsSurfaceCard(
      radius: 17,
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 9),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 31,
            height: 31,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .11),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 16, color: color),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  insight.title,
                  style: const TextStyle(
                    fontSize: 12.1,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  insight.detail,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    fontSize: 10.7,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 70,
            height: 44,
            child: CustomPaint(
              painter: _PremiumSparklinePainter(
                values: sparkValues,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumSparklinePainter extends CustomPainter {
  const _PremiumSparklinePainter({required this.values, required this.color});

  final List<int> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final minValue = values.reduce(min).toDouble();
    final maxValue = values.reduce(max).toDouble();
    final span = max(1.0, maxValue - minValue);
    final path = Path();
    for (var index = 0; index < values.length; index++) {
      final x = index / (values.length - 1) * size.width;
      final y = size.height -
          4 -
          ((values[index] - minValue) / span) * (size.height - 8);
      if (index == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    final fill = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            color.withValues(alpha: .15),
            color.withValues(alpha: 0),
          ],
        ).createShader(Offset.zero & size),
    );
  }

  @override
  bool shouldRepaint(covariant _PremiumSparklinePainter oldDelegate) =>
      oldDelegate.values != values || oldDelegate.color != color;
}
