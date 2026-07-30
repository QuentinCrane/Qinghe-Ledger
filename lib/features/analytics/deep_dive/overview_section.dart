part of '../deep_dive_page.dart';

class _OverviewSection extends StatelessWidget {
  const _OverviewSection({required this.snapshot, required this.store});

  final DeepDiveSnapshot snapshot;
  final LedgerStore store;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: _DeepDiveMiniStat(
                label: '日均支出',
                value: moneyText(snapshot.averageDailyExpense),
                icon: QingheIcons.calendar,
                color: AnalyticsPalette.positive,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _DeepDiveMiniStat(
                label: '单笔中位数',
                value: moneyText(snapshot.medianExpense),
                icon: QingheIcons.scales,
                color: AnalyticsPalette.income,
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _DeepDiveMiniStat(
                label: '波动系数',
                value: snapshot.volatility.toStringAsFixed(2),
                icon: QingheIcons.wave,
                color: AnalyticsPalette.warning,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: GlassPanel(
                radius: 16,
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '净支出趋势',
                      style: TextStyle(
                          fontSize: 12.8, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    InteractiveTrendChart(series: snapshot.series, height: 162),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 7),
            Expanded(
              child: GlassPanel(
                radius: 16,
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 7),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '支出 Top5',
                      style: TextStyle(
                          fontSize: 12.8, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 8),
                    for (var index = 0;
                        index < min(5, snapshot.categories.length);
                        index++)
                      _DeepDiveTopRow(
                        item: snapshot.categories[index],
                        maximum: snapshot.categories.isEmpty
                            ? 1
                            : snapshot.categories.first.amount,
                      ),
                    if (snapshot.categories.isEmpty)
                      Text(
                        '暂无分类数据',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GlassPanel(
          radius: 16,
          padding: const EdgeInsets.fromLTRB(9, 8, 9, 6),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '数据质量',
                style: TextStyle(fontSize: 13.0, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  _DeepDiveQualityScore(snapshot: snapshot),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      children: [
                        for (final signal in snapshot.dataQuality.take(3))
                          _DeepDiveQualityLine(signal: signal),
                        if (snapshot.dataQuality.isEmpty)
                          const _DeepDiveQualityLine(
                            signal: DataQualitySignal(
                              label: '完整记录',
                              count: 0,
                              detail: '当前筛选范围内没有明显质量问题',
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SectionHeader('现金流桥'),
        GlassPanel(
          radius: 16,
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 5),
          child: CashFlowBridgeChart(
            income: snapshot.income,
            expense: snapshot.grossExpense,
            reimbursed: snapshot.reimbursed,
            height: 170,
          ),
        ),
        const SectionHeader('累计净现金流'),
        GlassPanel(
          radius: 16,
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 5),
          child: CumulativeCashFlowChart(
            series: snapshot.series,
            height: 176,
          ),
        ),
      ],
    );
  }
}

class _DeepDiveMiniStat extends StatelessWidget {
  const _DeepDiveMiniStat({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      radius: 14,
      padding: const EdgeInsets.fromLTRB(7, 7, 7, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14.2,
                height: 1,
                fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style:
                Theme.of(context).textTheme.labelSmall?.copyWith(fontSize: 10.2),
          ),
        ],
      ),
    );
  }
}

class _DeepDiveTopRow extends StatelessWidget {
  const _DeepDiveTopRow({required this.item, required this.maximum});

  final NamedAmount item;
  final int maximum;

  @override
  Widget build(BuildContext context) {
    final ratio = maximum <= 0 ? 0.0 : item.amount / maximum;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                minHeight: 4,
                value: ratio.clamp(0.0, 1.0).toDouble(),
                color: AnalyticsPalette.positive,
                backgroundColor:
                    AnalyticsPalette.positive.withValues(alpha: .09),
              ),
            ),
          ),
          const SizedBox(width: 5),
          SizedBox(
            width: 45,
            child: Text(
              moneyText(item.amount),
              textAlign: TextAlign.right,
              style:
                  const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeepDiveQualityScore extends StatelessWidget {
  const _DeepDiveQualityScore({required this.snapshot});

  final DeepDiveSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final problemCount =
        snapshot.dataQuality.fold<int>(0, (sum, item) => sum + item.count);
    final score = (100 - min(45, problemCount * 3)).clamp(0, 100).toInt();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          score >= 90
              ? '优秀'
              : score >= 75
                  ? '良好'
                  : '待优化',
          style: const TextStyle(
            color: AnalyticsPalette.positive,
            fontSize: 12.0,
            height: 1,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '$score 分',
          style: const TextStyle(
              fontSize: 17, height: 1, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 7),
        SizedBox(
          width: 72,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: score / 100,
              minHeight: 5,
              color: AnalyticsPalette.positive,
              backgroundColor: AnalyticsPalette.positive.withValues(alpha: .10),
            ),
          ),
        ),
      ],
    );
  }
}

class _DeepDiveQualityLine extends StatelessWidget {
  const _DeepDiveQualityLine({required this.signal});

  final DataQualitySignal signal;

  @override
  Widget build(BuildContext context) {
    final okay = signal.count == 0;
    final color = okay ? AnalyticsPalette.positive : AnalyticsPalette.warning;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Icon(okay ? QingheIcons.check : QingheIcons.warning,
              size: 12, color: color),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              signal.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style:
                  const TextStyle(fontSize: 11.2, fontWeight: FontWeight.w700),
            ),
          ),
          Text(
            signal.count == 0 ? '正常' : '${signal.count}',
            style: TextStyle(
                fontSize: 11.2, fontWeight: FontWeight.w700, color: color),
          ),
        ],
      ),
    );
  }
}
