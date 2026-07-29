import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import 'analytics_charts.dart';
import 'analytics_detail_page.dart';
import 'analytics_engine.dart';
import 'deep_dive_page.dart';

enum _AnalyticsSection { overview, trend, structure, budget }

void _openAnalyticsDetail(
  BuildContext context,
  AnalyticsPeriod period,
  AnalyticsDetailKind kind,
) {
  Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => AnalyticsDetailPage(kind: kind, period: period),
    ),
  );
}

class AnalyticsPage extends StatefulWidget {
  const AnalyticsPage({super.key});

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  AnalyticsPeriodKind periodKind = AnalyticsPeriodKind.month;
  DateTime anchor = DateTime.now();
  _AnalyticsSection section = _AnalyticsSection.overview;
  bool showExpense = true;
  bool showIncome = true;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final period = AnalyticsPeriod.fromAnchor(periodKind, anchor);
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
        title: const Text(
          '分析',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: '高级分析工作台',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const DeepDiveAnalyticsPage(),
              ),
            ),
            icon: const Icon(QingheIcons.data_exploration_rounded),
          ),
          IconButton(
            tooltip: '选择分析日期',
            onPressed: _pickAnchor,
            icon: const Icon(QingheIcons.today_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 124),
        children: [
          _PeriodSelector(
            kind: periodKind,
            period: period,
            onKindChanged: (value) {
              setState(() {
                periodKind = value;
                anchor = DateTime.now();
              });
            },
            onPrevious: () => setState(() => anchor = period.shift(-1).anchor),
            onNext: () => setState(() => anchor = period.shift(1).anchor),
          ),
          const SizedBox(height: 14),
          _FinancialPulseHero(
            snapshot: snapshot,
            showHealthScore: store.showHealthScore,
          ),
          const SizedBox(height: 12),
          _KpiSummaryStrip(snapshot: snapshot),
          const SizedBox(height: 16),
          _SectionSelector(
            value: section,
            onChanged: (value) => setState(() => section = value),
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: LedgerScope.of(context).reducedMotion
                ? Duration.zero
                : const Duration(milliseconds: 320),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(.025, .02),
                  end: Offset.zero,
                ).animate(animation),
                child: child,
              ),
            ),
            child: KeyedSubtree(
              key: ValueKey('${period.label}-${section.name}'),
              child: _buildSection(context, snapshot),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAnchor() async {
    final value = await showDatePicker(
      context: context,
      initialDate: anchor,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      helpText: switch (periodKind) {
        AnalyticsPeriodKind.month => '选择要查看的月份',
        AnalyticsPeriodKind.quarter => '选择季度中的任意日期',
        AnalyticsPeriodKind.year => '选择要查看的年份',
      },
    );
    if (value != null && mounted) {
      setState(() => anchor = value);
    }
  }

  Widget _buildSection(BuildContext context, AnalyticsSnapshot snapshot) {
    switch (section) {
      case _AnalyticsSection.overview:
        return _OverviewSection(snapshot: snapshot);
      case _AnalyticsSection.trend:
        return _TrendSection(
          snapshot: snapshot,
          showExpense: showExpense,
          showIncome: showIncome,
          onExpenseChanged: (value) {
            setState(() {
              showExpense = value || !showIncome;
            });
          },
          onIncomeChanged: (value) {
            setState(() {
              showIncome = value || !showExpense;
            });
          },
        );
      case _AnalyticsSection.structure:
        return _StructureSection(snapshot: snapshot);
      case _AnalyticsSection.budget:
        return _BudgetSection(snapshot: snapshot);
    }
  }
}

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({
    required this.kind,
    required this.period,
    required this.onKindChanged,
    required this.onPrevious,
    required this.onNext,
  });

  final AnalyticsPeriodKind kind;
  final AnalyticsPeriod period;
  final ValueChanged<AnalyticsPeriodKind> onKindChanged;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return GlassPanel(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      radius: 22,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh.withValues(alpha: .72),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                _PeriodKindButton(
                  label: '月度',
                  selected: kind == AnalyticsPeriodKind.month,
                  onTap: () => onKindChanged(AnalyticsPeriodKind.month),
                ),
                _PeriodKindButton(
                  label: '季度',
                  selected: kind == AnalyticsPeriodKind.quarter,
                  onTap: () => onKindChanged(AnalyticsPeriodKind.quarter),
                ),
                _PeriodKindButton(
                  label: '年度',
                  selected: kind == AnalyticsPeriodKind.year,
                  onTap: () => onKindChanged(AnalyticsPeriodKind.year),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              IconButton(
                tooltip: '上一周期',
                visualDensity: VisualDensity.compact,
                onPressed: onPrevious,
                icon: const Icon(QingheIcons.chevron_left_rounded),
              ),
              Expanded(
                child: Column(
                  children: [
                    Text(
                      period.label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '${_shortDate(period.start)} — ${_shortDate(period.end)}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: '下一周期',
                visualDensity: VisualDensity.compact,
                onPressed: onNext,
                icon: const Icon(QingheIcons.chevron_right_rounded),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PeriodKindButton extends StatelessWidget {
  const _PeriodKindButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: selected ? scheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: scheme.primary.withValues(alpha: .16),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}

class _FinancialPulseHero extends StatelessWidget {
  const _FinancialPulseHero({
    required this.snapshot,
    required this.showHealthScore,
  });

  final AnalyticsSnapshot snapshot;
  final bool showHealthScore;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final positive = snapshot.cashFlow >= 0;
    final pulseColor =
        positive ? AnalyticsPalette.positive : AnalyticsPalette.expense;
    final label = snapshot.healthScore >= 85
        ? '财务节奏优秀'
        : snapshot.healthScore >= 70
            ? '整体运行稳定'
            : snapshot.healthScore >= 55
                ? '存在可优化空间'
                : '需要重点关注';

    return GestureDetector(
      onTap: () => _openAnalyticsDetail(
        context,
        snapshot.period,
        AnalyticsDetailKind.cashFlow,
      ),
      child: RepaintBoundary(
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: .55),
            ),
            color: scheme.surfaceContainerLowest,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .025),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerLow,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(QingheIcons.monitor_heart_outlined, size: 16),
                        SizedBox(width: 6),
                        Text(
                          '财务脉搏',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (showHealthScore)
                    _HealthRing(
                      score: snapshot.healthScore,
                      color: pulseColor,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                label,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.5,
                    ),
              ),
              const SizedBox(height: 6),
              Text(
                positive ? '本期净现金流' : '本期现金流缺口',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              if (showHealthScore)
                Text(
                  '健康分为启发式趋势提示，不是财务评级',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              const SizedBox(height: 3),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Text(
                      moneyText(snapshot.cashFlow.abs()),
                      style: Theme.of(context).textTheme.displaySmall?.copyWith(
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.4,
                        color: pulseColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  _ComparisonBadge(
                    comparison: snapshot.cashFlowComparison,
                    higherIsBetter: true,
                    compact: false,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _HeroMiniMetric(
                    label: '净结余率',
                    value: snapshot.savingsRateDisplay,
                    icon: QingheIcons.savings_outlined,
                  ),
                  _HeroMiniMetric(
                    label: '无支出日',
                    value: '${snapshot.noSpendDays}天',
                    icon: QingheIcons.self_improvement_rounded,
                  ),
                  _HeroMiniMetric(
                    label: '待报销',
                    value: moneyText(snapshot.pendingReimbursement),
                    icon: QingheIcons.request_quote_outlined,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HealthRing extends StatelessWidget {
  const _HealthRing({required this.score, required this.color});

  final int score;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 62,
      height: 62,
      child: Stack(
        fit: StackFit.expand,
        children: [
          CircularProgressIndicator(
            value: score / 100,
            strokeWidth: 7,
            strokeCap: StrokeCap.round,
            color: color,
            backgroundColor: color.withValues(alpha: .15),
          ),
          Center(
            child: Text(
              '$score',
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 18,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroMiniMetric extends StatelessWidget {
  const _HeroMiniMetric({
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
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: .58),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: .45),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: scheme.primary),
          const SizedBox(width: 7),
          Text('$label ', style: Theme.of(context).textTheme.labelSmall),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

class _KpiSummaryStrip extends StatelessWidget {
  const _KpiSummaryStrip({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final cashFlowColor = snapshot.cashFlow >= 0
        ? AnalyticsPalette.positive
        : AnalyticsPalette.expense;
    return GlassPanel(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      radius: 20,
      child: Row(
        children: [
          Expanded(
            child: _KpiSummaryItem(
              label: '收入',
              value: moneyText(snapshot.income),
              color: AnalyticsPalette.income,
              onTap: () => _openAnalyticsDetail(
                context,
                snapshot.period,
                AnalyticsDetailKind.income,
              ),
            ),
          ),
          const _KpiSummaryDivider(),
          Expanded(
            child: _KpiSummaryItem(
              label: '净支出',
              value: moneyText(snapshot.netExpense),
              color: AnalyticsPalette.expense,
              onTap: () => _openAnalyticsDetail(
                context,
                snapshot.period,
                AnalyticsDetailKind.expense,
              ),
            ),
          ),
          const _KpiSummaryDivider(),
          Expanded(
            child: _KpiSummaryItem(
              label: '净现金流',
              value: moneyText(snapshot.cashFlow),
              color: cashFlowColor,
              onTap: () => _openAnalyticsDetail(
                context,
                snapshot.period,
                AnalyticsDetailKind.cashFlow,
              ),
            ),
          ),
          const _KpiSummaryDivider(),
          Expanded(
            child: _KpiSummaryItem(
              label: '结余率',
              value: snapshot.savingsRateDisplay,
              color: AnalyticsPalette.positive,
              onTap: () => _openAnalyticsDetail(
                context,
                snapshot.period,
                AnalyticsDetailKind.savings,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KpiSummaryDivider extends StatelessWidget {
  const _KpiSummaryDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 38,
      color:
          Theme.of(context).colorScheme.outlineVariant.withValues(alpha: .58),
    );
  }
}

class _KpiSummaryItem extends StatelessWidget {
  const _KpiSummaryItem({
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 3),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              style: Theme.of(context).textTheme.labelSmall,
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComparisonBadge extends StatelessWidget {
  const _ComparisonBadge({
    required this.comparison,
    required this.higherIsBetter,
    this.compact = true,
  });

  final AmountComparison comparison;
  final bool higherIsBetter;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final rate = comparison.changeRate;
    if (rate == null) {
      return _RawDeltaBadge(
        text: comparison.current == 0 ? '持平' : '新增',
        positive: higherIsBetter,
        compact: compact,
      );
    }
    if (rate.abs() < .001) {
      return _RawDeltaBadge(text: '持平', positive: true, compact: compact);
    }
    final movementUp = rate > 0;
    final good = higherIsBetter ? movementUp : !movementUp;
    return _RawDeltaBadge(
      text: '${movementUp ? '+' : ''}${(rate * 100).toStringAsFixed(1)}%',
      positive: good,
      compact: compact,
    );
  }
}

class _RawDeltaBadge extends StatelessWidget {
  const _RawDeltaBadge({
    required this.text,
    required this.positive,
    this.compact = true,
  });

  final String text;
  final bool positive;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final color =
        positive ? AnalyticsPalette.positive : AnalyticsPalette.expense;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: compact ? 10 : 11,
          fontWeight: FontWeight.w900,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

class _SectionSelector extends StatelessWidget {
  const _SectionSelector({required this.value, required this.onChanged});

  final _AnalyticsSection value;
  final ValueChanged<_AnalyticsSection> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHigh.withValues(alpha: .72),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          _AnalyticsSectionButton(
            label: '总览',
            selected: value == _AnalyticsSection.overview,
            onTap: () => onChanged(_AnalyticsSection.overview),
          ),
          _AnalyticsSectionButton(
            label: '趋势',
            selected: value == _AnalyticsSection.trend,
            onTap: () => onChanged(_AnalyticsSection.trend),
          ),
          _AnalyticsSectionButton(
            label: '结构',
            selected: value == _AnalyticsSection.structure,
            onTap: () => onChanged(_AnalyticsSection.structure),
          ),
          _AnalyticsSectionButton(
            label: '预算',
            selected: value == _AnalyticsSection.budget,
            onTap: () => onChanged(_AnalyticsSection.budget),
          ),
        ],
      ),
    );
  }
}

class _AnalyticsSectionButton extends StatelessWidget {
  const _AnalyticsSectionButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: AnimatedContainer(
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: selected ? scheme.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(13),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }
}

class _OverviewSection extends StatelessWidget {
  const _OverviewSection({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final flow = _deriveMoneyFlowSummary(snapshot);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader(
          '资金去向',
          action: '详情',
          onAction: () => _openAnalyticsDetail(
            context,
            snapshot.period,
            AnalyticsDetailKind.cashFlow,
          ),
        ),
        GlassPanel(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const CompactSectionTitle(
                title: '从流入到分配',
                infoTitle: '资金分流如何计算',
                infoMessage:
                    '资金流入由收入与已回流报销组成。必要支出和弹性消费会依据分类名称自动归组；储蓄沉淀或资金缺口按本期净现金流计算。该归组用于趋势洞察，不替代个人财务判断。',
              ),
              const SizedBox(height: 6),
              AnimatedMoneyFlowChart(
                inflow: flow.inflow,
                destinations: [
                  MoneyFlowDestination(
                    label: '必要支出',
                    amount: flow.essential,
                    color: AnalyticsPalette.positive,
                    icon: QingheIcons.receipt_long_outlined,
                    subtitle:
                        '${_shareText(flow.essential, max(1, snapshot.expense))}支出',
                  ),
                  MoneyFlowDestination(
                    label: '弹性消费',
                    amount: flow.flexible,
                    color: AnalyticsPalette.warning,
                    icon: QingheIcons.shopping,
                    subtitle:
                        '${_shareText(flow.flexible, max(1, snapshot.expense))}支出',
                  ),
                  MoneyFlowDestination(
                    label: flow.hasDeficit ? '资金缺口' : '储蓄沉淀',
                    amount: flow.reserveOrGap,
                    color: flow.hasDeficit
                        ? AnalyticsPalette.expense
                        : AnalyticsPalette.income,
                    icon: flow.hasDeficit
                        ? QingheIcons.warning_amber_rounded
                        : QingheIcons.savings_outlined,
                    subtitle: flow.hasDeficit
                        ? '需要补充资金'
                        : '${_shareText(flow.reserveOrGap, max(1, flow.inflow))}流入',
                    reverse: flow.hasDeficit,
                  ),
                ],
              ),
              Divider(
                height: 16,
                color: Theme.of(context).colorScheme.outlineVariant,
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    QingheIcons.bolt_rounded,
                    size: 17,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      flow.hasDeficit
                          ? '本期支出高于资金流入，动态光点仍按实际去向展示，建议优先核对大额与弹性消费。'
                          : '流动光点表示资金方向；轻点任一分支可聚焦查看对应去向。',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            height: 1.4,
                          ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        SectionHeader(
          '收支趋势',
          action: '详情',
          onAction: () => _openAnalyticsDetail(
            context,
            snapshot.period,
            AnalyticsDetailKind.expense,
          ),
        ),
        GlassPanel(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _ChartLegendDot(
                    label: '收入',
                    color: AnalyticsPalette.income,
                  ),
                  const SizedBox(width: 12),
                  _ChartLegendDot(
                    label: '支出',
                    color: AnalyticsPalette.expense,
                  ),
                  const Spacer(),
                  Text(
                    '轻点查看节点',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
              const SizedBox(height: 2),
              InteractiveTrendChart(
                series: snapshot.series,
                height: 204,
              ),
            ],
          ),
        ),
        SectionHeader(
          '消费结构',
          action: '详情',
          onAction: () => _openAnalyticsDetail(
            context,
            snapshot.period,
            AnalyticsDetailKind.categories,
          ),
        ),
        GlassPanel(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
          child: Column(
            children: [
              DonutBreakdownChart(
                items: snapshot.categories,
                height: 196,
              ),
              if (snapshot.categories.isNotEmpty) ...[
                Divider(
                  height: 18,
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
                for (final row
                    in snapshot.categories.take(4).toList().asMap().entries)
                  _CategoryPreviewRow(
                    item: row.value,
                    color: AnalyticsPalette.categories[
                        row.key % AnalyticsPalette.categories.length],
                  ),
              ],
            ],
          ),
        ),
        SectionHeader(
          '消费节奏',
          action: '详情',
          onAction: () => _openAnalyticsDetail(
            context,
            snapshot.period,
            AnalyticsDetailKind.pace,
          ),
        ),
        _BehaviorGrid(snapshot: snapshot),
        SectionHeader(
          '支出日历',
          action: '详情',
          onAction: () => _openAnalyticsDetail(
            context,
            snapshot.period,
            AnalyticsDetailKind.heatmap,
          ),
        ),
        GlassPanel(
          onTap: () => _openAnalyticsDetail(
            context,
            snapshot.period,
            AnalyticsDetailKind.heatmap,
          ),
          child: SpendingHeatmap(days: snapshot.heatmap),
        ),
        SectionHeader(
          '自动洞察',
          action: '详情',
          onAction: () => _openAnalyticsDetail(
            context,
            snapshot.period,
            AnalyticsDetailKind.insights,
          ),
        ),
        if (snapshot.insights.isEmpty)
          const GlassPanel(child: Text('当前数据尚不足以生成洞察。'))
        else
          Column(
            children: snapshot.insights
                .take(4)
                .map(
                  (insight) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _InsightCard(
                      insight: insight,
                      period: snapshot.period,
                    ),
                  ),
                )
                .toList(growable: false),
          ),
      ],
    );
  }
}

class _MoneyFlowSummary {
  const _MoneyFlowSummary({
    required this.inflow,
    required this.essential,
    required this.flexible,
    required this.reserveOrGap,
    required this.hasDeficit,
  });

  final int inflow;
  final int essential;
  final int flexible;
  final int reserveOrGap;
  final bool hasDeficit;
}

_MoneyFlowSummary _deriveMoneyFlowSummary(AnalyticsSnapshot snapshot) {
  const essentialKeywords = <String>[
    '居住',
    '房租',
    '住房',
    '水电',
    '燃气',
    '物业',
    '餐饮',
    '食品',
    '买菜',
    '交通',
    '通勤',
    '医疗',
    '保险',
    '教育',
    '通讯',
    '话费',
    '家庭',
    '育儿',
    '日用',
    '还款',
    '贷款',
  ];
  final categoryTotal = snapshot.categories.fold<int>(
    0,
    (sum, item) => sum + item.amount,
  );
  final essentialCategoryAmount = snapshot.categories
      .where(
        (item) => essentialKeywords.any(
          (keyword) => item.name.contains(keyword),
        ),
      )
      .fold<int>(0, (sum, item) => sum + item.amount);
  final essentialRatio = categoryTotal > 0
      ? essentialCategoryAmount / categoryTotal
      : snapshot.expense > 0
          ? .65
          : 0.0;
  final essential = (snapshot.expense * essentialRatio)
      .round()
      .clamp(0, snapshot.expense)
      .toInt();
  final flexible = max(0, snapshot.expense - essential);
  final inflow = max(0, snapshot.expense + snapshot.cashFlow);
  final hasDeficit = snapshot.cashFlow < 0;
  return _MoneyFlowSummary(
    inflow: inflow,
    essential: essential,
    flexible: flexible,
    reserveOrGap: snapshot.cashFlow.abs(),
    hasDeficit: hasDeficit,
  );
}

String _shareText(int amount, int total) {
  if (total <= 0) return '0%';
  return '${(amount / total * 100).toStringAsFixed(1)}%';
}

class _ChartLegendDot extends StatelessWidget {
  const _ChartLegendDot({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(label, style: Theme.of(context).textTheme.labelMedium),
      ],
    );
  }
}

class _CategoryPreviewRow extends StatelessWidget {
  const _CategoryPreviewRow({required this.item, required this.color});

  final CategoryAnalytics item;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
      child: Row(
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              item.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          Text(
            '${(item.share * 100).toStringAsFixed(0)}%',
            style: Theme.of(context).textTheme.labelMedium,
          ),
          const SizedBox(width: 12),
          Text(
            moneyText(item.amount),
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _BehaviorGrid extends StatelessWidget {
  const _BehaviorGrid({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final highest = snapshot.highestSpendDay;
    final largest = snapshot.largestExpense;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            SizedBox(
              width: width,
              child: _BehaviorTile(
                icon: QingheIcons.calendar_month_outlined,
                label: '日均支出',
                value: moneyText(snapshot.averageDailyExpense),
                detail: '${snapshot.period.calendarDays}个自然日',
                period: snapshot.period,
              ),
            ),
            SizedBox(
              width: width,
              child: _BehaviorTile(
                icon: QingheIcons.balance_rounded,
                label: '支出中位数',
                value: moneyText(snapshot.medianExpense),
                detail: '比平均数更抗大额干扰',
                period: snapshot.period,
              ),
            ),
            SizedBox(
              width: width,
              child: _BehaviorTile(
                icon: QingheIcons.bolt_rounded,
                label: '峰值日期',
                value: highest == null
                    ? '暂无'
                    : '${highest.date.month}/${highest.date.day}',
                detail: highest == null ? '尚无支出' : moneyText(highest.expense),
                period: snapshot.period,
              ),
            ),
            SizedBox(
              width: width,
              child: _BehaviorTile(
                icon: QingheIcons.receipt_long_outlined,
                label: '最大单笔',
                value: largest == null ? '暂无' : moneyText(largest.amount),
                detail: largest == null
                    ? '尚无支出'
                    : (largest.description.isEmpty
                        ? '未命名支出'
                        : largest.description),
                period: snapshot.period,
              ),
            ),
          ],
        );
      },
    );
  }
}

class _BehaviorTile extends StatelessWidget {
  const _BehaviorTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.detail,
    required this.period,
  });

  final IconData icon;
  final String label;
  final String value;
  final String detail;
  final AnalyticsPeriod period;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      onTap: () => _openAnalyticsDetail(
        context,
        period,
        AnalyticsDetailKind.pace,
      ),
      radius: 20,
      blur: 12,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedMetricIcon(
            icon: icon,
            size: 20,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text(
            detail,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

class _InsightCard extends StatelessWidget {
  const _InsightCard({required this.insight, required this.period});

  final FinancialInsight insight;
  final AnalyticsPeriod period;

  @override
  Widget build(BuildContext context) {
    final color = _toneColor(insight.tone);
    final icon = switch (insight.tone) {
      InsightTone.positive => QingheIcons.check_circle_outline_rounded,
      InsightTone.neutral => QingheIcons.lightbulb_outline_rounded,
      InsightTone.warning => QingheIcons.warning_amber_rounded,
      InsightTone.danger => QingheIcons.error_outline_rounded,
    };
    return GlassPanel(
      onTap: () =>
          _openAnalyticsDetail(context, period, AnalyticsDetailKind.insights),
      radius: 20,
      blur: 12,
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: color.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: color, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  insight.title,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 4),
                Text(
                  insight.detail,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        height: 1.45,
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

class _TrendSection extends StatelessWidget {
  const _TrendSection({
    required this.snapshot,
    required this.showExpense,
    required this.showIncome,
    required this.onExpenseChanged,
    required this.onIncomeChanged,
  });

  final AnalyticsSnapshot snapshot;
  final bool showExpense;
  final bool showIncome;
  final ValueChanged<bool> onExpenseChanged;
  final ValueChanged<bool> onIncomeChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader('收支趋势',
            action: '详情',
            onAction: () => _openAnalyticsDetail(
                context, snapshot.period, AnalyticsDetailKind.expense)),
        GlassPanel(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
          child: Column(
            children: [
              Row(
                children: [
                  FilterChip(
                    selected: showExpense,
                    onSelected: onExpenseChanged,
                    avatar: const CircleAvatar(
                      radius: 5,
                      backgroundColor: AnalyticsPalette.expense,
                    ),
                    label: const Text('支出'),
                  ),
                  const SizedBox(width: 8),
                  FilterChip(
                    selected: showIncome,
                    onSelected: onIncomeChanged,
                    avatar: const CircleAvatar(
                      radius: 5,
                      backgroundColor: AnalyticsPalette.income,
                    ),
                    label: const Text('收入'),
                  ),
                  const Spacer(),
                  Text(
                    '拖动查看明细',
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              InteractiveTrendChart(
                series: snapshot.series,
                showExpense: showExpense,
                showIncome: showIncome,
              ),
            ],
          ),
        ),
        SectionHeader('累计净现金流',
            action: '详情',
            onAction: () => _openAnalyticsDetail(
                context, snapshot.period, AnalyticsDetailKind.cashFlow)),
        GlassPanel(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '从周期起点开始累计每个时间段的净流量',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  Text(
                    moneyText(snapshot.cashFlow),
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      color: snapshot.cashFlow >= 0
                          ? AnalyticsPalette.positive
                          : AnalyticsPalette.expense,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              CumulativeCashFlowChart(series: snapshot.series),
            ],
          ),
        ),
        SectionHeader('节奏诊断',
            action: '详情',
            onAction: () => _openAnalyticsDetail(
                context, snapshot.period, AnalyticsDetailKind.pace)),
        GlassPanel(
          child: Column(
            children: [
              _DiagnosticRow(
                icon: QingheIcons.waves_rounded,
                label: '支出波动系数',
                value: snapshot.expenseVolatility.toStringAsFixed(2),
                description: _volatilityDescription(snapshot.expenseVolatility),
                color: snapshot.expenseVolatility > 2
                    ? AnalyticsPalette.warning
                    : AnalyticsPalette.positive,
              ),
              const Divider(height: 24),
              _DiagnosticRow(
                icon: QingheIcons.event_available_rounded,
                label: '无支出日',
                value: '${snapshot.noSpendDays}天',
                description:
                    '占本周期 ${snapshot.period.calendarDays == 0 ? '0' : (snapshot.noSpendDays / snapshot.period.calendarDays * 100).toStringAsFixed(0)}%',
                color: AnalyticsPalette.positive,
              ),
              const Divider(height: 24),
              _DiagnosticRow(
                icon: QingheIcons.point_of_sale_rounded,
                label: '单笔支出分布',
                value: '均值 ${moneyText(snapshot.averageExpense)}',
                description: '中位数 ${moneyText(snapshot.medianExpense)}',
                color: Theme.of(context).colorScheme.primary,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DiagnosticRow extends StatelessWidget {
  const _DiagnosticRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.description,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final String description;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        CircleAvatar(
          backgroundColor: color.withValues(alpha: .12),
          child: Icon(icon, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(description, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _StructureSection extends StatelessWidget {
  const _StructureSection({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader('分类结构',
            action: '详情',
            onAction: () => _openAnalyticsDetail(
                context, snapshot.period, AnalyticsDetailKind.categories)),
        GlassPanel(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 16),
          child: Column(
            children: [
              DonutBreakdownChart(items: snapshot.categories),
              if (snapshot.categories.isNotEmpty)
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: snapshot.categories
                      .take(6)
                      .toList()
                      .asMap()
                      .entries
                      .map((row) {
                    final index = row.key;
                    final item = row.value;
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: AnalyticsPalette.categories[
                                index % AnalyticsPalette.categories.length],
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          '${item.name} ${(item.share * 100).toStringAsFixed(0)}%',
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                      ],
                    );
                  }).toList(growable: false),
                ),
            ],
          ),
        ),
        SectionHeader('分类排行',
            action: '详情',
            onAction: () => _openAnalyticsDetail(
                context, snapshot.period, AnalyticsDetailKind.categories)),
        if (snapshot.categories.isEmpty)
          const GlassPanel(child: Text('本期暂无支出分类数据。'))
        else
          GlassPanel(
            child: Column(
              children: snapshot.categories
                  .take(10)
                  .toList()
                  .asMap()
                  .entries
                  .map((row) {
                final index = row.key;
                final item = row.value;
                return _CategoryRankRow(
                  rank: index + 1,
                  item: item,
                  color: AnalyticsPalette
                      .categories[index % AnalyticsPalette.categories.length],
                  onTap: () => _showCategoryDetail(context, item, index),
                );
              }).toList(growable: false),
            ),
          ),
        SectionHeader('钱包流向',
            action: '详情',
            onAction: () => _openAnalyticsDetail(
                context, snapshot.period, AnalyticsDetailKind.wallets)),
        if (snapshot.wallets.isEmpty)
          const GlassPanel(child: Text('暂无钱包数据。'))
        else
          GlassPanel(
            onTap: () => _openAnalyticsDetail(
                context, snapshot.period, AnalyticsDetailKind.wallets),
            child: WalletFlowBars(wallets: snapshot.wallets),
          ),
        SectionHeader('钱包余额结构',
            action: '详情',
            onAction: () => _openAnalyticsDetail(
                context, snapshot.period, AnalyticsDetailKind.wallets)),
        GlassPanel(
          child: _WalletBalanceList(wallets: snapshot.wallets),
        ),
      ],
    );
  }

  void _showCategoryDetail(
    BuildContext context,
    CategoryAnalytics item,
    int index,
  ) {
    final rate = item.changeRate;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AnalyticsPalette
                        .categories[index % AnalyticsPalette.categories.length]
                        .withValues(alpha: .15),
                    child: Text('${index + 1}'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      item.name,
                      style: Theme.of(sheetContext)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                  ),
                  Text(
                    moneyText(item.amount),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _DetailLine(label: '本期占比', value: _percent(item.share)),
              _DetailLine(label: '交易笔数', value: '${item.count}笔'),
              _DetailLine(label: '单笔均值', value: moneyText(item.average)),
              _DetailLine(
                label: '上期支出',
                value: moneyText(item.previousAmount),
              ),
              _DetailLine(
                label: '环比变化',
                value: rate == null
                    ? '本期新增'
                    : '${rate >= 0 ? '+' : ''}${(rate * 100).toStringAsFixed(1)}%',
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryRankRow extends StatelessWidget {
  const _CategoryRankRow({
    required this.rank,
    required this.item,
    required this.color,
    required this.onTap,
  });

  final int rank;
  final CategoryAnalytics item;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final rate = item.changeRate;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .13),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$rank',
                    style: TextStyle(color: color, fontWeight: FontWeight.w900),
                  ),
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
                              item.name,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w800),
                            ),
                          ),
                          Text(
                            moneyText(item.amount),
                            style: const TextStyle(
                              fontWeight: FontWeight.w900,
                              fontFeatures: [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${item.count}笔 · 笔均 ${moneyText(item.average)}',
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ),
                          Text(
                            rate == null
                                ? '新增'
                                : '${rate >= 0 ? '+' : ''}${(rate * 100).toStringAsFixed(0)}%',
                            style: TextStyle(
                              color: rate != null && rate > 0
                                  ? AnalyticsPalette.expense
                                  : AnalyticsPalette.positive,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: item.share.clamp(0.0, 1.0).toDouble(),
                minHeight: 7,
                color: color,
                backgroundColor: color.withValues(alpha: .10),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WalletBalanceList extends StatelessWidget {
  const _WalletBalanceList({required this.wallets});

  final List<WalletAnalytics> wallets;

  @override
  Widget build(BuildContext context) {
    if (wallets.isEmpty) return const Text('暂无钱包数据。');
    final positiveTotal = wallets
        .where((wallet) => wallet.balance > 0)
        .fold<int>(0, (sum, wallet) => sum + wallet.balance);
    return Column(
      children: wallets.map((wallet) {
        final color = Color(wallet.color);
        final share = positiveTotal <= 0 || wallet.balance <= 0
            ? 0.0
            : wallet.balance / positiveTotal;
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 11,
                    height: 11,
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      wallet.name,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  Text(
                    moneyText(wallet.balance),
                    style: const TextStyle(
                      fontWeight: FontWeight.w900,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: share.clamp(0.0, 1.0).toDouble(),
                  minHeight: 7,
                  color: color,
                  backgroundColor: color.withValues(alpha: .10),
                ),
              ),
            ],
          ),
        );
      }).toList(growable: false),
    );
  }
}

class _BudgetSection extends StatelessWidget {
  const _BudgetSection({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionHeader('预算进度与预测',
            action: '详情',
            onAction: () => _openAnalyticsDetail(
                context, snapshot.period, AnalyticsDetailKind.budgets)),
        if (snapshot.budgets.isEmpty)
          const GlassPanel(
            child: Text('当前周期没有覆盖中的活动预算。'),
          )
        else
          Column(
            children: snapshot.budgets
                .map(
                  (row) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _BudgetPaceCard(row: row),
                  ),
                )
                .toList(growable: false),
          ),
        SectionHeader('报销 / 退款扣回',
            action: '详情',
            onAction: () => _openAnalyticsDetail(
                context, snapshot.period, AnalyticsDetailKind.reimbursements)),
        _ReimbursementPanel(snapshot: snapshot),
        SectionHeader('储蓄目标',
            action: '详情',
            onAction: () => _openAnalyticsDetail(
                context, snapshot.period, AnalyticsDetailKind.goals)),
        if (store.goals.isEmpty)
          const GlassPanel(child: Text('尚未设置储蓄目标。'))
        else
          GlassPanel(
            child: Column(
              children: store.goals
                  .take(6)
                  .map((goal) => _GoalAnalysisRow(goal: goal))
                  .toList(growable: false),
            ),
          ),
      ],
    );
  }
}

class _BudgetPaceCard extends StatelessWidget {
  const _BudgetPaceCard({required this.row});

  final BudgetAnalytics row;

  @override
  Widget build(BuildContext context) {
    final risk = row.isOverBudget || row.isForecastOverBudget;
    final color = row.isOverBudget
        ? AnalyticsPalette.expense
        : row.isForecastOverBudget
            ? AnalyticsPalette.warning
            : AnalyticsPalette.positive;
    return GlassPanel(
      radius: 22,
      blur: 14,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.budget.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${_shortDate(row.budget.start)} — ${_shortDate(row.budget.end)}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  row.isOverBudget
                      ? '已超支'
                      : row.isForecastOverBudget
                          ? '预测超支'
                          : '节奏正常',
                  style: TextStyle(
                      color: color, fontWeight: FontWeight.w900, fontSize: 11),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _BudgetNumber(
                  label: '已使用',
                  value: moneyText(row.spent),
                ),
              ),
              Expanded(
                child: _BudgetNumber(
                  label: '剩余',
                  value: moneyText(row.remaining),
                  color: row.remaining < 0 ? AnalyticsPalette.expense : null,
                ),
              ),
              Expanded(
                child: _BudgetNumber(
                  label: '期末预测',
                  value: moneyText(row.forecast),
                  color: risk ? color : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _LabeledProgress(
            label: '预算使用',
            value: row.spentRatio,
            trailing: '${(row.spentRatio * 100).toStringAsFixed(0)}%',
            color: color,
          ),
          const SizedBox(height: 10),
          _LabeledProgress(
            label: '时间进度',
            value: row.elapsedRatio,
            trailing: '${(row.elapsedRatio * 100).toStringAsFixed(0)}%',
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 10),
          _LabeledProgress(
            label: '小项分配',
            value: row.allocationRatio,
            trailing: '${(row.allocationRatio * 100).toStringAsFixed(0)}%',
            color: AnalyticsPalette.income,
          ),
          const SizedBox(height: 12),
          Text(
            risk
                ? '当前花费速度高于预算允许速度。预测值按照已过时间线性外推，仅用于提醒。'
                : '预算使用速度没有超过时间进度，当前节奏相对安全。',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
          ),
        ],
      ),
    );
  }
}

class _BudgetNumber extends StatelessWidget {
  const _BudgetNumber({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        const SizedBox(height: 3),
        Text(
          value,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _LabeledProgress extends StatelessWidget {
  const _LabeledProgress({
    required this.label,
    required this.value,
    required this.trailing,
    required this.color,
  });

  final String label;
  final double value;
  final String trailing;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
                child: Text(label,
                    style: Theme.of(context).textTheme.labelMedium)),
            Text(trailing, style: const TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: value.clamp(0.0, 1.0).toDouble(),
            minHeight: 8,
            color: color,
            backgroundColor: color.withValues(alpha: .11),
          ),
        ),
      ],
    );
  }
}

class _ReimbursementPanel extends StatelessWidget {
  const _ReimbursementPanel({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final declared = snapshot.reimbursed + snapshot.pendingReimbursement;
    final ratio = declared <= 0 ? 0.0 : snapshot.reimbursed / declared;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor:
                    AnalyticsPalette.reimbursement.withValues(alpha: .13),
                child: const Icon(
                  QingheIcons.request_quote_outlined,
                  color: AnalyticsPalette.reimbursement,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '本期报销 / 退款扣回进度',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      declared <= 0
                          ? '本期没有声明报销款'
                          : '已回收 ${moneyText(snapshot.reimbursed)}，待回收 ${moneyText(snapshot.pendingReimbursement)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                declared <= 0 ? '—' : '${(ratio * 100).toStringAsFixed(0)}%',
                style:
                    const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0).toDouble(),
              minHeight: 10,
              color: AnalyticsPalette.reimbursement,
              backgroundColor:
                  AnalyticsPalette.reimbursement.withValues(alpha: .11),
            ),
          ),
          if (snapshot.pendingReimbursement > 0) ...[
            const SizedBox(height: 12),
            Text(
              '待报销款到账后，会增加目标钱包余额，同时降低对应支出的预算净占用。',
              style:
                  Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}

class _GoalAnalysisRow extends StatelessWidget {
  const _GoalAnalysisRow({required this.goal});

  final Goal goal;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final currentAmount = store.goalCurrentAmount(goal);
    final ratio =
        goal.targetAmount <= 0 ? 0.0 : currentAmount / goal.targetAmount;
    final color = Color(goal.color);
    final remaining = max(0, goal.targetAmount - currentAmount);
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        children: [
          Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withValues(alpha: .13),
                child: Icon(QingheIcons.savings_outlined, color: color),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(goal.name,
                        style: const TextStyle(fontWeight: FontWeight.w900)),
                    const SizedBox(height: 2),
                    Text(
                      '还差 ${moneyText(remaining)}${goal.deadline == null ? '' : ' · 截止 ${_shortDate(goal.deadline!)}'}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              Text('${(ratio * 100).clamp(0, 999).toStringAsFixed(0)}%'),
            ],
          ),
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0).toDouble(),
              minHeight: 8,
              color: color,
              backgroundColor: color.withValues(alpha: .11),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailLine extends StatelessWidget {
  const _DetailLine({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
        ],
      ),
    );
  }
}

Color _toneColor(InsightTone tone) {
  switch (tone) {
    case InsightTone.positive:
      return AnalyticsPalette.positive;
    case InsightTone.neutral:
      return const Color(0xFF64849B);
    case InsightTone.warning:
      return AnalyticsPalette.warning;
    case InsightTone.danger:
      return AnalyticsPalette.expense;
  }
}

String _volatilityDescription(double value) {
  if (value < .8) return '每日支出较均匀';
  if (value < 1.5) return '存在少量高峰，但整体可控';
  if (value < 2.2) return '支出集中在部分日期';
  return '少数日期贡献了大部分支出';
}

String _shortDate(DateTime value) =>
    '${value.year}.${value.month.toString().padLeft(2, '0')}.${value.day.toString().padLeft(2, '0')}';

String _percent(double value) => '${(value * 100).toStringAsFixed(1)}%';
