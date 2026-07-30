part of '../analytics_page.dart';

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
          onTap: () => _openAnalyticsDetail(
            context,
            snapshot.period,
            AnalyticsDetailKind.trend,
          ),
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
      padding: const EdgeInsets.fromLTRB(2, 5, 2, 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontSize: 17.2,
                    height: 1,
                    fontWeight: FontWeight.w700,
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
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      radius: 18,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AnimatedMoneyFlowChart(
            height: 206,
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
              style: const TextStyle(fontWeight: FontWeight.w700),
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
              fontWeight: FontWeight.w700,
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
              fontWeight: FontWeight.w700,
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
                        fontWeight: FontWeight.w700,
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
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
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
