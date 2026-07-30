part of '../analytics_page.dart';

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
                            fontWeight: FontWeight.w700,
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
            AnalyticsDetailKind.trend,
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
                  fontWeight: FontWeight.w700,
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
              duration: QingheMotion.resolve(context, QingheMotion.small),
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
  const _AnalysisSectionHeader({
    required this.title,
    this.note,
    this.action,
    this.onAction,
  });

  final String title;
  final String? note;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 8, 2, 5),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -.2,
                  ),
            ),
          ),
          if (note != null) ...[
            Text(
              note!,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
            ),
            if (action != null) const SizedBox(width: 10),
          ],
          if (action != null)
            InkWell(
              onTap: onAction,
              borderRadius: BorderRadius.circular(999),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: Text(
                  action!,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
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
    final maximum =
        items.fold<int>(1, (value, item) => max(value, item.expense));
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
                              color: AnalyticsPalette.expense
                                  .withValues(alpha: .82),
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
                              fontWeight: FontWeight.w700,
                              fontSize: 10.5,
                            ),
                      ),
                      Text(
                        '${item.count}笔',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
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
                  fontWeight: FontWeight.w700,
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
              Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 2),
              Text(description, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
