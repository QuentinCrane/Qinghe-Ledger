import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/qinghe_icons.dart';
import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import '../transactions/entry_editor.dart';
import 'analytics_charts.dart';
import 'analytics_engine.dart';
import 'deep_dive_page.dart';

enum AnalyticsDetailKind {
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
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: Text(_title(kind)),
        actions: [
          IconButton(
            tooltip: '进入高级分析工作台',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DeepDiveAnalyticsPage(
                  initialStart: period.start,
                  initialEnd: period.end,
                  initialSection: _deepDiveSection(kind),
                ),
              ),
            ),
            icon: const Icon(QingheIcons.data_exploration_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
        children: [
          _DetailHero(kind: kind, snapshot: snapshot),
          const SizedBox(height: 14),
          ..._content(context, store, snapshot),
        ],
      ),
    );
  }

  List<Widget> _content(
    BuildContext context,
    dynamic store,
    AnalyticsSnapshot snapshot,
  ) {
    switch (kind) {
      case AnalyticsDetailKind.expense:
        return [
          const CompactSectionTitle(
            title: '支出趋势',
            infoTitle: '原始支出',
            infoMessage: '原始支出保留消费发生时的完整金额，不扣除后续报销或平台退款。',
          ),
          const SizedBox(height: 8),
          GlassPanel(
            child: InteractiveTrendChart(
              series: snapshot.series,
              height: 280,
              showIncome: false,
            ),
          ),
          const SectionHeader('最大支出与消费节奏'),
          _PaceMetrics(snapshot: snapshot),
          const SectionHeader('本期支出流水'),
          _EntryList(
            entries: _periodEntries(store.entries, snapshot.period)
                .where((entry) => entry.type == EntryType.expense)
                .toList(),
            store: store,
          ),
        ];
      case AnalyticsDetailKind.income:
        return [
          const CompactSectionTitle(
            title: '收入趋势',
            infoTitle: '收入口径',
            infoMessage: '收入不包含微信或支付宝退款。平台退款会作为支出扣回单独统计。',
          ),
          const SizedBox(height: 8),
          GlassPanel(
            child: InteractiveTrendChart(
              series: snapshot.series,
              height: 280,
              showExpense: false,
            ),
          ),
          const SectionHeader('收入来源流水'),
          _EntryList(
            entries: _periodEntries(store.entries, snapshot.period)
                .where((entry) =>
                    entry.type == EntryType.income && !entry.isRefund)
                .toList(),
            store: store,
          ),
        ];
      case AnalyticsDetailKind.cashFlow:
        return [
          const CompactSectionTitle(
            title: '现金流桥',
            infoTitle: '现金流计算',
            infoMessage: '现金流 = 普通收入 + 报销和平台退款扣回 − 原始支出。正数表示净流入，负数表示净流出。',
          ),
          const SizedBox(height: 8),
          GlassPanel(
            child: CashFlowBridgeChart(
              income: snapshot.income,
              expense: snapshot.expense,
              reimbursed: snapshot.reimbursed,
            ),
          ),
          const SectionHeader('累计现金流'),
          GlassPanel(
            child: CumulativeCashFlowChart(
              series: snapshot.series,
              height: 250,
            ),
          ),
        ];
      case AnalyticsDetailKind.savings:
        return [
          const CompactSectionTitle(
            title: '结余能力',
            infoTitle: '净结余率',
            infoMessage: '净结余率 =（收入 − 净支出）÷ 收入。收入为 0 时仅作为提示，不用于金融评级。',
          ),
          const SizedBox(height: 8),
          _SavingsPanel(snapshot: snapshot),
          const SectionHeader('累计结余变化'),
          GlassPanel(child: CumulativeCashFlowChart(series: snapshot.series)),
        ];
      case AnalyticsDetailKind.pace:
        final rolling = _rollingAverage(snapshot.series, window: 3);
        final weekday = _weekdayRanking(snapshot.heatmap);
        final topDays = [...snapshot.heatmap]
          ..sort((left, right) => right.expense.compareTo(left.expense));
        return [
          const CompactSectionTitle(
            title: '消费节奏',
            infoTitle: '如何理解消费节奏？',
            infoMessage:
                '日均用于观察持续性，中位数反映典型单笔消费，无支出日反映消费频率，波动系数反映支出是否集中在少数日期。这里同时拆分每日、平滑趋势、星期偏好和峰值日期。',
          ),
          const SizedBox(height: 8),
          _PaceMetrics(snapshot: snapshot),
          const SectionHeader('每日收支分布'),
          GlassPanel(
            child: DailySpendingBarChart(
              days: snapshot.heatmap,
              height: 220,
            ),
          ),
          const SectionHeader('平滑支出趋势'),
          GlassPanel(
            child: InteractiveTrendChart(
              series: rolling,
              height: 240,
              showIncome: false,
            ),
          ),
          const SectionHeader('星期消费偏好'),
          GlassPanel(
            child: RankedAmountBarChart(
              items: weekday,
              maxItems: 7,
              emptyText: '当前周期暂无可统计的星期消费数据',
            ),
          ),
          const SectionHeader('支出日历'),
          GlassPanel(child: SpendingHeatmap(days: snapshot.heatmap)),
          const SectionHeader('支出峰值日'),
          if (topDays.where((day) => day.expense > 0).isEmpty)
            const EmptyState(
              icon: QingheIcons.calendar,
              title: '没有支出峰值',
              message: '当前周期没有支出记录。',
            )
          else
            GlassPanel(
              padding: EdgeInsets.zero,
              child: Column(
                children: topDays
                    .where((day) => day.expense > 0)
                    .take(7)
                    .map(
                      (day) => ListTile(
                        leading: CircleAvatar(
                          child: Text('${day.date.day}'),
                        ),
                        title: Text(
                          '${day.date.month}月${day.date.day}日',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text('${day.count} 笔流水'),
                        trailing: MoneyText(day.expense),
                      ),
                    )
                    .toList(growable: false),
              ),
            ),
        ];
      case AnalyticsDetailKind.heatmap:
        return [
          const CompactSectionTitle(
            title: '支出日历热力图',
            infoTitle: '颜色含义',
            infoMessage: '颜色越深表示当天支出越高。热力图适合发现集中消费、周末消费和大额支出日期。',
          ),
          const SizedBox(height: 8),
          GlassPanel(child: SpendingHeatmap(days: snapshot.heatmap)),
          if (snapshot.highestSpendDay != null) ...[
            const SectionHeader('峰值日期'),
            GlassPanel(
              child: ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(child: Icon(QingheIcons.calendar)),
                title: Text(
                  '${snapshot.highestSpendDay!.date.month}月'
                  '${snapshot.highestSpendDay!.date.day}日',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                subtitle: Text('${snapshot.highestSpendDay!.count} 笔流水'),
                trailing: MoneyText(snapshot.highestSpendDay!.expense),
              ),
            ),
          ],
        ];
      case AnalyticsDetailKind.categories:
        return [
          const CompactSectionTitle(
            title: '分类结构',
            infoTitle: '分类占比',
            infoMessage: '环图用于观察结构，排行用于精确比较。点击分类行可查看金额、笔数、笔均和上期变化。',
          ),
          const SizedBox(height: 8),
          GlassPanel(child: DonutBreakdownChart(items: snapshot.categories)),
          const SectionHeader('分类排行'),
          _CategoryList(categories: snapshot.categories),
        ];
      case AnalyticsDetailKind.wallets:
        return [
          const CompactSectionTitle(
            title: '钱包流向',
            infoTitle: '钱包流量与余额',
            infoMessage: '钱包流量只统计当前周期的流入与流出；当前余额是累计资产状态，两者不能直接等同。',
          ),
          const SizedBox(height: 8),
          GlassPanel(child: WalletFlowBars(wallets: snapshot.wallets)),
          const SectionHeader('当前钱包余额'),
          ...snapshot.wallets.map(
            (wallet) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: GlassPanel(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: Color(wallet.color).withValues(alpha: .16),
                    child: Icon(QingheIcons.wallet, color: Color(wallet.color)),
                  ),
                  title: Text(wallet.name),
                  subtitle: Text('本期净流量 ${moneyText(wallet.netFlow)}'),
                  trailing: MoneyText(wallet.balance),
                ),
              ),
            ),
          ),
        ];
      case AnalyticsDetailKind.budgets:
        return [
          const CompactSectionTitle(
            title: '预算进度与预测',
            infoTitle: '预测方式',
            infoMessage: '预测值按照当前已消耗金额与时间进度进行线性外推，用于提前发现风险，不代表确定结果。',
          ),
          const SizedBox(height: 8),
          if (snapshot.budgets.isEmpty)
            const EmptyState(
              icon: QingheIcons.wallet,
              title: '没有覆盖当前周期的活动预算',
              message: '建立预算后，这里会展示实际进度、时间进度和预计期末消耗。',
            )
          else
            ...snapshot.budgets.map((budget) => _BudgetDetailCard(row: budget)),
        ];
      case AnalyticsDetailKind.reimbursements:
        final pending = store.pendingReimbursements as List<LedgerEntry>;
        return [
          const CompactSectionTitle(
            title: '报销与退款扣回',
            infoTitle: '扣回口径',
            infoMessage: '应用内报销和微信、支付宝退款都从支出负担中扣回，但不会混入普通工资或奖金收入。',
          ),
          const SizedBox(height: 8),
          _ReimbursementSummary(snapshot: snapshot),
          const SectionHeader('待报销流水'),
          _EntryList(entries: pending, store: store),
        ];
      case AnalyticsDetailKind.goals:
        final goals = store.goals as List<Goal>;
        return [
          const CompactSectionTitle(
            title: '储蓄目标进度',
            infoTitle: '目标金额',
            infoMessage: '目标进度是独立记录，不会自动跟随钱包余额变化，避免转账或临时资金误改目标完成度。',
          ),
          const SizedBox(height: 8),
          if (goals.isEmpty)
            const EmptyState(
              icon: QingheIcons.savings,
              title: '尚未设置储蓄目标',
              message: '可以在首页快捷入口中创建目标。',
            )
          else
            ...goals.map((goal) => _GoalCard(goal: goal)),
        ];
      case AnalyticsDetailKind.insights:
        return [
          const CompactSectionTitle(
            title: '自动洞察',
            infoTitle: '洞察如何生成？',
            infoMessage: '洞察来自同比变化、分类集中度、预算预测、报销、峰值日期和支出波动等规则。它用于自查，不构成理财建议。',
          ),
          const SizedBox(height: 8),
          if (snapshot.insights.isEmpty)
            const EmptyState(
              icon: QingheIcons.lightbulb,
              title: '暂时没有明显洞察',
              message: '记录更多流水或切换周期后再查看。',
            )
          else
            ...snapshot.insights
                .map((insight) => _InsightCard(insight: insight)),
        ];
    }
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

class _DetailHero extends StatelessWidget {
  const _DetailHero({required this.kind, required this.snapshot});

  final AnalyticsDetailKind kind;
  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final data = switch (kind) {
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
      radius: 26,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data.$1, style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 5),
                MoneyText(
                  data.$2,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        color: data.$3,
                      ),
                ),
                const SizedBox(height: 5),
                Text(
                  snapshot.period.label,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: data.$3.withValues(alpha: .13),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(_icon(kind), color: data.$3, size: 26),
          ),
        ],
      ),
    );
  }

  static IconData _icon(AnalyticsDetailKind kind) => switch (kind) {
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

class _PaceMetrics extends StatelessWidget {
  const _PaceMetrics({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.85,
      children: [
        StatCard(
            label: '日均支出',
            value: moneyText(snapshot.averageDailyExpense),
            icon: QingheIcons.calendar),
        StatCard(
            label: '单笔中位数',
            value: moneyText(snapshot.medianExpense),
            icon: QingheIcons.scales),
        StatCard(
            label: '无支出日',
            value: '${snapshot.noSpendDays} 天',
            icon: QingheIcons.calendarCheck),
        StatCard(
            label: '波动系数',
            value: snapshot.expenseVolatility.toStringAsFixed(2),
            icon: QingheIcons.chartLine),
      ],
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
          const SizedBox(height: 12),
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

class _CategoryList extends StatelessWidget {
  const _CategoryList({required this.categories});
  final List<CategoryAnalytics> categories;
  @override
  Widget build(BuildContext context) {
    if (categories.isEmpty) return const GlassPanel(child: Text('暂无分类数据。'));
    return GlassPanel(
      padding: const EdgeInsets.all(10),
      child: Column(
        children: categories
            .map((item) => ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  leading: CircleAvatar(
                      child: Text('${(item.share * 100).round()}%')),
                  title: Text(item.name,
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle:
                      Text('${item.count} 笔 · 笔均 ${moneyText(item.average)}'),
                  trailing: MoneyText(item.amount),
                ))
            .toList(),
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
