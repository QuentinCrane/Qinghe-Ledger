import 'dart:math';
import 'package:flutter/material.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import 'analytics_engine.dart';

abstract final class AnalyticsPalette {
  static const expense = Color(0xFFE2645A);
  static const income = Color(0xFF3B82C4);
  static const reimbursement = Color(0xFF8C6DD7);
  static const positive = Color(0xFF2F9A78);
  static const warning = Color(0xFFE4A13A);

  static const categories = <Color>[
    Color(0xFF2F9A78),
    Color(0xFF4F8FD8),
    Color(0xFFF09A5B),
    Color(0xFF8B74D6),
    Color(0xFFE06F82),
    Color(0xFF59A9A4),
    Color(0xFFD3A53F),
    Color(0xFF708096),
  ];
}

class InteractiveTrendChart extends StatefulWidget {
  const InteractiveTrendChart({
    super.key,
    required this.series,
    this.height = 250,
    this.showExpense = true,
    this.showIncome = true,
  });

  final List<AnalyticsSeriesPoint> series;
  final double height;
  final bool showExpense;
  final bool showIncome;

  @override
  State<InteractiveTrendChart> createState() => _InteractiveTrendChartState();
}

class _InteractiveTrendChartState extends State<InteractiveTrendChart> {
  int? selectedIndex;

  @override
  void didUpdateWidget(covariant InteractiveTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (selectedIndex != null && selectedIndex! >= widget.series.length) {
      selectedIndex = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = selectedIndex == null || widget.series.isEmpty
        ? null
        : widget.series[selectedIndex!];
    final textColor = Theme.of(context).colorScheme.onSurface;
    final gridColor = Theme.of(context).colorScheme.outlineVariant;

    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) =>
                _select(details.localPosition.dx, constraints.maxWidth),
            onHorizontalDragStart: (details) =>
                _select(details.localPosition.dx, constraints.maxWidth),
            onHorizontalDragUpdate: (details) =>
                _select(details.localPosition.dx, constraints.maxWidth),
            onHorizontalDragEnd: (_) => setState(() => selectedIndex = null),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _TrendChartPainter(
                      series: widget.series,
                      selectedIndex: selectedIndex,
                      showExpense: widget.showExpense,
                      showIncome: widget.showIncome,
                      expenseColor: AnalyticsPalette.expense,
                      incomeColor: AnalyticsPalette.income,
                      textColor: textColor,
                      gridColor: gridColor,
                    ),
                  ),
                ),
                if (selected != null)
                  Positioned(
                    top: 2,
                    right: 6,
                    child: _ChartTooltip(
                      title: selected.label,
                      lines: [
                        if (widget.showExpense)
                          _TooltipLine(
                            label: '支出',
                            value: moneyText(selected.expense),
                            color: AnalyticsPalette.expense,
                          ),
                        if (widget.showIncome)
                          _TooltipLine(
                            label: '收入',
                            value: moneyText(selected.income),
                            color: AnalyticsPalette.income,
                          ),
                        _TooltipLine(
                          label: '净流量',
                          value: moneyText(selected.cashFlow),
                          color: selected.cashFlow >= 0
                              ? AnalyticsPalette.positive
                              : AnalyticsPalette.warning,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _select(double localX, double width) {
    if (widget.series.isEmpty || width <= 72) return;
    const left = 44.0;
    const right = 12.0;
    final drawable = max(1.0, width - left - right);
    final normalized = ((localX - left) / drawable).clamp(0.0, 1.0);
    final index = (normalized * (widget.series.length - 1)).round();
    if (index != selectedIndex) setState(() => selectedIndex = index);
  }
}

class _TrendChartPainter extends CustomPainter {
  const _TrendChartPainter({
    required this.series,
    required this.selectedIndex,
    required this.showExpense,
    required this.showIncome,
    required this.expenseColor,
    required this.incomeColor,
    required this.textColor,
    required this.gridColor,
  });

  final List<AnalyticsSeriesPoint> series;
  final int? selectedIndex;
  final bool showExpense;
  final bool showIncome;
  final Color expenseColor;
  final Color incomeColor;
  final Color textColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 44.0;
    const right = 12.0;
    const top = 22.0;
    const bottom = 28.0;
    final chart =
        Rect.fromLTRB(left, top, size.width - right, size.height - bottom);
    if (chart.width <= 0 || chart.height <= 0) return;

    final values = <int>[0];
    if (showExpense) values.addAll(series.map((item) => item.expense));
    if (showIncome) values.addAll(series.map((item) => item.income));
    final maximum = max(1, values.reduce(max));
    final roundedMaximum = _niceMaximum(maximum);

    _drawGrid(canvas, chart, roundedMaximum);
    if (series.isEmpty) {
      _drawEmpty(canvas, chart);
      return;
    }

    if (showExpense) {
      _drawSeries(
        canvas,
        chart,
        roundedMaximum,
        series.map((item) => item.expense).toList(growable: false),
        expenseColor,
      );
    }
    if (showIncome) {
      _drawSeries(
        canvas,
        chart,
        roundedMaximum,
        series.map((item) => item.income).toList(growable: false),
        incomeColor,
      );
    }

    _drawXAxis(canvas, chart);
    if (selectedIndex != null &&
        selectedIndex! >= 0 &&
        selectedIndex! < series.length) {
      _drawSelection(canvas, chart, roundedMaximum, selectedIndex!);
    }
  }

  void _drawGrid(Canvas canvas, Rect chart, int maximum) {
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: .55)
      ..strokeWidth = 1;
    for (var index = 0; index <= 4; index++) {
      final ratio = index / 4;
      final y = chart.bottom - chart.height * ratio;
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
      final amount = (maximum * ratio).round();
      _paintText(
        canvas,
        _compactMoney(amount),
        Offset(0, y - 7),
        TextStyle(
          fontSize: 10,
          color: textColor.withValues(alpha: .55),
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );
    }
  }

  void _drawEmpty(Canvas canvas, Rect chart) {
    final painter = TextPainter(
      text: TextSpan(
        text: '暂无趋势数据',
        style: TextStyle(
          color: textColor.withValues(alpha: .55),
          fontSize: 12,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(
      canvas,
      Offset(
        chart.center.dx - painter.width / 2,
        chart.center.dy - painter.height / 2,
      ),
    );
  }

  void _drawSeries(
    Canvas canvas,
    Rect chart,
    int maximum,
    List<int> values,
    Color color,
  ) {
    if (values.isEmpty) return;
    final points = <Offset>[];
    for (var index = 0; index < values.length; index++) {
      final x = values.length == 1
          ? chart.center.dx
          : chart.left + chart.width * index / (values.length - 1);
      final y = chart.bottom - chart.height * values[index] / maximum;
      points.add(Offset(x, y));
    }

    final linePath = _smoothPath(points);
    final fillPath = Path.from(linePath)
      ..lineTo(points.last.dx, chart.bottom)
      ..lineTo(points.first.dx, chart.bottom)
      ..close();
    final fillPaint = Paint()..color = color.withValues(alpha: .075);
    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(linePath, linePaint);
  }

  void _drawXAxis(Canvas canvas, Rect chart) {
    if (series.isEmpty) return;
    final desiredLabels = min(6, series.length);
    final indexes = <int>{};
    if (desiredLabels <= 1) {
      indexes.add(0);
    } else {
      for (var index = 0; index < desiredLabels; index++) {
        indexes
            .add((index * (series.length - 1) / (desiredLabels - 1)).round());
      }
    }

    for (final index in indexes) {
      final x = series.length == 1
          ? chart.center.dx
          : chart.left + chart.width * index / (series.length - 1);
      final label = series[index].label;
      final painter = TextPainter(
        text: TextSpan(
          text: label,
          style: TextStyle(
            fontSize: 10,
            color: textColor.withValues(alpha: .55),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 54);
      painter.paint(
        canvas,
        Offset(
          (x - painter.width / 2)
              .clamp(0.0, max(0.0, chart.right - painter.width)),
          chart.bottom + 8,
        ),
      );
    }
  }

  void _drawSelection(Canvas canvas, Rect chart, int maximum, int index) {
    final x = series.length == 1
        ? chart.center.dx
        : chart.left + chart.width * index / (series.length - 1);
    final selectionPaint = Paint()
      ..color = textColor.withValues(alpha: .22)
      ..strokeWidth = 1;
    canvas.drawLine(
        Offset(x, chart.top), Offset(x, chart.bottom), selectionPaint);

    void point(int value, Color color) {
      final y = chart.bottom - chart.height * value / maximum;
      canvas.drawCircle(
          Offset(x, y), 6, Paint()..color = color.withValues(alpha: .2));
      canvas.drawCircle(Offset(x, y), 3.2, Paint()..color = color);
    }

    if (showExpense) point(series[index].expense, expenseColor);
    if (showIncome) point(series[index].income, incomeColor);
  }

  @override
  bool shouldRepaint(covariant _TrendChartPainter oldDelegate) {
    return oldDelegate.series != series ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.showExpense != showExpense ||
        oldDelegate.showIncome != showIncome ||
        oldDelegate.textColor != textColor ||
        oldDelegate.gridColor != gridColor;
  }
}

class CumulativeCashFlowChart extends StatelessWidget {
  const CumulativeCashFlowChart({
    super.key,
    required this.series,
    this.height = 200,
  });

  final List<AnalyticsSeriesPoint> series;
  final double height;

  @override
  Widget build(BuildContext context) {
    if (series.isEmpty) {
      return SizedBox(
        width: double.infinity,
        height: height,
        child: Center(
          child: Text(
            '当前范围暂无现金流数据',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
      );
    }
    return SizedBox(
      width: double.infinity,
      height: height,
      child: RepaintBoundary(
        child: SizedBox.expand(
          child: CustomPaint(
            painter: _CumulativePainter(
              series: series,
              positiveColor: AnalyticsPalette.positive,
              negativeColor: AnalyticsPalette.expense,
              gridColor: Theme.of(context).colorScheme.outlineVariant,
              textColor: Theme.of(context).colorScheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}

class _CumulativePainter extends CustomPainter {
  const _CumulativePainter({
    required this.series,
    required this.positiveColor,
    required this.negativeColor,
    required this.gridColor,
    required this.textColor,
  });

  final List<AnalyticsSeriesPoint> series;
  final Color positiveColor;
  final Color negativeColor;
  final Color gridColor;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 44.0;
    const right = 12.0;
    const top = 16.0;
    const bottom = 26.0;
    final chart =
        Rect.fromLTRB(left, top, size.width - right, size.height - bottom);
    if (chart.width <= 0 || chart.height <= 0) return;

    var running = 0;
    final values = <int>[];
    for (final point in series) {
      running += point.cashFlow;
      values.add(running);
    }
    if (values.isEmpty) values.add(0);
    final minimum = min(0, values.reduce(min));
    final maximum = max(0, values.reduce(max));
    final span = max(1, maximum - minimum);
    final zeroY = chart.bottom - chart.height * (0 - minimum) / span;

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: .55)
      ..strokeWidth = 1;
    for (var index = 0; index <= 4; index++) {
      final y = chart.top + chart.height * index / 4;
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
    }
    canvas.drawLine(
      Offset(chart.left, zeroY),
      Offset(chart.right, zeroY),
      Paint()
        ..color = textColor.withValues(alpha: .32)
        ..strokeWidth = 1.2,
    );

    final points = <Offset>[];
    for (var index = 0; index < values.length; index++) {
      final x = values.length == 1
          ? chart.center.dx
          : chart.left + chart.width * index / (values.length - 1);
      final y = chart.bottom - chart.height * (values[index] - minimum) / span;
      points.add(Offset(x, y));
    }

    final path = _smoothPath(points);
    final color = running >= 0 ? positiveColor : negativeColor;
    final area = Path.from(path)
      ..lineTo(points.last.dx, zeroY)
      ..lineTo(points.first.dx, zeroY)
      ..close();
    canvas.drawPath(
      area,
      Paint()..color = color.withValues(alpha: .08),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..strokeCap = StrokeCap.round,
    );
    if (points.length == 1) {
      canvas.drawCircle(
          points.first, 5.5, Paint()..color = color.withValues(alpha: .2));
      canvas.drawCircle(points.first, 3.0, Paint()..color = color);
    }

    _paintText(
      canvas,
      _compactMoney(maximum),
      const Offset(0, 8),
      TextStyle(fontSize: 10, color: textColor.withValues(alpha: .55)),
    );
    _paintText(
      canvas,
      _compactMoney(minimum),
      Offset(0, chart.bottom - 8),
      TextStyle(fontSize: 10, color: textColor.withValues(alpha: .55)),
    );
  }

  @override
  bool shouldRepaint(covariant _CumulativePainter oldDelegate) {
    return oldDelegate.series != series ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.textColor != textColor;
  }
}

class DonutBreakdownChart extends StatefulWidget {
  const DonutBreakdownChart({
    super.key,
    required this.items,
    this.height = 220,
    this.onSelectionChanged,
  });

  final List<CategoryAnalytics> items;
  final double height;
  final ValueChanged<int?>? onSelectionChanged;

  @override
  State<DonutBreakdownChart> createState() => _DonutBreakdownChartState();
}

class _DonutBreakdownChartState extends State<DonutBreakdownChart> {
  int? selectedIndex;

  @override
  Widget build(BuildContext context) {
    final total = widget.items.fold<int>(0, (sum, item) => sum + item.amount);
    final selected =
        selectedIndex == null || selectedIndex! >= widget.items.length
            ? null
            : widget.items[selectedIndex!];

    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (details) {
            final index = _hitTest(
              details.localPosition,
              Size(constraints.maxWidth, widget.height),
            );
            setState(() => selectedIndex = index);
            widget.onSelectionChanged?.call(index);
          },
          child: CustomPaint(
            painter: _DonutPainter(
              items: widget.items,
              selectedIndex: selectedIndex,
              total: total,
              centerTitle: selected?.name ?? '总支出',
              centerValue: moneyText(selected?.amount ?? total),
              textColor: Theme.of(context).colorScheme.onSurface,
              trackColor: Theme.of(context).colorScheme.surfaceContainerHighest,
            ),
          ),
        ),
      ),
    );
  }

  int? _hitTest(Offset position, Size size) {
    if (widget.items.isEmpty) return null;
    final center = Offset(size.width / 2, size.height / 2);
    final delta = position - center;
    final distance = delta.distance;
    final outer = min(size.width, size.height) * .38;
    final inner = outer * .58;
    if (distance < inner || distance > outer + 12) return null;

    var angle = atan2(delta.dy, delta.dx) + pi / 2;
    if (angle < 0) angle += pi * 2;
    final total = widget.items.fold<int>(0, (sum, item) => sum + item.amount);
    if (total <= 0) return null;
    var cursor = 0.0;
    for (var index = 0; index < widget.items.length; index++) {
      final sweep = widget.items[index].amount / total * pi * 2;
      if (angle >= cursor && angle <= cursor + sweep) return index;
      cursor += sweep;
    }
    return null;
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.items,
    required this.selectedIndex,
    required this.total,
    required this.centerTitle,
    required this.centerValue,
    required this.textColor,
    required this.trackColor,
  });

  final List<CategoryAnalytics> items;
  final int? selectedIndex;
  final int total;
  final String centerTitle;
  final String centerValue;
  final Color textColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) * .34;
    final rect = Rect.fromCircle(center: center, radius: radius);
    final baseWidth = radius * .33;

    canvas.drawArc(
      rect,
      0,
      pi * 2,
      false,
      Paint()
        ..color = trackColor.withValues(alpha: .72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = baseWidth
        ..strokeCap = StrokeCap.round,
    );

    if (total > 0) {
      var start = -pi / 2;
      for (var index = 0; index < items.length; index++) {
        final item = items[index];
        final rawSweep = item.amount / total * pi * 2;
        final gap = min(.035, rawSweep * .12);
        final selected = selectedIndex == index;
        canvas.drawArc(
          rect,
          start + gap / 2,
          max(0, rawSweep - gap),
          false,
          Paint()
            ..color = AnalyticsPalette
                .categories[index % AnalyticsPalette.categories.length]
                .withValues(alpha: selectedIndex == null || selected ? 1 : .35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = selected ? baseWidth + 8 : baseWidth
            ..strokeCap = StrokeCap.round,
        );
        start += rawSweep;
      }
    }

    final titlePainter = TextPainter(
      text: TextSpan(
        text: centerTitle,
        style: TextStyle(
          fontSize: 12,
          color: textColor.withValues(alpha: .62),
          fontWeight: FontWeight.w600,
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: radius * 1.2);
    final valuePainter = TextPainter(
      text: TextSpan(
        text: centerValue,
        style: TextStyle(
          fontSize: 18,
          color: textColor,
          fontWeight: FontWeight.w900,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: radius * 1.45);

    titlePainter.paint(
      canvas,
      Offset(center.dx - titlePainter.width / 2, center.dy - 24),
    );
    valuePainter.paint(
      canvas,
      Offset(center.dx - valuePainter.width / 2, center.dy - 2),
    );
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) {
    return oldDelegate.items != items ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.textColor != textColor ||
        oldDelegate.trackColor != trackColor;
  }
}

class SpendingHeatmap extends StatelessWidget {
  const SpendingHeatmap({
    super.key,
    required this.days,
    this.cellSize = 14,
  });

  final List<HeatmapDay> days;
  final double cellSize;

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) {
      return const SizedBox(height: 90, child: Center(child: Text('暂无日历数据')));
    }

    final byDate = <DateTime, HeatmapDay>{
      for (final item in days)
        DateTime(item.date.year, item.date.month, item.date.day): item,
    };
    final first = DateTime(
        days.first.date.year, days.first.date.month, days.first.date.day);
    final last =
        DateTime(days.last.date.year, days.last.date.month, days.last.date.day);
    final gridStart = first.subtract(Duration(days: first.weekday - 1));
    final gridEnd = last.add(Duration(days: 7 - last.weekday));
    final weekCount = gridEnd.difference(gridStart).inDays ~/ 7 + 1;
    final maximum = max(1, days.map((item) => item.expense).fold<int>(0, max));
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('少', style: Theme.of(context).textTheme.labelSmall),
            const SizedBox(width: 6),
            for (var level = 0; level < 5; level++) ...[
              Container(
                width: cellSize,
                height: cellSize,
                decoration: BoxDecoration(
                  color: _heatColor(scheme.primary, level / 4,
                      scheme.surfaceContainerHighest),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 3),
            ],
            Text('多', style: Theme.of(context).textTheme.labelSmall),
            const Spacer(),
            Text('横向滑动查看更多', style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: cellSize * 7 + 6 * 6,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: List.generate(weekCount, (weekIndex) {
                return Padding(
                  padding: const EdgeInsets.only(right: 5),
                  child: Column(
                    children: List.generate(7, (weekdayIndex) {
                      final date = gridStart.add(
                        Duration(days: weekIndex * 7 + weekdayIndex),
                      );
                      final item = byDate[date];
                      final inside =
                          !date.isBefore(first) && !date.isAfter(last);
                      final ratio = item == null ? 0.0 : item.expense / maximum;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Tooltip(
                          message: inside
                              ? '${date.month}月${date.day}日\n支出 ${moneyText(item?.expense ?? 0)}\n${item?.count ?? 0} 笔流水'
                              : '',
                          child: Container(
                            width: cellSize,
                            height: cellSize,
                            decoration: BoxDecoration(
                              color: inside
                                  ? _heatColor(
                                      scheme.primary,
                                      ratio,
                                      scheme.surfaceContainerHighest,
                                    )
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(4),
                              border: inside && item != null && item.income > 0
                                  ? Border.all(
                                      color: AnalyticsPalette.income
                                          .withValues(alpha: .8),
                                      width: 1,
                                    )
                                  : null,
                            ),
                          ),
                        ),
                      );
                    }),
                  ),
                );
              }),
            ),
          ),
        ),
      ],
    );
  }

  Color _heatColor(Color base, double ratio, Color empty) {
    if (ratio <= 0) return empty.withValues(alpha: .7);
    final adjusted = (.22 + sqrt(ratio.clamp(0.0, 1.0).toDouble()) * .78)
        .clamp(0.0, 1.0)
        .toDouble();
    return Color.lerp(empty, base, adjusted) ?? base;
  }
}

class CashFlowBridgeChart extends StatelessWidget {
  const CashFlowBridgeChart({
    super.key,
    required this.income,
    required this.expense,
    required this.reimbursed,
  });

  final int income;
  final int expense;
  final int reimbursed;

  @override
  Widget build(BuildContext context) {
    final net = income + reimbursed - expense;
    final maximum = max(1, max(income + reimbursed, expense));
    return Column(
      children: [
        _FlowBar(
          label: '收入',
          amount: income,
          ratio: income / maximum,
          color: AnalyticsPalette.income,
          icon: QingheIcons.south_west_rounded,
        ),
        const SizedBox(height: 12),
        _FlowBar(
          label: '报销回流',
          amount: reimbursed,
          ratio: reimbursed / maximum,
          color: AnalyticsPalette.reimbursement,
          icon: QingheIcons.replay_rounded,
        ),
        const SizedBox(height: 12),
        _FlowBar(
          label: '支出',
          amount: expense,
          ratio: expense / maximum,
          color: AnalyticsPalette.expense,
          icon: QingheIcons.north_east_rounded,
        ),
        const SizedBox(height: 14),
        Divider(color: Theme.of(context).colorScheme.outlineVariant),
        const SizedBox(height: 6),
        Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: (net >= 0
                      ? AnalyticsPalette.positive
                      : AnalyticsPalette.expense)
                  .withValues(alpha: .14),
              child: Icon(
                net >= 0
                    ? QingheIcons.trending_up_rounded
                    : QingheIcons.trending_down_rounded,
                size: 20,
                color: net >= 0
                    ? AnalyticsPalette.positive
                    : AnalyticsPalette.expense,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child:
                  Text('净现金流', style: TextStyle(fontWeight: FontWeight.w800)),
            ),
            Text(
              moneyText(net),
              style: TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 18,
                color: net >= 0
                    ? AnalyticsPalette.positive
                    : AnalyticsPalette.expense,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _FlowBar extends StatelessWidget {
  const _FlowBar({
    required this.label,
    required this.amount,
    required this.ratio,
    required this.color,
    required this.icon,
  });

  final String label;
  final int amount;
  final double ratio;
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text(label)),
            Text(
              moneyText(amount),
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: SizedBox(
            height: 9,
            child: Stack(
              fit: StackFit.expand,
              children: [
                ColoredBox(
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withValues(alpha: .75),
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
      ],
    );
  }
}

class MoneyFlowDestination {
  const MoneyFlowDestination({
    required this.label,
    required this.amount,
    required this.color,
    required this.icon,
    this.subtitle,
    this.reverse = false,
  });

  final String label;
  final int amount;
  final Color color;
  final IconData icon;
  final String? subtitle;
  final bool reverse;
}

class AnimatedMoneyFlowChart extends StatefulWidget {
  const AnimatedMoneyFlowChart({
    super.key,
    required this.inflow,
    required this.destinations,
    this.height = 244,
  }) : assert(destinations.length == 3);

  final int inflow;
  final List<MoneyFlowDestination> destinations;
  final double height;

  @override
  State<AnimatedMoneyFlowChart> createState() => _AnimatedMoneyFlowChartState();
}

class _AnimatedMoneyFlowChartState extends State<AnimatedMoneyFlowChart>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  bool? _motionDisabled;
  int? _selectedIndex;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disabled = MediaQuery.disableAnimationsOf(context);
    if (_motionDisabled == disabled) return;
    _motionDisabled = disabled;
    if (disabled) {
      _controller
        ..stop()
        ..value = .18;
    } else {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final visibleDestinations = widget.destinations.take(3).toList();
    final denominator = max(1, widget.inflow);

    return Semantics(
      label: [
        '本期资金流入${moneyText(widget.inflow)}',
        for (final item in visibleDestinations)
          '${item.label}${moneyText(item.amount)}',
      ].join('，'),
      child: SizedBox(
        height: widget.height,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final sourceWidth = (width * .25).clamp(88.0, 100.0).toDouble();
            final targetWidth = (width * .34).clamp(110.0, 128.0).toDouble();
            const nodeHeight = 64.0;
            final sourceTop = (widget.height - nodeHeight) / 2;
            final targetGap = (widget.height - nodeHeight * 3) / 2;
            final targetTops = <double>[
              0,
              nodeHeight + targetGap,
              (nodeHeight + targetGap) * 2,
            ];
            final sourceAnchor = Offset(sourceWidth - 2, widget.height / 2);
            final targetLeft = width - targetWidth;
            final targetAnchors = <Offset>[
              Offset(targetLeft + 2, targetTops[0] + nodeHeight / 2),
              Offset(targetLeft + 2, targetTops[1] + nodeHeight / 2),
              Offset(targetLeft + 2, targetTops[2] + nodeHeight / 2),
            ];

            return Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: _MoneyFlowPainter(
                        animation: _controller,
                        motionEnabled: !MediaQuery.disableAnimationsOf(context),
                        source: sourceAnchor,
                        targets: targetAnchors,
                        destinations: visibleDestinations,
                        selectedIndex: _selectedIndex,
                        primaryColor: scheme.primary,
                        trackColor: scheme.outlineVariant,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  top: sourceTop,
                  width: sourceWidth,
                  height: nodeHeight,
                  child: _MoneyFlowNode(
                    label: '本期流入',
                    value: moneyText(widget.inflow),
                    subtitle: '收入与回流',
                    icon: QingheIcons.account_balance_wallet_outlined,
                    color: scheme.primary,
                    selected: _selectedIndex == null,
                    compact: true,
                    onTap: () => setState(() => _selectedIndex = null),
                  ),
                ),
                for (var index = 0; index < visibleDestinations.length; index++)
                  Positioned(
                    left: targetLeft,
                    top: targetTops[index],
                    width: targetWidth,
                    height: nodeHeight,
                    child: _MoneyFlowNode(
                      label: visibleDestinations[index].label,
                      value: moneyText(visibleDestinations[index].amount),
                      subtitle: visibleDestinations[index].subtitle ??
                          '${(visibleDestinations[index].amount / denominator * 100).toStringAsFixed(1)}%',
                      icon: visibleDestinations[index].icon,
                      color: visibleDestinations[index].color,
                      selected:
                          _selectedIndex == null || _selectedIndex == index,
                      compact: false,
                      onTap: () => setState(() {
                        _selectedIndex = _selectedIndex == index ? null : index;
                      }),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MoneyFlowNode extends StatelessWidget {
  const _MoneyFlowNode({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.selected,
    required this.compact,
    required this.onTap,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool selected;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedOpacity(
      opacity: selected ? 1 : .48,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 220),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(17),
          child: Ink(
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 7 : 10,
              vertical: 8,
            ),
            decoration: BoxDecoration(
              color: Color.lerp(
                scheme.surfaceContainerLowest,
                color,
                Theme.of(context).brightness == Brightness.dark ? .10 : .055,
              ),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: color.withValues(alpha: selected ? .34 : .16),
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: selected ? .08 : .02),
                  blurRadius: 12,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: compact ? 26 : 30,
                  height: compact ? 26 : 30,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .13),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: compact ? 15 : 17, color: color),
                ),
                SizedBox(width: compact ? 6 : 8),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style:
                            Theme.of(context).textTheme.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  fontSize: compact ? 10.5 : null,
                                ),
                      ),
                      const SizedBox(height: 1),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          value,
                          style: TextStyle(
                            color: color,
                            fontSize: compact ? 13 : 14,
                            fontWeight: FontWeight.w900,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              fontSize: compact ? 8.8 : 9.5,
                              color: scheme.onSurfaceVariant,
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
  }
}

class _MoneyFlowPainter extends CustomPainter {
  _MoneyFlowPainter({
    required this.animation,
    required this.motionEnabled,
    required this.source,
    required this.targets,
    required this.destinations,
    required this.selectedIndex,
    required this.primaryColor,
    required this.trackColor,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final bool motionEnabled;
  final Offset source;
  final List<Offset> targets;
  final List<MoneyFlowDestination> destinations;
  final int? selectedIndex;
  final Color primaryColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (targets.isEmpty || destinations.isEmpty) return;
    final hub = Offset(
      source.dx + (targets.first.dx - source.dx) * .38,
      source.dy,
    );
    final maximum = max(
      1,
      destinations.fold<int>(0, (value, item) => max(value, item.amount)),
    );
    final trunk = Path()
      ..moveTo(source.dx, source.dy)
      ..cubicTo(
        source.dx + 18,
        source.dy,
        hub.dx - 16,
        hub.dy,
        hub.dx,
        hub.dy,
      );

    canvas.drawPath(
      trunk,
      Paint()
        ..color = trackColor.withValues(alpha: .34)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 24
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawPath(
      trunk,
      Paint()
        ..color = primaryColor.withValues(alpha: .52)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 16
        ..strokeCap = StrokeCap.round,
    );

    final branchPaths = <Path>[];
    for (var index = 0; index < targets.length; index++) {
      final target = targets[index];
      final path = Path()
        ..moveTo(hub.dx, hub.dy)
        ..cubicTo(
          hub.dx + 28,
          hub.dy,
          target.dx - 34,
          target.dy,
          target.dx,
          target.dy,
        );
      branchPaths.add(path);

      final destination = destinations[index];
      final ratio =
          destination.amount <= 0 ? 0.0 : sqrt(destination.amount / maximum);
      final active = selectedIndex == null || selectedIndex == index;
      final width = 7 + ratio * 14 + (selectedIndex == index ? 2 : 0);

      canvas.drawPath(
        path,
        Paint()
          ..color = trackColor.withValues(alpha: active ? .28 : .12)
          ..style = PaintingStyle.stroke
          ..strokeWidth = width + 7
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawPath(
        path,
        Paint()
          ..color = destination.color.withValues(
            alpha: active ? .62 : .14,
          )
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    canvas.drawCircle(
      hub,
      12,
      Paint()..color = primaryColor.withValues(alpha: .12),
    );
    canvas.drawCircle(
      hub,
      5,
      Paint()..color = primaryColor.withValues(alpha: .92),
    );

    if (motionEnabled) {
      _drawParticles(
        canvas,
        trunk,
        primaryColor,
        animation.value,
        active: true,
        count: 2,
      );
      for (var index = 0; index < branchPaths.length; index++) {
        final active = selectedIndex == null || selectedIndex == index;
        _drawParticles(
          canvas,
          branchPaths[index],
          destinations[index].color,
          (animation.value + index * .12) % 1,
          active: active,
          count: 3,
          reverse: destinations[index].reverse,
        );
      }
    }
  }

  void _drawParticles(
    Canvas canvas,
    Path path,
    Color color,
    double phase, {
    required bool active,
    required int count,
    bool reverse = false,
  }) {
    final metrics = path.computeMetrics();
    if (metrics.isEmpty) return;
    final metric = metrics.first;
    for (var index = 0; index < count; index++) {
      final rawProgress = (phase + index / count) % 1;
      final progress = reverse ? 1 - rawProgress : rawProgress;
      final tangent = metric.getTangentForOffset(metric.length * progress);
      if (tangent == null) continue;
      final opacity = active ? .95 : .24;
      canvas.drawCircle(
        tangent.position,
        active ? 5.2 : 4.2,
        Paint()..color = color.withValues(alpha: opacity * .16),
      );
      canvas.drawCircle(
        tangent.position,
        active ? 2.4 : 1.8,
        Paint()..color = color.withValues(alpha: opacity),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _MoneyFlowPainter oldDelegate) {
    return oldDelegate.source != source ||
        oldDelegate.motionEnabled != motionEnabled ||
        oldDelegate.targets != targets ||
        oldDelegate.destinations != destinations ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.primaryColor != primaryColor ||
        oldDelegate.trackColor != trackColor;
  }
}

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
  });

  final List<RankedAmountDatum> items;
  final int maxItems;
  final Color? color;
  final String emptyText;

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
    return Column(
      children: visible.map((item) {
        final ratio = (item.amount / maximum).clamp(0.0, 1.0);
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
  });

  final List<HeatmapDay> days;
  final double height;

  @override
  Widget build(BuildContext context) {
    final visible =
        days.where((day) => day.expense > 0 || day.income > 0).toList();
    if (visible.isEmpty) {
      return SizedBox(
        height: height,
        child: const Center(child: Text('当前周期暂无每日收支数据')),
      );
    }
    final maximum = max(
      1,
      visible.map((day) => max(day.expense, day.income)).reduce(max),
    );
    return SizedBox(
      height: height,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: visible.map((day) {
            final expenseRatio = day.expense / maximum;
            final incomeRatio = day.income / maximum;
            return SizedBox(
              width: 38,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            child: Container(
                              height: max(3.0, (height - 46) * expenseRatio),
                              decoration: BoxDecoration(
                                color: AnalyticsPalette.expense,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(6),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 3),
                          Expanded(
                            child: Container(
                              height: max(3.0, (height - 46) * incomeRatio),
                              decoration: BoxDecoration(
                                color: AnalyticsPalette.income,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(6),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${day.date.day}',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
            );
          }).toList(growable: false),
        ),
      ),
    );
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

Path _smoothPath(List<Offset> points) {
  final path = Path();
  if (points.isEmpty) return path;
  path.moveTo(points.first.dx, points.first.dy);
  if (points.length == 1) return path;
  for (var index = 1; index < points.length; index++) {
    final previous = points[index - 1];
    final current = points[index];
    final controlX = (previous.dx + current.dx) / 2;
    path.cubicTo(
      controlX,
      previous.dy,
      controlX,
      current.dy,
      current.dx,
      current.dy,
    );
  }
  return path;
}

int _niceMaximum(int value) {
  if (value <= 0) return 1;
  final magnitude = pow(10, max(0, value.toString().length - 1)).toInt();
  final normalized = value / magnitude;
  final nice = normalized <= 1
      ? 1
      : normalized <= 2
          ? 2
          : normalized <= 5
              ? 5
              : 10;
  return nice * magnitude;
}

String _compactMoney(int cents) {
  final yuan = cents / 100;
  if (yuan.abs() >= 10000) return '${(yuan / 10000).toStringAsFixed(1)}万';
  if (yuan.abs() >= 1000) return '${(yuan / 1000).toStringAsFixed(1)}k';
  return yuan.toStringAsFixed(yuan.abs() >= 100 ? 0 : 1);
}

void _paintText(
  Canvas canvas,
  String text,
  Offset offset,
  TextStyle style,
) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(canvas, offset);
}
