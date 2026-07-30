part of '../analytics_page.dart';

class _AnalyticsControlsHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _AnalyticsControlsHeaderDelegate({
    required this.expandedHeader,
    required this.collapsedHeader,
    required this.reducedMotion,
  });

  final Widget expandedHeader;
  final Widget collapsedHeader;
  final bool reducedMotion;

  @override
  double get minExtent => 56;

  @override
  double get maxExtent => 174;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final range = maxExtent - minExtent;
    final progress = range <= 0
        ? 1.0
        : (shrinkOffset / range).clamp(0.0, 1.0).toDouble();
    final expandedOpacity = reducedMotion
        ? (progress < .5 ? 1.0 : 0.0)
        : 1 - Curves.easeInCubic.transform(
            (progress / .8).clamp(0.0, 1.0).toDouble(),
          );
    final collapsedOpacity = reducedMotion
        ? (progress >= .5 ? 1.0 : 0.0)
        : Curves.easeOutCubic.transform(
            ((progress - .42) / .58).clamp(0.0, 1.0).toDouble(),
          );

    return Material(
      color: scheme.surfaceContainerLowest,
      elevation: overlapsContent ? 1 : 0,
      shadowColor: Colors.black.withValues(alpha: .08),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            ignoring: progress > .72,
            child: Opacity(
              opacity: expandedOpacity,
              child: Transform.translate(
                offset: Offset(0, reducedMotion ? 0 : -16 * progress),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: SizedBox(
                    height: maxExtent,
                    child: expandedHeader,
                  ),
                ),
              ),
            ),
          ),
          IgnorePointer(
            ignoring: progress < .54,
            child: Opacity(
              opacity: collapsedOpacity,
              child: Transform.translate(
                offset: Offset(0, reducedMotion ? 0 : 8 * (1 - progress)),
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: SizedBox(
                    height: minExtent,
                    child: collapsedHeader,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _AnalyticsControlsHeaderDelegate oldDelegate) =>
      oldDelegate.expandedHeader != expandedHeader ||
      oldDelegate.collapsedHeader != collapsedHeader ||
      oldDelegate.reducedMotion != reducedMotion;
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
                      AnimatedSwitcher(
                        duration: QingheMotion.resolve(
                          context,
                          QingheMotion.small,
                        ),
                        switchInCurve: QingheMotion.enter,
                        switchOutCurve: QingheMotion.exit,
                        transitionBuilder: (child, animation) => FadeTransition(
                          opacity: animation,
                          child: SlideTransition(
                            position: Tween<Offset>(
                              begin: const Offset(0, .22),
                              end: Offset.zero,
                            ).animate(animation),
                            child: child,
                          ),
                        ),
                        child: Text(
                          isCustomRange ? '自选时间段' : period.label,
                          key: ValueKey(period.label),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                fontSize: 15.2,
                                height: 1.05,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -.08,
                              ),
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
          const SizedBox(height: 2),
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
                                fontWeight: FontWeight.w700,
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
                        QingheAnimatedMoney(
                          cents: snapshot.cashFlow,
                          signed: true,
                          formatter: (value, signed) =>
                              '${value >= 0 ? '+' : '-'}${moneyText(value.abs())}',
                          style: TextStyle(
                            color: pulseColor,
                            fontSize: 31,
                            height: .98,
                            fontWeight: FontWeight.w700,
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
                    fontWeight: FontWeight.w700,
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
      padding: const EdgeInsets.symmetric(horizontal: 3),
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
                        fontSize: 11.2,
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
                fontSize: 15.2,
                height: 1,
                fontWeight: FontWeight.w700,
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
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 9),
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
        padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              maxLines: 1,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.0,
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
                  fontSize: 15.0,
                  fontWeight: FontWeight.w700,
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
          fontWeight: FontWeight.w700,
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

class _AnalyticsSectionTabs extends StatelessWidget {
  const _AnalyticsSectionTabs({
    required this.value,
    required this.onChanged,
  });

  final _AnalyticsSection value;
  final ValueChanged<_AnalyticsSection> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    const items = <(_AnalyticsSection, String, IconData)>[
      (_AnalyticsSection.overview, '总览', QingheIcons.analytics),
      (_AnalyticsSection.trend, '趋势', QingheIcons.trend),
      (_AnalyticsSection.structure, '结构', QingheIcons.category),
      (_AnalyticsSection.tools, '工作台', QingheIcons.data_exploration_rounded),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: .45),
        ),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: QingheAnimatedSelection(
                  selected: item.$1 == value,
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(13),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () => onChanged(item.$1),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedSwitcher(
                              duration: QingheMotion.small,
                              child: Icon(
                                item.$3,
                                key: ValueKey('${item.$2}-${item.$1 == value}'),
                                size: 16,
                                color: item.$1 == value
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(width: 5),
                            Flexible(
                              child: AnimatedDefaultTextStyle(
                                duration: QingheMotion.small,
                                curve: QingheMotion.emphasized,
                                style: TextStyle(
                                  color: item.$1 == value
                                      ? scheme.primary
                                      : scheme.onSurfaceVariant,
                                  fontSize: 12.4,
                                  fontWeight: item.$1 == value
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                ),
                                child: Text(
                                  item.$2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
