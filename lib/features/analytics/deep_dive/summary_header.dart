part of '../deep_dive_page.dart';

class _DeepDiveHero extends StatelessWidget {
  const _DeepDiveHero({required this.snapshot});

  final DeepDiveSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final positive = snapshot.cashFlow >= 0;
    final color =
        positive ? AnalyticsPalette.positive : AnalyticsPalette.expense;
    final scheme = Theme.of(context).colorScheme;
    return GlassPanel(
      radius: 18,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 11),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      snapshot.filter.useNetExpense ? '净支出口径' : '原始支出口径',
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 11.5,
                        height: 1,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    QingheAnimatedMoney(
                      cents: snapshot.cashFlow,
                      signed: true,
                      formatter: (value, signed) =>
                          '${value >= 0 ? '+' : '-'}${moneyText(value.abs())}',
                      style: TextStyle(
                        color: color,
                        fontSize: 26,
                        height: 1,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -.55,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .10),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  '${snapshot.transactionCount} 笔流水',
                  style: TextStyle(
                    color: color,
                    fontSize: 11.2,
                    height: 1,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(
              height: 1, color: scheme.outlineVariant.withValues(alpha: .48)),
          const SizedBox(height: 7),
          Row(
            children: [
              Expanded(
                  child: _DeepDiveMetric(
                      label: '收入',
                      value: moneyText(snapshot.income),
                      color: AnalyticsPalette.income)),
              const _DeepDiveMetricDivider(),
              Expanded(
                  child: _DeepDiveMetric(
                      label: '净支出',
                      value: moneyText(snapshot.netExpense),
                      color: AnalyticsPalette.expense)),
              const _DeepDiveMetricDivider(),
              Expanded(
                  child: _DeepDiveMetric(
                      label: '现金流',
                      value: moneyText(snapshot.cashFlow),
                      color: color)),
              const _DeepDiveMetricDivider(),
              Expanded(
                  child: _DeepDiveMetric(
                      label: '储蓄率',
                      value: snapshot.savingsRateDisplay,
                      color: AnalyticsPalette.positive)),
            ],
          ),
        ],
      ),
    );
  }
}

class _DeepDiveMetric extends StatelessWidget {
  const _DeepDiveMetric(
      {required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(label,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(fontSize: 10.5)),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 13.0,
              height: 1,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class _DeepDiveMetricDivider extends StatelessWidget {
  const _DeepDiveMetricDivider();

  @override
  Widget build(BuildContext context) => Container(
        width: 1,
        height: 34,
        color:
            Theme.of(context).colorScheme.outlineVariant.withValues(alpha: .52),
      );
}

class _InlineMetric extends StatelessWidget {
  const _InlineMetric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelSmall),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
      ],
    );
  }
}

class _SectionSelector extends StatelessWidget {
  const _SectionSelector({required this.value, required this.onChanged});

  final DeepDiveSection value;
  final ValueChanged<DeepDiveSection> onChanged;

  @override
  Widget build(BuildContext context) {
    return SegmentedButton<DeepDiveSection>(
      showSelectedIcon: false,
      style: ButtonStyle(
        visualDensity: VisualDensity.compact,
        padding: const WidgetStatePropertyAll(
          EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontSize: 10.2, fontWeight: FontWeight.w700),
        ),
      ),
      segments: const [
        ButtonSegment(value: DeepDiveSection.overview, label: Text('总览')),
        ButtonSegment(value: DeepDiveSection.behavior, label: Text('行为')),
        ButtonSegment(value: DeepDiveSection.risk, label: Text('风险')),
        ButtonSegment(value: DeepDiveSection.quality, label: Text('质量')),
      ],
      selected: {value},
      onSelectionChanged: (values) => onChanged(values.first),
    );
  }
}

class _AdvancedWorkbenchOverview extends StatelessWidget {
  const _AdvancedWorkbenchOverview({
    required this.snapshot,
    required this.value,
    required this.onChanged,
  });

  final DeepDiveSnapshot snapshot;
  final DeepDiveSection value;
  final ValueChanged<DeepDiveSection> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final riskCount = snapshot.outliers.length + snapshot.budgetRisks.length;
    final qualityCount = snapshot.dataQuality.fold<int>(
      0,
      (sum, item) => sum + item.count,
    );
    final cards = <_WorkbenchSectionData>[
      _WorkbenchSectionData(
        section: DeepDiveSection.overview,
        title: '总览',
        value: moneyText(snapshot.cashFlow),
        subtitle: '收支与结构',
        icon: QingheIcons.analytics,
        color: snapshot.cashFlow >= 0
            ? AnalyticsPalette.positive
            : AnalyticsPalette.expense,
      ),
      _WorkbenchSectionData(
        section: DeepDiveSection.behavior,
        title: '行为',
        value: moneyText(snapshot.averageDailyExpense),
        subtitle: '日均支出',
        icon: QingheIcons.gauge,
        color: AnalyticsPalette.income,
      ),
      _WorkbenchSectionData(
        section: DeepDiveSection.risk,
        title: '风险',
        value: '$riskCount 项',
        subtitle: '异常与预算',
        icon: QingheIcons.warning,
        color: AnalyticsPalette.warning,
      ),
      _WorkbenchSectionData(
        section: DeepDiveSection.quality,
        title: '质量',
        value: '$qualityCount 项',
        subtitle: '待检查数据',
        icon: QingheIcons.checks,
        color: scheme.primary,
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                '工作台模块',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w700,
                    ),
              ),
            ),
            Text(
              '点击切换诊断维度',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontSize: 11.5,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: cards.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 9,
            mainAxisSpacing: 9,
            childAspectRatio: 1.72,
          ),
          itemBuilder: (context, index) {
            final item = cards[index];
            final selected = item.section == value;
            return AnimatedContainer(
              duration: QingheMotion.resolve(
                context,
                QingheMotion.small,
              ),
              curve: QingheMotion.emphasized,
              decoration: BoxDecoration(
                color: selected
                    ? item.color.withValues(alpha: .11)
                    : scheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: selected
                      ? item.color.withValues(alpha: .42)
                      : scheme.outlineVariant.withValues(alpha: .5),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => onChanged(item.section),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(11, 10, 10, 10),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: item.color.withValues(alpha: .12),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(item.icon, size: 19, color: item.color),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: TextStyle(
                                  color: selected
                                      ? item.color
                                      : scheme.onSurface,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                item.value,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: item.color,
                                  fontSize: 12.2,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.subtitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 10.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

class _WorkbenchSectionData {
  const _WorkbenchSectionData({
    required this.section,
    required this.title,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
  });

  final DeepDiveSection section;
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
}
