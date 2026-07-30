part of '../analytics_page.dart';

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
                          style:
                              Theme.of(context).textTheme.labelSmall?.copyWith(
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
      color:
          Theme.of(context).colorScheme.outlineVariant.withValues(alpha: .55),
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
