part of '../analytics_detail_page.dart';

class _PremiumTrendView extends StatelessWidget {
  const _PremiumTrendView({required this.snapshot, required this.store});

  final AnalyticsSnapshot snapshot;
  final dynamic store;

  @override
  Widget build(BuildContext context) {
    final entries = _premiumPeriodEntries(store, snapshot.period)
        .where(
          (entry) =>
              entry.type == EntryType.expense ||
              (entry.type == EntryType.income && !entry.isRefund),
        )
        .toList(growable: false);
    AnalyticsSeriesPoint? peakIncome;
    AnalyticsSeriesPoint? peakExpense;
    for (final point in snapshot.series) {
      if (peakIncome == null || point.income > peakIncome.income) {
        peakIncome = point;
      }
      if (peakExpense == null || point.expense > peakExpense.expense) {
        peakExpense = point;
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '本期净现金流',
          amount:
              '${snapshot.cashFlow >= 0 ? '+' : '-'}${moneyText(snapshot.cashFlow.abs())}',
          period: snapshot.period.label,
          color: snapshot.cashFlow >= 0
              ? AnalyticsPalette.positive
              : AnalyticsPalette.expense,
          icon: QingheIcons.trend,
          subtitle: '${snapshot.transactionCount} 笔有效流水',
        ),
        const _PremiumSectionTitle(title: '收支走势'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(9, 8, 9, 4),
          child: Column(
            children: [
              const Row(
                children: [
                  _PremiumLegend(
                    label: '收入',
                    color: AnalyticsPalette.income,
                  ),
                  SizedBox(width: 11),
                  _PremiumLegend(
                    label: '支出',
                    color: AnalyticsPalette.expense,
                  ),
                ],
              ),
              const SizedBox(height: 1),
              InteractiveTrendChart(series: snapshot.series, height: 178),
            ],
          ),
        ),
        const _PremiumSectionTitle(title: '阶段概览'),
        _PremiumMetricGrid(
          items: [
            _PremiumMetricData(
              label: '收入',
              value: moneyText(snapshot.income),
              icon: QingheIcons.income,
              color: AnalyticsPalette.income,
              note: _comparisonText(snapshot.incomeComparison),
            ),
            _PremiumMetricData(
              label: '净支出',
              value: moneyText(snapshot.netExpense),
              icon: QingheIcons.expense,
              color: AnalyticsPalette.expense,
              note: _comparisonText(snapshot.netExpenseComparison),
            ),
            _PremiumMetricData(
              label: '收入峰值',
              value: moneyText(peakIncome?.income ?? 0),
              icon: QingheIcons.trendUp,
              color: AnalyticsPalette.income,
              note: peakIncome?.label,
            ),
            _PremiumMetricData(
              label: '支出峰值',
              value: moneyText(peakExpense?.expense ?? 0),
              icon: QingheIcons.trendDown,
              color: AnalyticsPalette.expense,
              note: peakExpense?.label,
            ),
          ],
        ),
        const _PremiumSectionTitle(title: '本期收支流水'),
        _PremiumEntryList(entries: entries, store: store),
      ],
    );
  }
}

class _PremiumExpenseView extends StatelessWidget {
  const _PremiumExpenseView({required this.snapshot, required this.store});

  final AnalyticsSnapshot snapshot;
  final dynamic store;

  @override
  Widget build(BuildContext context) {
    final entries = _premiumPeriodEntries(store, snapshot.period)
        .where((entry) => entry.type == EntryType.expense)
        .toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '原始支出',
          amount: moneyText(snapshot.expense),
          period: snapshot.period.label,
          color: AnalyticsPalette.expense,
          icon: QingheIcons.expense,
          subtitle: '净支出 ${moneyText(snapshot.netExpense)}',
        ),
        const _PremiumSectionTitle(title: '支出趋势'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(8, 7, 8, 4),
          child: InteractiveTrendChart(
            series: snapshot.series,
            height: 188,
            showIncome: false,
          ),
        ),
        const _PremiumSectionTitle(title: '最大支出与消费节奏'),
        _PremiumMetricGrid(
          items: [
            _PremiumMetricData(
              label: '日均支出',
              value: moneyText(snapshot.averageDailyExpense),
              icon: QingheIcons.calendar,
              color: AnalyticsPalette.expense,
            ),
            _PremiumMetricData(
              label: '单笔中位数',
              value: moneyText(snapshot.medianExpense),
              icon: QingheIcons.scales,
              color: AnalyticsPalette.warning,
            ),
            _PremiumMetricData(
              label: '无支出日',
              value: '${snapshot.noSpendDays} 天',
              icon: QingheIcons.calendarCheck,
              color: AnalyticsPalette.positive,
            ),
            _PremiumMetricData(
              label: '波动系数',
              value: snapshot.expenseVolatility.toStringAsFixed(2),
              icon: QingheIcons.wave,
              color: AnalyticsPalette.income,
            ),
          ],
        ),
        const _PremiumSectionTitle(title: '本期支出流水'),
        _PremiumEntryList(entries: entries, store: store),
      ],
    );
  }
}

class _PremiumIncomeView extends StatelessWidget {
  const _PremiumIncomeView({required this.snapshot, required this.store});

  final AnalyticsSnapshot snapshot;
  final dynamic store;

  @override
  Widget build(BuildContext context) {
    final entries = _premiumPeriodEntries(store, snapshot.period)
        .where((entry) => entry.type == EntryType.income && !entry.isRefund)
        .toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '普通收入',
          amount: moneyText(snapshot.income),
          period: snapshot.period.label,
          color: AnalyticsPalette.income,
          icon: QingheIcons.income,
          subtitle: '${entries.length} 笔收入',
        ),
        const _PremiumSectionTitle(title: '收入趋势'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(8, 7, 8, 4),
          child: InteractiveTrendChart(
            series: snapshot.series,
            height: 188,
            showExpense: false,
          ),
        ),
        const _PremiumSectionTitle(title: '收入质量'),
        _PremiumMetricGrid(
          items: [
            _PremiumMetricData(
              label: '收入笔数',
              value: '${entries.length} 笔',
              icon: QingheIcons.transactions,
              color: AnalyticsPalette.income,
            ),
            _PremiumMetricData(
              label: '现金回流',
              value: moneyText(snapshot.reimbursed),
              icon: QingheIcons.repeat,
              color: AnalyticsPalette.reimbursement,
            ),
            _PremiumMetricData(
              label: '本期结余',
              value: moneyText(snapshot.cashFlow),
              icon: QingheIcons.savings,
              color: snapshot.cashFlow >= 0
                  ? AnalyticsPalette.positive
                  : AnalyticsPalette.expense,
            ),
            _PremiumMetricData(
              label: '结余率',
              value: snapshot.savingsRateDisplay,
              icon: QingheIcons.donut,
              color: AnalyticsPalette.positive,
            ),
          ],
        ),
        const _PremiumSectionTitle(title: '收入来源流水'),
        _PremiumEntryList(entries: entries, store: store),
      ],
    );
  }
}

class _PremiumCashFlowView extends StatelessWidget {
  const _PremiumCashFlowView({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final positive = snapshot.cashFlow >= 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '净现金流',
          amount:
              '${positive ? '+' : '-'}${moneyText(snapshot.cashFlow.abs())}',
          period: snapshot.period.label,
          color:
              positive ? AnalyticsPalette.positive : AnalyticsPalette.expense,
          icon: QingheIcons.transfer,
          subtitle: positive ? '本期保持净流入' : '本期存在现金流缺口',
        ),
        const _PremiumSectionTitle(title: '现金流桥'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(7, 8, 7, 5),
          child: CashFlowBridgeChart(
            income: snapshot.income,
            expense: snapshot.expense,
            reimbursed: snapshot.reimbursed,
            height: 176,
          ),
        ),
        const _PremiumSectionTitle(title: '累计现金流'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(7, 7, 7, 4),
          child: CumulativeCashFlowChart(
            series: snapshot.series,
            height: 184,
          ),
        ),
        const SizedBox(height: 9),
        _PremiumNotice(
          title: positive ? '现金流正在恢复' : '优先核对大额支出',
          message: positive
              ? '普通收入和报销回流已经覆盖本期支出，建议继续观察结余是否稳定。'
              : '当前净流出较明显，建议检查大额支出、退款匹配和待报销流水。',
          color:
              positive ? AnalyticsPalette.positive : AnalyticsPalette.expense,
        ),
      ],
    );
  }
}

class _PremiumSavingsView extends StatelessWidget {
  const _PremiumSavingsView({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final positive = snapshot.cashFlow >= 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '净结余',
          amount:
              '${positive ? '+' : '-'}${moneyText(snapshot.cashFlow.abs())}',
          period: snapshot.period.label,
          color:
              positive ? AnalyticsPalette.positive : AnalyticsPalette.expense,
          icon: QingheIcons.savings,
          subtitle: '净结余率 ${snapshot.savingsRateDisplay}',
        ),
        const _PremiumSectionTitle(title: '结余能力'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(11, 10, 11, 10),
          child: Row(
            children: [
              SizedBox(
                width: 118,
                height: 118,
                child: CustomPaint(
                  painter: _PremiumSavingsRingPainter(
                    value: snapshot.savingsRateDefined
                        ? snapshot.savingsRate.clamp(0.0, 1.0).toDouble()
                        : 0,
                    color: AnalyticsPalette.positive,
                    trackColor:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          snapshot.savingsRateDisplay,
                          style: const TextStyle(
                            fontSize: 24,
                            height: 1,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '净结余率',
                          style: TextStyle(
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 10.5,
                            height: 1,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  children: [
                    _PremiumAmountLine(
                      label: '收入',
                      value: moneyText(snapshot.income),
                      color: AnalyticsPalette.income,
                    ),
                    _PremiumAmountLine(
                      label: '净支出',
                      value: moneyText(snapshot.netExpense),
                      color: AnalyticsPalette.expense,
                    ),
                    _PremiumAmountLine(
                      label: '结余',
                      value: moneyText(snapshot.cashFlow),
                      color: positive
                          ? AnalyticsPalette.positive
                          : AnalyticsPalette.expense,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const _PremiumSectionTitle(title: '累计结余变化'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(7, 7, 7, 4),
          child: CumulativeCashFlowChart(
            series: snapshot.series,
            height: 184,
          ),
        ),
        const SizedBox(height: 9),
        _PremiumNotice(
          title: positive ? '本期结余能力稳定' : '本期结余承压',
          message: positive
              ? '当前收入能够覆盖净支出，月末储蓄空间相对充足。'
              : '净支出已经超过普通收入，需要结合报销和退款回流重新检查。',
          color:
              positive ? AnalyticsPalette.positive : AnalyticsPalette.expense,
        ),
      ],
    );
  }
}

class _PremiumAmountLine extends StatelessWidget {
  const _PremiumAmountLine({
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
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 12.2,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _PremiumSavingsRingPainter extends CustomPainter {
  const _PremiumSavingsRingPainter({
    required this.value,
    required this.color,
    required this.trackColor,
  });

  final double value;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2 - 9;
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(
      rect,
      0,
      pi * 2,
      false,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawArc(
      rect,
      -pi / 2,
      pi * 2 * value,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _PremiumSavingsRingPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.color != color ||
      oldDelegate.trackColor != trackColor;
}

String _comparisonText(AmountComparison comparison) {
  final rate = comparison.changeRate;
  if (rate == null) return comparison.current == 0 ? '持平' : '新增';
  if (rate.abs() < .001) return '持平';
  return '${rate > 0 ? '+' : ''}${(rate * 100).toStringAsFixed(0)}%';
}
