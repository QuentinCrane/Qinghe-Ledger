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
      radius: 16,
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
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
                        fontSize: 10.2,
                        height: 1,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${positive ? '+' : '-'}${moneyText(snapshot.cashFlow.abs())}',
                      style: TextStyle(
                        color: color,
                        fontSize: 20,
                        height: 1,
                        fontWeight: FontWeight.w900,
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
                    fontSize: 10.5,
                    height: 1,
                    fontWeight: FontWeight.w800,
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
                ?.copyWith(fontSize: 8.2)),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              height: 1,
              fontWeight: FontWeight.w900,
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
        height: 25,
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
        Text(value, style: const TextStyle(fontWeight: FontWeight.w900)),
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
          TextStyle(fontSize: 10.2, fontWeight: FontWeight.w800),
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
