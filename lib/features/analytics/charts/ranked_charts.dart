part of '../analytics_charts.dart';

class WalletFlowBars extends StatelessWidget {
  const WalletFlowBars({super.key, required this.wallets});

  final List<WalletAnalytics> wallets;

  @override
  Widget build(BuildContext context) {
    final maximum = max(
      1,
      wallets.fold<int>(
        0,
        (current, wallet) => max(
            current, max(wallet.expense, wallet.income + wallet.reimbursed)),
      ),
    );
    return Column(
      children: wallets.map((wallet) {
        final color = Color(wallet.color);
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration:
                        BoxDecoration(color: color, shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(wallet.name,
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                  Text(
                    '净流量 ${moneyText(wallet.netFlow)}',
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              _DualBar(
                label: '流入',
                amount: wallet.income + wallet.reimbursed,
                ratio: (wallet.income + wallet.reimbursed) / maximum,
                color: AnalyticsPalette.income,
              ),
              const SizedBox(height: 5),
              _DualBar(
                label: '流出',
                amount: wallet.expense,
                ratio: wallet.expense / maximum,
                color: AnalyticsPalette.expense,
              ),
            ],
          ),
        );
      }).toList(growable: false),
    );
  }
}

class _DualBar extends StatelessWidget {
  const _DualBar({
    required this.label,
    required this.amount,
    required this.ratio,
    required this.color,
  });

  final String label;
  final int amount;
  final double ratio;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 30,
          child: Text(label, style: Theme.of(context).textTheme.labelSmall),
        ),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: SizedBox(
              height: 7,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                  ),
                  FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: ratio.clamp(0.0, 1.0).toDouble(),
                    child: ColoredBox(color: color),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 72,
          child: Text(
            moneyText(amount),
            textAlign: TextAlign.end,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}

class RankedAmountDatum {
  const RankedAmountDatum({
    required this.label,
    required this.amount,
    this.subtitle,
  });

  final String label;
  final int amount;
  final String? subtitle;
}

class RankedAmountBarChart extends StatelessWidget {
  const RankedAmountBarChart({
    super.key,
    required this.items,
    this.maxItems = 10,
    this.color,
    this.emptyText = '暂无数据',
    this.compact = false,
    this.showRank = false,
  });

  final List<RankedAmountDatum> items;
  final int maxItems;
  final Color? color;
  final String emptyText;
  final bool compact;
  final bool showRank;

  @override
  Widget build(BuildContext context) {
    final visible = items
        .where((item) => item.amount > 0)
        .take(maxItems)
        .toList(growable: false);
    if (visible.isEmpty) {
      return SizedBox(
        height: 120,
        child: Center(
          child: Text(emptyText, style: Theme.of(context).textTheme.bodySmall),
        ),
      );
    }
    final maximum = max(1, visible.map((item) => item.amount).reduce(max));
    final barColor = color ?? Theme.of(context).colorScheme.primary;
    if (compact) {
      return Column(
        children: List.generate(visible.length, (index) {
          final item = visible[index];
          final ratio = (item.amount / maximum).clamp(0.0, 1.0).toDouble();
          return Padding(
            padding: EdgeInsets.only(
              bottom: index == visible.length - 1 ? 0 : 10,
            ),
            child: Row(
              children: [
                if (showRank)
                  SizedBox(
                    width: 22,
                    child: Text(
                      '${index + 1}',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                    ),
                  ),
                SizedBox(
                  width: 34,
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: Stack(
                      children: [
                        Container(
                          height: 7,
                          color: Theme.of(context)
                              .colorScheme
                              .surfaceContainerHighest,
                        ),
                        FractionallySizedBox(
                          widthFactor: ratio,
                          child: Container(height: 7, color: barColor),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 9),
                SizedBox(
                  width: 66,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: Text(
                      moneyText(item.amount),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      );
    }

    return Column(
      children: visible.map((item) {
        final ratio = (item.amount / maximum).clamp(0.0, 1.0).toDouble();
        return Padding(
          padding: const EdgeInsets.only(bottom: 13),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    moneyText(item.amount),
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
              if (item.subtitle != null) ...[
                const SizedBox(height: 2),
                Text(item.subtitle!,
                    style: Theme.of(context).textTheme.labelSmall),
              ],
              const SizedBox(height: 7),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: Stack(
                  children: [
                    Container(
                      height: 9,
                      color:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                    ),
                    FractionallySizedBox(
                      widthFactor: ratio,
                      child: Container(height: 9, color: barColor),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(growable: false),
    );
  }
}

class DailySpendingBarChart extends StatelessWidget {
  const DailySpendingBarChart({
    super.key,
    required this.days,
    this.height = 190,
    this.showIncome = true,
    this.showAllDays = false,
  });

  final List<HeatmapDay> days;
  final double height;
  final bool showIncome;
  final bool showAllDays;

  @override
  Widget build(BuildContext context) {
    final visible = (showAllDays
            ? days
            : days.where((day) => day.expense > 0 || day.income > 0))
        .toList(growable: false);
    final hasData = visible.any(
      (day) => day.expense > 0 || (showIncome && day.income > 0),
    );
    if (visible.isEmpty || !hasData) {
      return SizedBox(
        height: height,
        child: const Center(child: Text('当前周期暂无每日收支数据')),
      );
    }

    final maximum = max(
      1,
      visible
          .map((day) => showIncome ? max(day.expense, day.income) : day.expense)
          .reduce(max),
    );
    final disabled = MediaQuery.disableAnimationsOf(context);
    final scheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: double.infinity,
      height: height,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: disabled ? Duration.zero : const Duration(milliseconds: 620),
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) => RepaintBoundary(
          child: CustomPaint(
            painter: _DailySpendingBarPainter(
              days: visible,
              maximum: _niceMaximum(maximum),
              progress: progress,
              showIncome: showIncome,
              expenseColor: AnalyticsPalette.expense,
              incomeColor: AnalyticsPalette.income,
              gridColor: scheme.outlineVariant,
              textColor: scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _DailySpendingBarPainter extends CustomPainter {
  const _DailySpendingBarPainter({
    required this.days,
    required this.maximum,
    required this.progress,
    required this.showIncome,
    required this.expenseColor,
    required this.incomeColor,
    required this.gridColor,
    required this.textColor,
  });

  final List<HeatmapDay> days;
  final int maximum;
  final double progress;
  final bool showIncome;
  final Color expenseColor;
  final Color incomeColor;
  final Color gridColor;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 39.0;
    const right = 7.0;
    const top = 8.0;
    const bottom = 28.0;
    final chart =
        Rect.fromLTRB(left, top, size.width - right, size.height - bottom);
    if (chart.width <= 0 || chart.height <= 0 || days.isEmpty) return;

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: .55)
      ..strokeWidth = 1;
    for (var index = 0; index <= 4; index++) {
      final ratio = index / 4;
      final y = chart.bottom - chart.height * ratio;
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
      final value = (maximum * ratio).round();
      _paintText(
        canvas,
        _compactMoney(value),
        Offset(0, y - 7),
        TextStyle(
          color: textColor.withValues(alpha: .52),
          fontSize: 10.5,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );
    }

    final groupWidth = chart.width / days.length;
    final singleBarWidth = min(7.0, max(.7, groupWidth * .54));
    final pairedBarWidth = min(5.0, max(.45, groupWidth * .28));
    for (var index = 0; index < days.length; index++) {
      final day = days[index];
      final centerX = chart.left + groupWidth * (index + .5);
      if (showIncome) {
        _drawBar(
          canvas,
          chart,
          centerX - pairedBarWidth - .8,
          pairedBarWidth,
          day.expense,
          expenseColor,
        );
        _drawBar(
          canvas,
          chart,
          centerX + .8,
          pairedBarWidth,
          day.income,
          incomeColor,
        );
      } else {
        _drawBar(
          canvas,
          chart,
          centerX - singleBarWidth / 2,
          singleBarWidth,
          day.expense,
          expenseColor,
        );
      }
    }

    final desiredLabels = min(5, days.length);
    final labelIndexes = <int>{};
    if (desiredLabels == 1) {
      labelIndexes.add(0);
    } else {
      for (var index = 0; index < desiredLabels; index++) {
        labelIndexes.add(
          (index * (days.length - 1) / (desiredLabels - 1)).round(),
        );
      }
    }
    for (final index in labelIndexes) {
      final day = days[index];
      final centerX = chart.left + groupWidth * (index + .5);
      final painter = TextPainter(
        text: TextSpan(
          text: '${day.date.month}/${day.date.day}',
          style: TextStyle(
            color: textColor.withValues(alpha: .56),
            fontSize: 10.5,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 38);
      painter.paint(
        canvas,
        Offset(
          (centerX - painter.width / 2)
              .clamp(chart.left, chart.right - painter.width),
          chart.bottom + 7,
        ),
      );
    }
  }

  void _drawBar(
    Canvas canvas,
    Rect chart,
    double left,
    double width,
    int value,
    Color color,
  ) {
    if (value <= 0) return;
    final ratio = (value / maximum).clamp(0.0, 1.0).toDouble();
    final barHeight = max(2.5, chart.height * ratio * progress);
    final rect = RRect.fromRectAndCorners(
      Rect.fromLTWH(left, chart.bottom - barHeight, width, barHeight),
      topLeft: Radius.circular(min(3.0, width / 2)),
      topRight: Radius.circular(min(3.0, width / 2)),
    );
    canvas.drawRRect(rect, Paint()..color = color.withValues(alpha: .92));
  }

  @override
  bool shouldRepaint(covariant _DailySpendingBarPainter oldDelegate) {
    return oldDelegate.days != days ||
        oldDelegate.maximum != maximum ||
        oldDelegate.progress != progress ||
        oldDelegate.showIncome != showIncome ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.textColor != textColor;
  }
}

class CashFlowColumnChart extends StatelessWidget {
  const CashFlowColumnChart({
    super.key,
    required this.series,
    this.height = 210,
  });

  final List<AnalyticsSeriesPoint> series;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (series.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(child: Text('当前范围暂无现金流数据')),
      );
    }
    final maximum = max(
      1,
      series.map((item) => item.cashFlow.abs()).reduce(max),
    );
    return SizedBox(
      height: height,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: series.map((point) {
            final positive = point.cashFlow >= 0;
            final ratio = point.cashFlow.abs() / maximum;
            final barHeight = max(4.0, (height - 58) * ratio / 2);
            return SizedBox(
              width: 42,
              child: Column(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        if (positive)
                          Container(
                            width: 16,
                            height: barHeight,
                            decoration: BoxDecoration(
                              color: AnalyticsPalette.positive,
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(6),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    height: 1,
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.start,
                      children: [
                        if (!positive)
                          Container(
                            width: 16,
                            height: barHeight,
                            decoration: BoxDecoration(
                              color: AnalyticsPalette.expense,
                              borderRadius: const BorderRadius.vertical(
                                bottom: Radius.circular(6),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    point.label,
                    maxLines: 1,
                    overflow: TextOverflow.fade,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            );
          }).toList(growable: false),
        ),
      ),
    );
  }
}

class _ChartTooltip extends StatelessWidget {
  const _ChartTooltip({required this.title, required this.lines});

  final String title;
  final List<_TooltipLine> lines;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: .94),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: .8)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .08),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style:
                    const TextStyle(fontWeight: FontWeight.w900, fontSize: 12)),
            const SizedBox(height: 5),
            for (final line in lines)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                          color: line.color, shape: BoxShape.circle),
                    ),
                    const SizedBox(width: 6),
                    Text('${line.label} ${line.value}',
                        style: const TextStyle(fontSize: 11)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _TooltipLine {
  const _TooltipLine(
      {required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;
}
