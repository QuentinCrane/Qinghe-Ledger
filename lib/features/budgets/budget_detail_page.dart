import 'dart:math' as math;
import 'dart:ui';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/qinghe_icons.dart';
import '../../core/qinghe_motion.dart';
import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../state/ledger_store.dart';
import '../../widgets/qinghe_widgets.dart';
import 'budget_editor_page.dart';

class BudgetCategoryDetailPage extends StatelessWidget {
  const BudgetCategoryDetailPage({
    super.key,
    required this.budgetId,
    required this.itemId,
  });

  final String budgetId;
  final String itemId;

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final budget = store.budgetById(budgetId);
    final item = store.budgetItems.where((candidate) => candidate.id == itemId).firstOrNull;
    if (budget == null || item == null) {
      return const Scaffold(body: Center(child: Text('预算已不存在')));
    }
    final spent = store.spentForItem(item.id);
    final progress = item.amount <= 0 ? 0.0 : spent / item.amount;
    final remaining = item.amount - spent;
    final scheme = Theme.of(context).colorScheme;
    final itemColor = Color(item.color);
    final riskDate = _predictExhaustionDate(store, budget, item, spent);

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        title: const Text(
          '分类预算详情',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.push<void>(
              context,
              QinghePageRoute(
                builder: (_) => BudgetEditorPage(
                  existingBudget: budget,
                  initialDate: budget.start,
                ),
              ),
            ),
            child: const Text('编辑预算'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 112),
        children: [
          GlassPanel(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: itemColor.withValues(alpha: .13),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        iconFromName(item.icon),
                        color: itemColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        item.name,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w900,
                            ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: progress >= .9
                            ? scheme.errorContainer
                            : scheme.primaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        progress >= 1
                            ? '已超支'
                            : progress >= .9
                                ? '需关注'
                                : '进行中',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: progress >= .9
                              ? scheme.onErrorContainer
                              : scheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _DetailMetric(
                        label: '预算金额',
                        value: item.amount,
                      ),
                    ),
                    Expanded(
                      child: _DetailMetric(label: '已使用', value: spent),
                    ),
                    Expanded(
                      child: _DetailMetric(
                        label: remaining >= 0 ? '剩余' : '超出',
                        value: remaining.abs(),
                        color: remaining < 0 ? scheme.error : scheme.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    minHeight: 7,
                    value: progress.clamp(0, 1).toDouble(),
                    backgroundColor: scheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation(
                      progress >= .9 ? const Color(0xFFFF633D) : itemColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          CompactSectionTitle(
            title: '每日支出趋势',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: scheme.surfaceContainer,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '按日',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          GlassPanel(
            padding: const EdgeInsets.fromLTRB(8, 16, 12, 10),
            child: SizedBox(
              height: 260,
              child: _BudgetTrendChart(
                store: store,
                budget: budget,
                item: item,
              ),
            ),
          ),
          const SizedBox(height: 14),
          GlassPanel(
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: scheme.errorContainer,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    QingheIcons.error_outline_rounded,
                    color: scheme.error,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '预算提醒',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        riskDate == null
                            ? '当前消费速度平稳，预计不会在周期结束前超出预算。'
                            : '按当前速度，预计 ${DateFormat('M月d日').format(riskDate)} 超出预算。',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(QingheIcons.next, size: 18),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                final ledger = LedgerScope.read(context);
                ledger.setTab(1);
                Navigator.popUntil(context, (route) => route.isFirst);
              },
              child: const Text('查看相关流水'),
            ),
          ),
        ],
      ),
    );
  }

  static DateTime? _predictExhaustionDate(
    LedgerStore store,
    Budget budget,
    BudgetItem item,
    int spent,
  ) {
    final now = DateTime.now();
    final elapsed = now.difference(budget.start).inDays + 1;
    if (elapsed <= 0 || spent <= 0 || spent >= item.amount) return null;
    final daily = spent / elapsed;
    if (daily <= 0) return null;
    final daysToLimit = (item.amount / daily).ceil() - 1;
    final predicted = budget.start.add(Duration(days: daysToLimit));
    return predicted.isBefore(budget.end) ? predicted : null;
  }
}

class _DetailMetric extends StatelessWidget {
  const _DetailMetric({required this.label, required this.value, this.color});

  final String label;
  final int value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
        const SizedBox(height: 4),
        MoneyText(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: color,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}

class _BudgetTrendChart extends StatelessWidget {
  const _BudgetTrendChart({
    required this.store,
    required this.budget,
    required this.item,
  });

  final LedgerStore store;
  final Budget budget;
  final BudgetItem item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = Color(item.color);
    final start = DateTime(budget.start.year, budget.start.month, budget.start.day);
    final end = DateTime(budget.end.year, budget.end.month, budget.end.day);
    final dayCount = math.max(1, end.difference(start).inDays + 1);
    final daily = List<int>.filled(dayCount, 0);
    for (final entry in store.entries) {
      if (entry.type != EntryType.expense ||
          entry.excludeFromAnalytics ||
          entry.budgetItemId != item.id ||
          entry.date.isBefore(start) ||
          entry.date.isAfter(budget.end)) {
        continue;
      }
      final day = DateTime(entry.date.year, entry.date.month, entry.date.day)
          .difference(start)
          .inDays;
      if (day >= 0 && day < daily.length) {
        daily[day] += entry.budgetImpact;
      }
    }

    var running = 0;
    final actualSpots = <FlSpot>[];
    final plannedSpots = <FlSpot>[];
    for (var index = 0; index < dayCount; index++) {
      running += daily[index];
      actualSpots.add(FlSpot(index.toDouble(), running / 100));
      plannedSpots.add(
        FlSpot(
          index.toDouble(),
          item.amount / 100 * ((index + 1) / dayCount),
        ),
      );
    }
    final maxValue = math.max(
      item.amount / 100,
      actualSpots.fold<double>(0, (max, spot) => math.max(max, spot.y)),
    );
    final scale = _niceScale(maxValue * 1.15);
    final xInterval = math.max(1.0, (dayCount - 1) / 4);

    return LineChart(
      LineChartData(
        minX: 0,
        maxX: math.max(1, dayCount - 1).toDouble(),
        minY: 0,
        maxY: scale.max,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: scale.interval,
          getDrawingHorizontalLine: (_) => FlLine(
            color: scheme.outlineVariant.withValues(alpha: .48),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: scale.interval,
              reservedSize: 46,
              getTitlesWidget: (value, meta) => SideTitleWidget(
                meta: meta,
                space: 7,
                child: Text(
                  _axisMoney(value),
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: xInterval,
              reservedSize: 30,
              getTitlesWidget: (value, meta) {
                final index = value.round().clamp(0, dayCount - 1).toInt();
                final date = start.add(Duration(days: index));
                return SideTitleWidget(
                  meta: meta,
                  space: 8,
                  child: Text(
                    dayCount > 100
                        ? DateFormat('M月').format(date)
                        : DateFormat('M/d').format(date),
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                  ),
                );
              },
            ),
          ),
        ),
        lineTouchData: LineTouchData(
          touchTooltipData: LineTouchTooltipData(
            tooltipRoundedRadius: 14,
            getTooltipItems: (spots) => spots.map((spot) {
              final index = spot.x.round().clamp(0, dayCount - 1).toInt();
              final date = start.add(Duration(days: index));
              final series = spot.barIndex == 0 ? '实际支出' : '预算线';
              return LineTooltipItem(
                '${DateFormat('M月d日').format(date)}\n$series  ¥${spot.y.toStringAsFixed(0)}',
                TextStyle(
                  color: spot.barIndex == 0 ? color : scheme.onSurface,
                  fontWeight: FontWeight.w800,
                ),
              );
            }).toList(),
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: actualSpots,
            isCurved: true,
            curveSmoothness: .22,
            color: color,
            barWidth: 3,
            dotData: const FlDotData(show: false),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  color.withValues(alpha: .22),
                  color.withValues(alpha: .015),
                ],
              ),
            ),
          ),
          LineChartBarData(
            spots: plannedSpots,
            isCurved: false,
            color: scheme.onSurfaceVariant.withValues(alpha: .55),
            barWidth: 2,
            dashArray: const [6, 5],
            dotData: const FlDotData(show: false),
          ),
        ],
      ),
      duration: QingheMotion.resolve(context, QingheMotion.data),
      curve: QingheMotion.enter,
    );
  }
}

class _NiceScale {
  const _NiceScale(this.max, this.interval);
  final double max;
  final double interval;
}

_NiceScale _niceScale(double value) {
  if (!value.isFinite || value <= 0) return const _NiceScale(100, 25);
  final rawInterval = value / 4;
  final magnitude = math.pow(10, (math.log(rawInterval) / math.ln10).floor());
  final normalized = rawInterval / magnitude;
  final nice = normalized <= 1
      ? 1
      : normalized <= 2
          ? 2
          : normalized <= 5
              ? 5
              : 10;
  final interval = nice * magnitude;
  final max = (value / interval).ceil() * interval;
  return _NiceScale(max.toDouble(), interval.toDouble());
}

String _axisMoney(double value) {
  final abs = value.abs();
  if (abs >= 10000) return '${(value / 10000).toStringAsFixed(1)}w';
  if (abs >= 1000) return '${(value / 1000).toStringAsFixed(1)}k';
  return value.toStringAsFixed(0);
}

