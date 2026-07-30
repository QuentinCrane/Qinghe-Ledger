import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import 'analytics_charts.dart';
import 'analytics_period_picker.dart';
import 'analytics_detail_page.dart';
import 'domain/analytics_engine.dart';
import 'analytics_ui_components.dart';
import 'deep_dive_page.dart';

enum _AnalyticsSection { overview, trend, structure, tools }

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
  DateTime? customStart;
  DateTime? customEnd;
  _AnalyticsSection section = _AnalyticsSection.overview;
  bool showExpense = true;
  bool showIncome = true;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final period = _resolvedPeriod();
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
        toolbarHeight: 50,
        titleSpacing: 14,
        title: PopupMenuButton<_AnalyticsSection>(
          tooltip: '切换分析视图',
          initialValue: section,
          onSelected: (value) => setState(() => section = value),
          itemBuilder: (context) => const [
            PopupMenuItem(
              value: _AnalyticsSection.overview,
              child: Text('分析总览'),
            ),
            PopupMenuItem(
              value: _AnalyticsSection.trend,
              child: Text('趋势'),
            ),
            PopupMenuItem(
              value: _AnalyticsSection.structure,
              child: Text('消费结构'),
            ),
            PopupMenuItem(
              value: _AnalyticsSection.tools,
              child: Text('分析工具'),
            ),
          ],
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _sectionTitle(section),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 19.5,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -.18,
                    ),
              ),
              const SizedBox(width: 5),
              const Icon(QingheIcons.chevron_down, size: 16),
            ],
          ),
        ),
        actions: [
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
                  ),
                ),
              ),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(QingheIcons.data_exploration_rounded, size: 19),
                    SizedBox(height: 1),
                    Text(
                      '工作台',
                      style: TextStyle(fontSize: 10.4, height: 1, fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: '选择分析日期',
            onPressed: _pickAnchor,
            visualDensity: VisualDensity.compact,
            icon: const Icon(QingheIcons.today_rounded),
          ),
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onHorizontalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          if (velocity.abs() < 280) return;
          _moveSection(velocity < 0 ? 1 : -1);
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 104),
          children: [
            _PeriodSelector(
              kind: periodKind,
              period: period,
              isCustomRange: customStart != null && customEnd != null,
              onKindChanged: (value) {
                setState(() {
                  periodKind = value;
                  customStart = null;
                  customEnd = null;
                });
              },
              onPrevious: () => setState(() {
                final shifted = period.shift(-1);
                if (shifted.customRange) {
                  customStart = shifted.start;
                  customEnd = DateTime(
                    shifted.end.year,
                    shifted.end.month,
                    shifted.end.day,
                  );
                } else {
                  anchor = shifted.anchor;
                }
              }),
              onNext: () => setState(() {
                final shifted = period.shift(1);
                if (shifted.customRange) {
                  customStart = shifted.start;
                  customEnd = DateTime(
                    shifted.end.year,
                    shifted.end.month,
                    shifted.end.day,
                  );
                } else {
                  anchor = shifted.anchor;
                }
              }),
              onPickCustomRange: _pickCustomRange,
              onClearCustomRange: () => setState(() {
                customStart = null;
                customEnd = null;
              }),
            ),
            const SizedBox(height: 10),
            if (section == _AnalyticsSection.overview) ...[
              _FinancialPulseHero(
                snapshot: snapshot,
                showHealthScore: store.showHealthScore,
              ),
              const SizedBox(height: 10),
              _KpiSummaryStrip(snapshot: snapshot),
              const SizedBox(height: 12),
            ],
            AnimatedSwitcher(
              duration: LedgerScope.of(context).reducedMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 260),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              transitionBuilder: (child, animation) {
                final curved = CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOutCubic,
                );
                return FadeTransition(
                  opacity: curved,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(.025, 0),
                      end: Offset.zero,
                    ).animate(curved),
                    child: child,
                  ),
                );
              },
              child: KeyedSubtree(
                key: ValueKey('${period.label}-${section.name}'),
                child: _buildSection(context, snapshot),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _sectionTitle(_AnalyticsSection value) => switch (value) {
        _AnalyticsSection.overview => '分析',
        _AnalyticsSection.trend => '趋势',
        _AnalyticsSection.structure => '消费结构',
        _AnalyticsSection.tools => '分析工具',
      };

  void _moveSection(int delta) {
    final values = _AnalyticsSection.values;
    final next = (section.index + delta).clamp(0, values.length - 1).toInt();
    if (next != section.index) {
      setState(() => section = values[next]);
    }
  }

  AnalyticsPeriod _resolvedPeriod() {
    if (customStart != null && customEnd != null) {
      return AnalyticsPeriod.customRange(customStart!, customEnd!);
    }
    return AnalyticsPeriod.fromAnchor(periodKind, anchor);
  }

  Future<void> _pickAnchor() async {
    if (customStart != null && customEnd != null) {
      await _pickCustomRange();
      return;
    }
    final value = await showQingheAnalyticsPeriodPicker(
      context: context,
      initialAnchor: anchor,
      kind: periodKind,
    );
    if (value != null && mounted) {
      setState(() {
        anchor = value;
        customStart = null;
        customEnd = null;
      });
    }
  }

  Future<void> _pickCustomRange() async {
    final current = _resolvedPeriod();
    final value = await showQingheDateRangePicker(
      context: context,
      initialStart: customStart ?? current.start,
      initialEnd: customEnd ?? DateTime(
        current.end.year,
        current.end.month,
        current.end.day,
      ),
      title: '自选分析时间段',
    );
    if (value != null && mounted) {
      setState(() {
        customStart = value.start;
        customEnd = value.end;
      });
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
      case _AnalyticsSection.tools:
        return _ToolsSection(snapshot: snapshot);
    }
  }
}

class _PeriodSelector extends StatelessWidget {
  const _PeriodSelector({
    required this.kind,
    required this.period,
    required this.isCustomRange,
    required this.onKindChanged,
    required this.onPrevious,
    required this.onNext,
    required this.onPickCustomRange,
    required this.onClearCustomRange,
  });

  final AnalyticsPeriodKind kind;
  final AnalyticsPeriod period;
  final bool isCustomRange;
  final ValueChanged<AnalyticsPeriodKind> onKindChanged;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onPickCustomRange;
  final VoidCallback onClearCustomRange;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnalyticsSurfaceCard(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      radius: 17,
      showShadow: false,
      child: Column(
        children: [
          AnalyticsSegmentedControl(
            compact: false,
            options: [
              AnalyticsSegmentOption(
                label: '月度',
                selected: !isCustomRange && kind == AnalyticsPeriodKind.month,
                onTap: () => onKindChanged(AnalyticsPeriodKind.month),
              ),
              AnalyticsSegmentOption(
                label: '季度',
                selected: !isCustomRange && kind == AnalyticsPeriodKind.quarter,
                onTap: () => onKindChanged(AnalyticsPeriodKind.quarter),
              ),
              AnalyticsSegmentOption(
                label: '年度',
                selected: !isCustomRange && kind == AnalyticsPeriodKind.year,
                onTap: () => onKindChanged(AnalyticsPeriodKind.year),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 40,
            child: Row(
              children: [
                SizedBox(
                  width: 42,
                  height: 40,
                  child: IconButton(
                    tooltip: '上一周期',
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    onPressed: onPrevious,
                    icon: const Icon(
                      QingheIcons.chevron_left_rounded,
                      size: 22,
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        isCustomRange ? '自选时间段' : period.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                              fontSize: 15.2,
                              height: 1.05,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -.08,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_shortDate(period.start)} — ${_shortDate(period.end)}',
                        maxLines: 1,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                              fontSize: 11.2,
                              height: 1.1,
                              fontWeight: FontWeight.w500,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 42,
                  height: 40,
                  child: IconButton(
                    tooltip: '下一周期',
                    padding: EdgeInsets.zero,
                    visualDensity: VisualDensity.compact,
                    onPressed: onNext,
                    icon: const Icon(
                      QingheIcons.chevron_right_rounded,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: onPickCustomRange,
                  icon: const Icon(QingheIcons.calendar, size: 16),
                  label: Text(isCustomRange ? '重新选择时间段' : '自选时间段'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(34),
                    visualDensity: VisualDensity.compact,
                    textStyle: const TextStyle(
                      fontSize: 11.8,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              if (isCustomRange) ...[
                const SizedBox(width: 8),
                TextButton(
                  onPressed: onClearCustomRange,
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    textStyle: const TextStyle(
                      fontSize: 11.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  child: const Text('返回月/季/年'),
                ),
              ],
            ],
          ),
        ],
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
    final status = snapshot.healthScore >= 85
        ? '财务节奏优秀'
        : snapshot.healthScore >= 70
            ? '整体运行稳定'
            : snapshot.healthScore >= 55
                ? '存在可优化空间'
                : '需要重点关注';
    final amount =
        '${positive ? '+' : '-'}${moneyText(snapshot.cashFlow.abs())}';

    return GestureDetector(
      onTap: () => _openAnalyticsDetail(
        context,
        snapshot.period,
        AnalyticsDetailKind.cashFlow,
      ),
      child: RepaintBoundary(
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: scheme.outlineVariant.withValues(alpha: .5),
            ),
            color: Color.alphaBlend(
              scheme.primary.withValues(alpha: .04),
              scheme.surfaceContainerLowest,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: .02),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              QingheIcons.monitor_heart_outlined,
                              size: 16,
                              color: scheme.primary,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '财务脉搏',
                              style: TextStyle(
                                color: scheme.primary,
                                fontSize: 13,
                                height: 1,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(
                                status,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(
                                      color: scheme.onSurfaceVariant,
                                      fontSize: 11.2,
                                      height: 1,
                                      fontWeight: FontWeight.w600,
                                    ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          amount,
                          maxLines: 1,
                          style: TextStyle(
                            color: pulseColor,
                            fontSize: 31,
                            height: .98,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -.8,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          positive ? '本期净现金流' : '本期现金流缺口',
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                color: scheme.onSurfaceVariant,
                                fontSize: 11.2,
                                height: 1,
                                fontWeight: FontWeight.w500,
                              ),
                        ),
                      ],
                    ),
                  ),
                  if (showHealthScore) ...[
                    const SizedBox(width: 14),
                    _HealthRing(
                      score: snapshot.healthScore,
                      color: pulseColor,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Container(
                height: 1,
                color: scheme.outlineVariant.withValues(alpha: .45),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _HeroMiniMetric(
                      label: '净结余率',
                      value: snapshot.savingsRateDisplay,
                      icon: QingheIcons.savings_outlined,
                    ),
                  ),
                  const _HeroMetricDivider(),
                  Expanded(
                    child: _HeroMiniMetric(
                      label: '无支出日',
                      value: '${snapshot.noSpendDays}天',
                      icon: QingheIcons.self_improvement_rounded,
                    ),
                  ),
                  const _HeroMetricDivider(),
                  Expanded(
                    child: _HeroMiniMetric(
                      label: '待报销',
                      value: moneyText(snapshot.pendingReimbursement),
                      icon: QingheIcons.request_quote_outlined,
                    ),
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
            strokeWidth: 5.4,
            strokeCap: StrokeCap.round,
            color: color,
            backgroundColor: color.withValues(alpha: .14),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$score',
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                    height: 1,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '健康',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        fontSize: 11.1,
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

class _HeroMetricDivider extends StatelessWidget {
  const _HeroMetricDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 31,
      color: Theme.of(context)
          .colorScheme
          .outlineVariant
          .withValues(alpha: .55),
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
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 5),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 14, color: scheme.primary),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontSize: 10.3,
                        height: 1,
                      ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 14.2,
                height: 1,
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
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
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 8),
      radius: 16,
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
      height: 35,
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
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  color: color,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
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
    return AnalyticsSegmentedControl(
      compact: true,
      options: [
        AnalyticsSegmentOption(
          label: '总览',
          selected: value == _AnalyticsSection.overview,
          onTap: () => onChanged(_AnalyticsSection.overview),
        ),
        AnalyticsSegmentOption(
          label: '趋势',
          selected: value == _AnalyticsSection.trend,
          onTap: () => onChanged(_AnalyticsSection.trend),
        ),
        AnalyticsSegmentOption(
          label: '结构',
          selected: value == _AnalyticsSection.structure,
          onTap: () => onChanged(_AnalyticsSection.structure),
        ),
      ],
    );
  }
}

class _OverviewSection extends StatelessWidget {
  const _OverviewSection({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _OverviewSectionHeader(
          title: '收支趋势',
          action: '详情',
          onAction: () => _openAnalyticsDetail(
            context,
            snapshot.period,
            AnalyticsDetailKind.trend,
          ),
        ),
        GlassPanel(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(8, 7, 8, 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  _ChartLegendDot(
                    label: '收入',
                    color: AnalyticsPalette.income,
                  ),
                  const SizedBox(width: 10),
                  _ChartLegendDot(
                    label: '支出',
                    color: AnalyticsPalette.expense,
                  ),
                  const Spacer(),
                  Text(
                    '轻点查看节点',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontSize: 10.5,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 0),
              InteractiveTrendChart(
                series: snapshot.series,
                height: 136,
              ),
            ],
          ),
        ),
        if (snapshot.insights.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 9),
            child: _InsightCard(
              insight: snapshot.insights.first,
              period: snapshot.period,
            ),
          ),
      ],
    );
  }
}

class _OverviewSectionHeader extends StatelessWidget {
  const _OverviewSectionHeader({
    required this.title,
    required this.action,
    required this.onAction,
  });

  final String title;
  final String action;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 6, 2, 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 17.2,
                    height: 1,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -.18,
                  ),
            ),
          ),
          InkWell(
            onTap: onAction,
            borderRadius: BorderRadius.circular(999),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              child: Text(
                action,
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: scheme.primary,
                      fontSize: 11.3,
                      height: 1,
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
          ),
        ],
      ),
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
  const essentialCategoryIds = <String>{
    'housing',
    'rent',
    'utilities',
    'transport',
    'medical',
    'insurance',
    'education',
    'telecom',
    'loan',
  };
  const essentialCategoryNames = <String>{
    '居住',
    '房租',
    '住房',
    '水电',
    '燃气',
    '物业',
    '餐饮',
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
  };
  final categoryTotal = snapshot.categories.fold<int>(
    0,
    (sum, item) => sum + item.amount,
  );
  final essentialCategoryAmount = snapshot.categories
      .where(
        (item) =>
            essentialCategoryIds.contains(item.categoryId) ||
            essentialCategoryNames.contains(item.name),
      )
      .fold<int>(0, (sum, item) => sum + item.amount);
  final essentialRatio =
      categoryTotal > 0 ? essentialCategoryAmount / categoryTotal : 0.0;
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

class _MoneyFlowCard extends StatelessWidget {
  const _MoneyFlowCard({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final flow = _deriveMoneyFlowSummary(snapshot);
    final scheme = Theme.of(context).colorScheme;
    return AnalyticsChartCard(
      label: '本期流入分配至必要支出、弹性消费与储蓄沉淀或资金缺口',
      onTap: () => _openAnalyticsDetail(
        context,
        snapshot.period,
        AnalyticsDetailKind.cashFlow,
      ),
      padding: const EdgeInsets.fromLTRB(12, 11, 12, 10),
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedMoneyFlowChart(
            height: 228,
            inflow: flow.inflow,
            destinations: [
              MoneyFlowDestination(
                label: '必要支出',
                amount: flow.essential,
                color: const Color(0xFF5FAE94),
                icon: QingheIcons.receipt_long_outlined,
                subtitle:
                    '${_shareText(flow.essential, max(1, snapshot.expense))} 支出',
              ),
              MoneyFlowDestination(
                label: '弹性消费',
                amount: flow.flexible,
                color: const Color(0xFFD3A65C),
                icon: QingheIcons.shopping,
                subtitle:
                    '${_shareText(flow.flexible, max(1, snapshot.expense))} 支出',
              ),
              MoneyFlowDestination(
                label: flow.hasDeficit ? '资金缺口' : '储蓄沉淀',
                amount: flow.reserveOrGap,
                color: flow.hasDeficit
                    ? const Color(0xFFD97867)
                    : const Color(0xFF6F91BA),
                icon: flow.hasDeficit
                    ? QingheIcons.warning_amber_rounded
                    : QingheIcons.savings_outlined,
                subtitle: flow.hasDeficit
                    ? '需要补充资金'
                    : '${_shareText(flow.reserveOrGap, max(1, flow.inflow))} 流入',
                reverse: flow.hasDeficit,
              ),
            ],
          ),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(9, 6, 9, 6),
            decoration: BoxDecoration(
              color: scheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              flow.hasDeficit
                  ? '本期支出高于资金流入，建议优先核对大额支出与弹性消费。'
                  : '本期支出后仍有资金沉淀，可继续结合预算观察消费弹性。',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    height: 1.28,
                    fontSize: 11.4,
                    color: scheme.onSurfaceVariant,
                  ),
            ),
          ),
        ],
      ),
    );
  }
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
  const _InsightCard({
    required this.insight,
    required this.period,
    this.values = const [],
  });

  final FinancialInsight insight;
  final AnalyticsPeriod period;
  final List<int> values;

  @override
  Widget build(BuildContext context) {
    final color = _toneColor(insight.tone);
    void openDetail() =>
        _openAnalyticsDetail(context, period, AnalyticsDetailKind.insights);

    return AnalyticsSurfaceCard(
      onTap: values.isEmpty ? openDetail : null,
      radius: 20,
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      insight.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      insight.detail,
                      maxLines: values.isEmpty ? 3 : 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            height: 1.3,
                    fontSize: 10.5,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              if (values.isNotEmpty) ...[
                const SizedBox(width: 12),
                SizedBox(
                  width: 102,
                  height: 62,
                  child: CustomPaint(
                    painter: _InsightTrendPainter(
                      values: values,
                      color: color,
                      gridColor: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                ),
              ] else ...[
                const SizedBox(width: 8),
                Icon(
                  QingheIcons.chevron_right,
                  size: 18,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ],
            ],
          ),
          if (values.isNotEmpty) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: openDetail,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 5,
                  ),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(QingheIcons.receipt_long_outlined, size: 14),
                label: const Text('查看详情'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InsightTrendPainter extends CustomPainter {
  const _InsightTrendPainter({
    required this.values,
    required this.color,
    required this.gridColor,
  });

  final List<int> values;
  final Color color;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      Paint()
        ..color = gridColor.withValues(alpha: .55)
        ..strokeWidth = 1,
    );
    final maximum = max(1, values.reduce(max));
    final points = List.generate(values.length, (index) {
      final x = values.length == 1
          ? size.width / 2
          : size.width * index / (values.length - 1);
      final y = size.height - 4 - (size.height - 10) * values[index] / maximum;
      return Offset(x, y);
    });
    if (points.length == 1) {
      canvas.drawCircle(points.first, 3, Paint()..color = color);
      return;
    }
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final point in points.skip(1)) {
      path.lineTo(point.dx, point.dy);
    }
    final area = Path.from(path)
      ..lineTo(points.last.dx, size.height)
      ..lineTo(points.first.dx, size.height)
      ..close();
    canvas.drawPath(area, Paint()..color = color.withValues(alpha: .09));
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _InsightTrendPainter oldDelegate) {
    return oldDelegate.values != values ||
        oldDelegate.color != color ||
        oldDelegate.gridColor != gridColor;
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
    final scheme = Theme.of(context).colorScheme;
    final visibleSeries = snapshot.series
        .map(
          (point) => AnalyticsSeriesPoint(
            start: point.start,
            end: point.end,
            label: point.label,
            expense: showExpense ? point.expense : 0,
            income: showIncome ? point.income : 0,
            reimbursed: point.reimbursed,
            cashReimbursed: point.cashReimbursed,
          ),
        )
        .toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 4, 2, 2),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      snapshot.period.label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '趋势范围与顶部月度 / 季度 / 年度及日历保持一致',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                    ),
                  ],
                ),
              ),
              _CompactTrendToggle(
                label: '收入',
                color: AnalyticsPalette.income,
                value: showIncome,
                onChanged: onIncomeChanged,
              ),
              const SizedBox(width: 8),
              _CompactTrendToggle(
                label: '支出',
                color: AnalyticsPalette.expense,
                value: showExpense,
                onChanged: onExpenseChanged,
              ),
            ],
          ),
        ),
        const _AnalysisSectionHeader(title: '收支趋势'),
        AnalyticsChartCard(
          label: '当前统计范围内的收入与支出趋势',
          onTap: () => _openAnalyticsDetail(
            context,
            snapshot.period,
            AnalyticsDetailKind.expense,
          ),
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
          radius: 18,
          child: InteractiveTrendChart(
            series: visibleSeries,
            height: 230,
            showExpense: showExpense,
            showIncome: showIncome,
          ),
        ),
        const _AnalysisSectionHeader(title: '累计现金流'),
        AnalyticsChartCard(
          label: '当前统计范围内累计净现金流',
          onTap: () => _openAnalyticsDetail(
            context,
            snapshot.period,
            AnalyticsDetailKind.cashFlow,
          ),
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
          radius: 18,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '当前累计净现金流',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                '${snapshot.cashFlow >= 0 ? '+' : '-'}${moneyText(snapshot.cashFlow.abs())}',
                style: TextStyle(
                  color: snapshot.cashFlow >= 0
                      ? AnalyticsPalette.positive
                      : AnalyticsPalette.expense,
                  fontWeight: FontWeight.w900,
                  fontSize: 24,
                  height: 1.05,
                ),
              ),
              const SizedBox(height: 4),
              CumulativeCashFlowChart(
                series: visibleSeries,
                events: snapshot.cashFlowEvents,
                height: 210,
              ),
            ],
          ),
        ),
        const _AnalysisSectionHeader(title: '每周消费节奏'),
        AnalyticsChartCard(
          label: '按星期展示当前统计范围内的支出节奏',
          onTap: () => _openAnalyticsDetail(
            context,
            snapshot.period,
            AnalyticsDetailKind.pace,
          ),
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
          radius: 18,
          child: SizedBox(
            height: 168,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _WeekdayBars(items: snapshot.weekdayPace)),
                const SizedBox(width: 12),
                SizedBox(
                  width: 104,
                  child: _WeeklyPaceInsight(items: snapshot.weekdayPace),
                ),
              ],
            ),
          ),
        ),
        const _AnalysisSectionHeader(title: '消费热力日历'),
        AnalyticsChartCard(
          label: '点击进入消费热力日历详情',
          onTap: () => _openAnalyticsDetail(
            context,
            snapshot.period,
            AnalyticsDetailKind.heatmap,
          ),
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
          radius: 18,
          child: SpendingHeatmap(days: snapshot.heatmap),
        ),
      ],
    );
  }
}

class _CompactTrendToggle extends StatelessWidget {
  const _CompactTrendToggle({
    required this.label,
    required this.color,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final Color color;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: BorderRadius.circular(999),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(color: color, shape: BoxShape.circle),
            ),
            const SizedBox(width: 4),
            Text(label, style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(width: 4),
            AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 160),
              width: 28,
              height: 16,
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: value ? scheme.primary : scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(99),
              ),
              alignment: value ? Alignment.centerRight : Alignment.centerLeft,
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerLowest,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnalysisSectionHeader extends StatelessWidget {
  const _AnalysisSectionHeader({required this.title, this.note});

  final String title;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 12, 2, 7),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -.2,
                  ),
            ),
          ),
          if (note != null)
            Text(
              note!,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
            ),
        ],
      ),
    );
  }
}

class _WeekdayBars extends StatelessWidget {
  const _WeekdayBars({required this.items});

  final List<WeekdayPace> items;

  @override
  Widget build(BuildContext context) {
    final maximum = items.fold<int>(1, (value, item) => max(value, item.expense));
    return SizedBox(
      height: 156,
      child: Stack(
        children: [
          Positioned.fill(
            bottom: 38,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: List.generate(
                4,
                (_) => Divider(
                  height: 1,
                  color: Theme.of(context)
                      .colorScheme
                      .outlineVariant
                      .withValues(alpha: .45),
                ),
              ),
            ),
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: items.map((item) {
              final ratio = item.expense / maximum;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.bottomCenter,
                          child: Container(
                            width: double.infinity,
                            constraints: const BoxConstraints(maxWidth: 28),
                            height: 100 * ratio,
                            decoration: BoxDecoration(
                              color: AnalyticsPalette.expense.withValues(alpha: .82),
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(5),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        item.label,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              fontSize: 10.5,
                            ),
                      ),
                      Text(
                        '${item.count}笔',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                              fontSize: 10.5,
                            ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(growable: false),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            bottom: 38,
            child: IgnorePointer(
              child: CustomPaint(
                painter: _WeekdayTrendPainter(
                  items: items,
                  maximum: maximum,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeekdayTrendPainter extends CustomPainter {
  const _WeekdayTrendPainter({
    required this.items,
    required this.maximum,
    required this.color,
  });

  final List<WeekdayPace> items;
  final int maximum;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (items.length < 2) return;
    final points = List.generate(items.length, (index) {
      final x = size.width * (index + .5) / items.length;
      final ratio = items[index].expense / max(1, maximum);
      return Offset(x, size.height * (1 - ratio));
    });
    final paint = Paint()
      ..color = color.withValues(alpha: .66)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (var index = 0; index < points.length - 1; index++) {
      final start = points[index];
      final end = points[index + 1];
      final distance = (end - start).distance;
      for (var offset = 0.0; offset < distance; offset += 7) {
        final from = Offset.lerp(start, end, offset / distance)!;
        final to = Offset.lerp(start, end, min(1, (offset + 4) / distance))!;
        canvas.drawLine(from, to, paint);
      }
    }
    for (final point in points) {
      canvas.drawCircle(point, 3, Paint()..color = color);
      canvas.drawCircle(point, 1.4, Paint()..color = Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _WeekdayTrendPainter oldDelegate) {
    return oldDelegate.items != items ||
        oldDelegate.maximum != maximum ||
        oldDelegate.color != color;
  }
}

class _WeeklyPaceInsight extends StatelessWidget {
  const _WeeklyPaceInsight({required this.items});

  final List<WeekdayPace> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final peak = items.reduce(
      (left, right) => left.expense >= right.expense ? left : right,
    );
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 10, 9, 9),
      decoration: BoxDecoration(
        color: AnalyticsPalette.positive.withValues(alpha: .075),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 29,
            height: 27,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AnalyticsPalette.positive.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: const Icon(
              QingheIcons.leaf,
              size: 17,
              color: AnalyticsPalette.positive,
            ),
          ),
          const Spacer(),
          Text(
            '${peak.label}支出最高',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                  height: 1.25,
                  fontSize: 11.8,
                ),
          ),
          const SizedBox(height: 4),
          Text(
            '可尝试在此前规划消费。',
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                  height: 1.35,
                  fontSize: 10.5,
                ),
          ),
        ],
      ),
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
    final activeCategories = snapshot.categories
        .where((item) => item.amount > 0)
        .toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnalyticsSurfaceCard(
          radius: 18,
          padding: const EdgeInsets.fromLTRB(12, 11, 12, 8),
          onTap: () => _openAnalyticsDetail(
            context,
            snapshot.period,
            AnalyticsDetailKind.categories,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '消费结构',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 2),
              Text(
                '本期净支出',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
              DonutBreakdownChart(
                items: activeCategories,
                height: 236,
              ),
            ],
          ),
        ),
        const _AnalysisSectionHeader(
          title: '资金去向',
          note: '单位：元',
        ),
        _MoneyFlowCard(snapshot: snapshot),
        const _AnalysisSectionHeader(title: '值得关注'),
        if (snapshot.insights.isEmpty)
          const AnalyticsConclusionCard(
            title: '暂无需要重点关注的项目',
            message: '继续记录流水，系统会在数据充足后提示值得复核的变化。',
            color: AnalyticsPalette.positive,
          )
        else
          _InsightCard(
            insight: snapshot.insights.first,
            period: snapshot.period,
            values: snapshot.series
                .map((point) => point.expense)
                .toList(growable: false),
          ),
      ],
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
              const SizedBox(height: 5),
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

class _ToolsSection extends StatelessWidget {
  const _ToolsSection({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _OverviewSectionHeader(
          title: '分析工作台',
          action: '高级筛选',
          onAction: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => DeepDiveAnalyticsPage(
                initialStart: snapshot.period.start,
                initialEnd: snapshot.period.end,
              ),
            ),
          ),
        ),
        AnalyticsSurfaceCard(
          radius: 18,
          padding: const EdgeInsets.all(9),
          child: GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.55,
            children: [
              _AnalyticsToolTile(
                label: '钱包分析',
                value: '${snapshot.wallets.length} 个钱包',
                icon: QingheIcons.wallet,
                color: AnalyticsPalette.income,
                onTap: () => _openAnalyticsDetail(
                  context,
                  snapshot.period,
                  AnalyticsDetailKind.wallets,
                ),
              ),
              _AnalyticsToolTile(
                label: '预算分析',
                value: '${snapshot.budgets.length} 个预算',
                icon: QingheIcons.calculator,
                color: AnalyticsPalette.warning,
                onTap: () => _openAnalyticsDetail(
                  context,
                  snapshot.period,
                  AnalyticsDetailKind.budgets,
                ),
              ),
              _AnalyticsToolTile(
                label: '报销退款',
                value: moneyText(snapshot.pendingReimbursement),
                icon: QingheIcons.repeat,
                color: AnalyticsPalette.reimbursement,
                onTap: () => _openAnalyticsDetail(
                  context,
                  snapshot.period,
                  AnalyticsDetailKind.reimbursements,
                ),
              ),
              _AnalyticsToolTile(
                label: '储蓄目标',
                value: '${store.goals.length} 个目标',
                icon: QingheIcons.target,
                color: AnalyticsPalette.positive,
                onTap: () => _openAnalyticsDetail(
                  context,
                  snapshot.period,
                  AnalyticsDetailKind.goals,
                ),
              ),
              _AnalyticsToolTile(
                label: '自动洞察',
                value: '${snapshot.insights.length} 条提醒',
                icon: QingheIcons.lightbulb,
                color: AnalyticsPalette.expense,
                onTap: () => _openAnalyticsDetail(
                  context,
                  snapshot.period,
                  AnalyticsDetailKind.insights,
                ),
              ),
              _AnalyticsToolTile(
                label: '消费日历',
                value: '${snapshot.noSpendDays} 天无支出',
                icon: QingheIcons.calendar,
                color: AnalyticsPalette.positive,
                onTap: () => _openAnalyticsDetail(
                  context,
                  snapshot.period,
                  AnalyticsDetailKind.heatmap,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        _BudgetSection(snapshot: snapshot),
      ],
    );
  }
}

class _AnalyticsToolTile extends StatelessWidget {
  const _AnalyticsToolTile({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: Color.alphaBlend(
        color.withValues(alpha: .045),
        scheme.surfaceContainerLowest,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
        side: BorderSide(color: color.withValues(alpha: .15)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 11, 11, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 23, color: color),
              ),
              const SizedBox(height: 9),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.0,
                  height: 1,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: scheme.onSurfaceVariant,
                  fontSize: 11.5,
                  height: 1,
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
