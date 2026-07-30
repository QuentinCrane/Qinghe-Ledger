part of '../analytics_detail_page.dart';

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
      color:
          Theme.of(context).colorScheme.outlineVariant.withValues(alpha: .55),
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
                  snapshot.cashFlow >= 0 ? '本期收入覆盖支出后仍有结余' : '本期支出高于收入，形成现金流缺口',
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
                    Container(
                        width: 1, height: 43, color: scheme.outlineVariant),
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
                    Container(
                        width: 1, height: 43, color: scheme.outlineVariant),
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
