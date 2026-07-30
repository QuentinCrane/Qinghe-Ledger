part of '../analytics_detail_page.dart';

class _PremiumPaceView extends StatelessWidget {
  const _PremiumPaceView({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final rolling = _premiumRollingAverage(snapshot.series, 3);
    final weekday = _premiumWeekdayRanking(snapshot.heatmap);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '统计周期',
          amount: moneyText(snapshot.netExpense),
          period: snapshot.period.label,
          color: AnalyticsPalette.positive,
          icon: QingheIcons.gauge,
          subtitle: '净支出',
        ),
        const _PremiumSectionTitle(title: '消费节奏'),
        _PremiumMetricGrid(
          items: [
            _PremiumMetricData(
              label: '日均支出',
              value: moneyText(snapshot.averageDailyExpense),
              icon: QingheIcons.calendar,
              color: AnalyticsPalette.positive,
            ),
            _PremiumMetricData(
              label: '单笔中位数',
              value: moneyText(snapshot.medianExpense),
              icon: QingheIcons.scales,
              color: AnalyticsPalette.positive,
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
              color: AnalyticsPalette.positive,
            ),
          ],
        ),
        const _PremiumSectionTitle(title: '每日收支分布'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(7, 7, 7, 4),
          child: DailySpendingBarChart(
            days: snapshot.heatmap,
            height: 176,
            showIncome: false,
            showAllDays: true,
          ),
        ),
        const _PremiumSectionTitle(title: '平滑支出趋势'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(7, 7, 7, 4),
          child: InteractiveTrendChart(
            series: rolling,
            height: 176,
            showIncome: false,
          ),
        ),
        const _PremiumSectionTitle(title: '星期消费偏好'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(10, 9, 10, 8),
          child: RankedAmountBarChart(
            items: weekday,
            maxItems: 7,
            color: AnalyticsPalette.positive,
            compact: true,
            showRank: true,
            emptyText: '当前周期暂无星期消费数据',
          ),
        ),
      ],
    );
  }
}

List<AnalyticsSeriesPoint> _premiumRollingAverage(
  List<AnalyticsSeriesPoint> series,
  int window,
) {
  if (series.isEmpty) return const [];
  return List.generate(series.length, (index) {
    final from = max(0, index - window + 1);
    final values = series.sublist(from, index + 1);
    final expense =
        (values.fold<int>(0, (sum, item) => sum + item.expense) / values.length)
            .round();
    return AnalyticsSeriesPoint(
      start: series[index].start,
      end: series[index].end,
      label: series[index].label,
      expense: expense,
      income: 0,
      reimbursed: 0,
    );
  });
}

List<RankedAmountDatum> _premiumWeekdayRanking(List<HeatmapDay> days) {
  const labels = ['周一', '周二', '周三', '周四', '周五', '周六', '周日'];
  final totals = List<int>.filled(7, 0);
  final counts = List<int>.filled(7, 0);
  for (final day in days) {
    final index = day.date.weekday - 1;
    totals[index] += day.expense;
    if (day.expense > 0) counts[index]++;
  }
  final result = List.generate(
    7,
    (index) => RankedAmountDatum(
      label: labels[index],
      amount: totals[index],
      subtitle: '${counts[index]} 个支出日',
    ),
  );
  result.sort((a, b) => b.amount.compareTo(a.amount));
  return result;
}

class _PremiumCalendarView extends StatelessWidget {
  const _PremiumCalendarView({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final topDays = [...snapshot.heatmap]
      ..sort((a, b) => b.expense.compareTo(a.expense));
    final active = topDays.where((day) => day.expense > 0).take(3).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '峰值日期',
          amount: snapshot.highestSpendDay == null
              ? '暂无支出'
              : '${snapshot.highestSpendDay!.date.month}月${snapshot.highestSpendDay!.date.day}日',
          period: snapshot.period.label,
          color: AnalyticsPalette.expense,
          icon: QingheIcons.calendar,
          subtitle: snapshot.highestSpendDay == null
              ? null
              : moneyText(snapshot.highestSpendDay!.expense),
        ),
        const _PremiumSectionTitle(title: '支出日历'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.all(10),
          child: SpendingCalendarHeatmap(
            days: snapshot.heatmap,
            firstDay: snapshot.period.start,
            lastDay: snapshot.period.end,
            initialFocusedDay:
                snapshot.highestSpendDay?.date ?? snapshot.period.start,
          ),
        ),
        const _PremiumSectionTitle(title: '支出 Top3 日期'),
        if (active.isEmpty)
          const EmptyState(
            icon: QingheIcons.calendarCheck,
            title: '没有支出峰值',
            message: '当前周期没有可统计的支出记录。',
          )
        else
          AnalyticsSurfaceCard(
            radius: 17,
            padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
            child: Column(
              children: [
                for (var index = 0; index < active.length; index++)
                  _PremiumRankLine(
                    rank: index + 1,
                    label:
                        '${active[index].date.month}月${active[index].date.day}日',
                    value: moneyText(active[index].expense),
                    ratio: active.first.expense == 0
                        ? 0
                        : active[index].expense / active.first.expense,
                    color: index == 0
                        ? AnalyticsPalette.expense
                        : AnalyticsPalette.positive,
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PremiumCategoryView extends StatelessWidget {
  const _PremiumCategoryView({required this.snapshot, required this.store});

  final AnalyticsSnapshot snapshot;
  final dynamic store;

  @override
  Widget build(BuildContext context) {
    final categories = snapshot.categories
        .where((item) => item.amount > 0)
        .toList(growable: false);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(10, 9, 10, 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '分类结构',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontSize: 15.5,
                      height: 1,
                      fontWeight: FontWeight.w900,
                    ),
              ),
              const SizedBox(height: 3),
              Text(
                '${snapshot.period.label} · 净支出 ${moneyText(snapshot.netExpense)}',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 10.3,
                  height: 1,
                ),
              ),
              DonutBreakdownChart(items: categories, height: 168),
            ],
          ),
        ),
        const _PremiumSectionTitle(title: '分类排行'),
        if (categories.isEmpty)
          const EmptyState(
            icon: QingheIcons.category,
            title: '暂无分类支出',
            message: '当前周期没有可统计的支出分类。',
          )
        else
          AnalyticsSurfaceCard(
            radius: 17,
            padding: const EdgeInsets.fromLTRB(8, 3, 8, 3),
            child: Column(
              children: [
                for (var index = 0; index < categories.length; index++)
                  _PremiumCategoryRankRow(
                    rank: index + 1,
                    item: categories[index],
                    color: analyticsCategoryColor(categories[index], index),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _PremiumCategoryRankRow extends StatelessWidget {
  const _PremiumCategoryRankRow({
    required this.rank,
    required this.item,
    required this.color,
  });

  final int rank;
  final CategoryAnalytics item;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final rate = item.changeRate;
    final rateColor = rate != null && rate > 0
        ? AnalyticsPalette.expense
        : AnalyticsPalette.positive;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 31,
            height: 31,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .11),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              '$rank',
              style: TextStyle(
                color: color,
                fontSize: 11,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.6,
                          height: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      moneyText(item.amount),
                      style: const TextStyle(
                        fontSize: 11.3,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${item.count} 笔 · 笔均 ${moneyText(item.average)}',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                          fontSize: 10.5,
                          height: 1,
                        ),
                      ),
                    ),
                    Text(
                      rate == null
                          ? '新增'
                          : '${rate >= 0 ? '+' : ''}${(rate * 100).toStringAsFixed(0)}%',
                      style: TextStyle(
                        color: rateColor,
                        fontSize: 10.5,
                        height: 1,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    minHeight: 3.5,
                    value: item.share.clamp(0.0, 1.0).toDouble(),
                    color: color,
                    backgroundColor: color.withValues(alpha: .09),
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

class _PremiumRankLine extends StatelessWidget {
  const _PremiumRankLine({
    required this.rank,
    required this.label,
    required this.value,
    required this.ratio,
    required this.color,
  });

  final int rank;
  final String label;
  final String value;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        children: [
          SizedBox(
            width: 20,
            child: Text(
              '$rank',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900),
            ),
          ),
          SizedBox(
            width: 62,
            child: Text(
              label,
              style:
                  const TextStyle(fontSize: 10.4, fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                minHeight: 5,
                value: ratio.clamp(0.0, 1.0).toDouble(),
                color: color,
                backgroundColor: color.withValues(alpha: .10),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 70,
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 10.8,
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

class _PremiumWalletView extends StatelessWidget {
  const _PremiumWalletView({required this.snapshot});

  final AnalyticsSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final positive = snapshot.cashFlow >= 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _PremiumHero(
          eyebrow: '本期净流量',
          amount:
              '${positive ? '+' : '-'}${moneyText(snapshot.cashFlow.abs())}',
          period: snapshot.period.label,
          color:
              positive ? AnalyticsPalette.positive : AnalyticsPalette.expense,
          icon: QingheIcons.wallet,
          subtitle: '${snapshot.wallets.length} 个钱包参与统计',
        ),
        const _PremiumSectionTitle(title: '钱包流向'),
        AnalyticsSurfaceCard(
          radius: 17,
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 5),
          child: WalletFlowBars(wallets: snapshot.wallets),
        ),
        const _PremiumSectionTitle(title: '当前钱包余额'),
        if (snapshot.wallets.isEmpty)
          const EmptyState(
            icon: QingheIcons.wallet,
            title: '暂无钱包数据',
            message: '创建钱包后即可查看本期流向和余额。',
          )
        else
          AnalyticsSurfaceCard(
            radius: 17,
            padding: const EdgeInsets.fromLTRB(9, 4, 9, 4),
            child: Column(
              children: [
                for (final wallet in snapshot.wallets)
                  _PremiumWalletRow(wallet: wallet),
              ],
            ),
          ),
      ],
    );
  }
}

class _PremiumWalletRow extends StatelessWidget {
  const _PremiumWalletRow({required this.wallet});

  final WalletAnalytics wallet;

  @override
  Widget build(BuildContext context) {
    final color = Color(wallet.color);
    final netColor = wallet.netFlow >= 0
        ? AnalyticsPalette.positive
        : AnalyticsPalette.expense;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 31,
            height: 31,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: color.withValues(alpha: .11),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(QingheIcons.wallet, size: 16, color: color),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  wallet.name,
                  style: const TextStyle(
                    fontSize: 11.6,
                    height: 1,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '本期净流量 ${wallet.netFlow >= 0 ? '+' : '-'}${moneyText(wallet.netFlow.abs())}',
                  style: TextStyle(
                    color: netColor,
                    fontSize: 10.0,
                    height: 1,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '余额',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  fontSize: 10.5,
                  height: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                moneyText(wallet.balance),
                style: const TextStyle(
                  fontSize: 11.8,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
