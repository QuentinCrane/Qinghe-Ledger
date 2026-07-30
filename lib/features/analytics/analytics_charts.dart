import 'dart:math';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import 'analytics_engine.dart';

abstract final class AnalyticsPalette {
  static const expense = Color(0xFFF2643B);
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

Color analyticsCategoryColor(CategoryAnalytics item, int index) {
  return switch (item.categoryId) {
    'food' => const Color(0xFFF26A3D),
    'housing' => const Color(0xFF2F9A78),
    'transport' => const Color(0xFF62AAA3),
    'shopping' => const Color(0xFF4F8FD8),
    'entertainment' => const Color(0xFF8B74D6),
    'education' => const Color(0xFFE06F82),
    'medical' => const Color(0xFFD95F59),
    'clothing' => const Color(0xFFD3A53F),
    'fund_transfer' => const Color(0xFF708096),
    'other' => const Color(0xFFB49C70),
    _ => AnalyticsPalette.categories[index % AnalyticsPalette.categories.length],
  };
}

class InteractiveTrendChart extends StatefulWidget {
  const InteractiveTrendChart({
    super.key,
    required this.series,
    this.height = 228,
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

class _InteractiveTrendChartState extends State<InteractiveTrendChart>
    with SingleTickerProviderStateMixin {
  int? selectedIndex;
  late final AnimationController _revealController;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
      value: 0,
    )..forward();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) {
      _revealController.value = 1;
    }
  }

  @override
  void didUpdateWidget(covariant InteractiveTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    final seriesChanged = !_sameSeries(oldWidget.series, widget.series);
    final visibilityChanged = oldWidget.showExpense != widget.showExpense ||
        oldWidget.showIncome != widget.showIncome;
    if (selectedIndex != null && selectedIndex! >= widget.series.length) {
      selectedIndex = null;
    }
    if (seriesChanged || visibilityChanged) {
      selectedIndex = null;
      if (_reduceMotion) {
        _revealController.value = 1;
      } else {
        _revealController
          ..stop()
          ..forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _revealController.dispose();
    super.dispose();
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
            child: AnimatedBuilder(
              animation: _revealController,
              builder: (context, _) {
                final progress = Curves.easeOutCubic.transform(
                  _revealController.value,
                );
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _TrendChartPainter(
                            series: widget.series,
                            selectedIndex:
                                progress >= .999 ? selectedIndex : null,
                            showExpense: widget.showExpense,
                            showIncome: widget.showIncome,
                            expenseColor: AnalyticsPalette.expense,
                            incomeColor: AnalyticsPalette.income,
                            textColor: textColor,
                            gridColor: gridColor,
                            revealProgress: progress,
                          ),
                        ),
                      ),
                    ),
                    if (selected != null && progress >= .999)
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
                );
              },
            ),
          );
        },
      ),
    );
  }

  void _select(double localX, double width) {
    if (_revealController.value < .999 ||
        widget.series.isEmpty ||
        width <= 72) {
      return;
    }
    const left = 44.0;
    const right = 12.0;
    final drawable = max(1.0, width - left - right);
    final normalized = ((localX - left) / drawable).clamp(0.0, 1.0);
    final index = (normalized * (widget.series.length - 1)).round();
    if (index != selectedIndex) setState(() => selectedIndex = index);
  }

  static bool _sameSeries(
    List<AnalyticsSeriesPoint> left,
    List<AnalyticsSeriesPoint> right,
  ) {
    if (identical(left, right)) return true;
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      final a = left[index];
      final b = right[index];
      if (a.start != b.start ||
          a.end != b.end ||
          a.label != b.label ||
          a.expense != b.expense ||
          a.income != b.income ||
          a.reimbursed != b.reimbursed ||
          a.cashReimbursed != b.cashReimbursed) {
        return false;
      }
    }
    return true;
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
    required this.revealProgress,
  });

  final List<AnalyticsSeriesPoint> series;
  final int? selectedIndex;
  final bool showExpense;
  final bool showIncome;
  final Color expenseColor;
  final Color incomeColor;
  final Color textColor;
  final Color gridColor;
  final double revealProgress;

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

    _drawXAxis(canvas, chart);

    // Period changes now reveal the new data from left to right. The old
    // implementation multiplied every Y value by the animation progress,
    // which made the chart look like an incorrect loading/scale animation.
    if (revealProgress > 0) {
      final revealRight = chart.left + chart.width * revealProgress;
      canvas.save();
      canvas.clipRect(
        Rect.fromLTRB(
          chart.left - 4,
          chart.top - 6,
          revealRight + 4,
          chart.bottom + 6,
        ),
      );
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
      canvas.restore();
    }

    if (revealProgress >= .999 &&
        selectedIndex != null &&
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
      final ratio = (values[index] / maximum).clamp(0.0, 1.0).toDouble();
      final y = chart.bottom - chart.height * ratio;
      points.add(Offset(x, y));
    }

    final linePath = _smoothPath(points);
    final fillPath = Path.from(linePath)
      ..lineTo(points.last.dx, chart.bottom)
      ..lineTo(points.first.dx, chart.bottom)
      ..close();
    final fillPaint = Paint()..color = color.withValues(alpha: .055);
    final linePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(linePath, linePaint);

    final dotFill = Paint()..color = Colors.white;
    final dotStroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    for (final point in points) {
      canvas.drawCircle(point, 3.0, dotFill);
      canvas.drawCircle(point, 3.0, dotStroke);
    }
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
            fontSize: 11,
            color: textColor.withValues(alpha: .58),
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
        oldDelegate.gridColor != gridColor ||
        oldDelegate.revealProgress != revealProgress;
  }
}

class CumulativeCashFlowChart extends StatelessWidget {
  const CumulativeCashFlowChart({
    super.key,
    required this.series,
    this.events = const [],
    this.height = 210,
  });

  final List<AnalyticsSeriesPoint> series;
  final List<CashFlowEventMarker> events;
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
    final disabled = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      width: double.infinity,
      height: height,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: disabled
            ? Duration.zero
            : const Duration(milliseconds: 720),
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) => RepaintBoundary(
          child: CustomPaint(
            painter: _CumulativePainter(
              series: series,
              events: events,
              progress: progress,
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
    required this.events,
    required this.progress,
    required this.positiveColor,
    required this.negativeColor,
    required this.gridColor,
    required this.textColor,
  });

  final List<AnalyticsSeriesPoint> series;
  final List<CashFlowEventMarker> events;
  final double progress;
  final Color positiveColor;
  final Color negativeColor;
  final Color gridColor;
  final Color textColor;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 42.0;
    const right = 10.0;
    const top = 28.0;
    const bottom = 27.0;
    final chart = Rect.fromLTRB(left, top, size.width - right, size.height - bottom);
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
    final paddedMinimum = minimum == maximum
        ? minimum - 1
        : (minimum - (maximum - minimum) * .08).floor();
    final paddedMaximum = minimum == maximum
        ? maximum + 1
        : (maximum + (maximum - minimum) * .08).ceil();
    final span = max(1, paddedMaximum - paddedMinimum);
    final zeroY = chart.bottom - chart.height * (0 - paddedMinimum) / span;

    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: .58)
      ..strokeWidth = 1;
    for (var index = 0; index <= 4; index++) {
      final ratio = index / 4;
      final y = chart.bottom - chart.height * ratio;
      canvas.drawLine(Offset(chart.left, y), Offset(chart.right, y), gridPaint);
      final amount = (paddedMinimum + span * ratio).round();
      _paintText(
        canvas,
        amount == 0 ? '0.0' : _compactMoney(amount),
        Offset(0, y - 7),
        TextStyle(
          fontSize: 10.5,
          color: textColor.withValues(alpha: .50),
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );
    }
    canvas.drawLine(
      Offset(chart.left, zeroY),
      Offset(chart.right, zeroY),
      Paint()
        ..color = textColor.withValues(alpha: .34)
        ..strokeWidth = 1.15,
    );

    final points = <Offset>[];
    for (var index = 0; index < values.length; index++) {
      final x = values.length == 1
          ? chart.center.dx
          : chart.left + chart.width * index / (values.length - 1);
      final targetY = chart.bottom -
          chart.height * (values[index] - paddedMinimum) / span;
      final y = zeroY + (targetY - zeroY) * progress;
      points.add(Offset(x, y));
    }

    final path = _smoothPath(points);
    final area = Path.from(path)
      ..lineTo(points.last.dx, zeroY)
      ..lineTo(points.first.dx, zeroY)
      ..close();

    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(chart.left, chart.top, chart.right, zeroY))
      ..drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              positiveColor.withValues(alpha: .22),
              positiveColor.withValues(alpha: .025),
            ],
          ).createShader(chart),
      )
      ..drawPath(
        path,
        Paint()
          ..color = positiveColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..restore()
      ..save()
      ..clipRect(Rect.fromLTRB(chart.left, zeroY, chart.right, chart.bottom))
      ..drawPath(
        area,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              negativeColor.withValues(alpha: .025),
              negativeColor.withValues(alpha: .22),
            ],
          ).createShader(chart),
      )
      ..drawPath(
        path,
        Paint()
          ..color = negativeColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.8
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      )
      ..restore();

    if (points.isNotEmpty) {
      final lastColor = values.last >= 0 ? positiveColor : negativeColor;
      canvas.drawCircle(
        points.last,
        5.5,
        Paint()..color = lastColor.withValues(alpha: .15),
      );
      canvas.drawCircle(points.last, 2.8, Paint()..color = lastColor);
    }

    _drawEvents(canvas, chart);
    _drawXAxis(canvas, chart);
  }

  void _drawEvents(Canvas canvas, Rect chart) {
    if (events.isEmpty || series.isEmpty) return;
    final start = series.first.start;
    final end = series.last.end;
    final totalMillis = max(1, end.difference(start).inMilliseconds);
    final visible = events.take(3).toList(growable: false);
    for (var index = 0; index < visible.length; index++) {
      final event = visible[index];
      final ratio = event.date.difference(start).inMilliseconds / totalMillis;
      final x = chart.left + chart.width * ratio.clamp(0.0, 1.0).toDouble();
      final color = event.amount >= 0 ? positiveColor : negativeColor;
      final dashPaint = Paint()
        ..color = color.withValues(alpha: .52)
        ..strokeWidth = 1.1;
      for (var y = chart.top + 8; y < chart.bottom; y += 6) {
        canvas.drawLine(
          Offset(x, y),
          Offset(x, min(chart.bottom, y + 3)),
          dashPaint,
        );
      }
      final label = TextPainter(
        text: TextSpan(
          text: event.label,
          style: TextStyle(
            color: textColor.withValues(alpha: .66),
            fontSize: 10,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: 54);
      label.paint(
        canvas,
        Offset(
          (x - label.width / 2)
              .clamp(chart.left, chart.right - label.width),
          4 + (index.isOdd ? 10 : 0),
        ),
      );
    }
  }

  void _drawXAxis(Canvas canvas, Rect chart) {
    final labelCount = min(6, series.length);
    for (var labelIndex = 0; labelIndex < labelCount; labelIndex++) {
      final index = labelCount == 1
          ? 0
          : (labelIndex * (series.length - 1) / (labelCount - 1)).round();
      final x = series.length == 1
          ? chart.center.dx
          : chart.left + chart.width * index / (series.length - 1);
      final painter = TextPainter(
        text: TextSpan(
          text: series[index].label,
          style: TextStyle(
            fontSize: 10.5,
            color: textColor.withValues(alpha: .52),
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout(maxWidth: 46);
      painter.paint(
        canvas,
        Offset(
          (x - painter.width / 2)
              .clamp(chart.left, chart.right - painter.width),
          chart.bottom + 7,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CumulativePainter oldDelegate) {
    return oldDelegate.series != series ||
        oldDelegate.events != events ||
        oldDelegate.progress != progress ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.textColor != textColor;
  }
}

class DonutBreakdownChart extends StatefulWidget {
  const DonutBreakdownChart({
    super.key,
    required this.items,
    this.height = 236,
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
    final scheme = Theme.of(context).colorScheme;
    final total = widget.items.fold<int>(0, (sum, item) => sum + item.amount);
    final visible = widget.items.take(5).toList(growable: false);
    final selected = selectedIndex == null || selectedIndex! >= widget.items.length
        ? null
        : widget.items[selectedIndex!];
    final disabled = MediaQuery.disableAnimationsOf(context);

    if (widget.items.isEmpty || total <= 0) {
      return SizedBox(
        height: widget.height,
        child: Center(
          child: Text(
            '当前周期暂无分类支出',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
        ),
      );
    }

    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final chartWidth = min(246.0, constraints.maxWidth * .64);
          return Row(
            children: [
              SizedBox(
                width: chartWidth,
                height: widget.height,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) {
                    final index = _hitTest(
                      details.localPosition,
                      Size(chartWidth, widget.height),
                    );
                    setState(() => selectedIndex = index);
                    widget.onSelectionChanged?.call(index);
                  },
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: disabled
                        ? Duration.zero
                        : const Duration(milliseconds: 520),
                    curve: Curves.easeOutCubic,
                    builder: (context, progress, _) => CustomPaint(
                      painter: _CompactDonutPainter(
                        items: widget.items,
                        total: total,
                        selectedIndex: selectedIndex,
                        progress: progress,
                        centerTitle: selected?.name ?? '净支出',
                        centerValue: moneyText(selected?.amount ?? total),
                        textColor: scheme.onSurface,
                        trackColor: scheme.surfaceContainerHighest,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var index = 0; index < visible.length; index++)
                      _CompactDonutLegendRow(
                        item: visible[index],
                        color: analyticsCategoryColor(visible[index], index),
                        selected: selectedIndex == null || selectedIndex == index,
                        onTap: () {
                          final next = selectedIndex == index ? null : index;
                          setState(() => selectedIndex = next);
                          widget.onSelectionChanged?.call(next);
                        },
                      ),
                    if (widget.items.length > visible.length)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            '另有 ${widget.items.length - visible.length} 个分类',
                            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 10.5,
                                ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  int? _hitTest(Offset position, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) * .405;
    final stroke = radius * .27;
    final delta = position - center;
    if (delta.distance < radius - stroke / 2 - 7 ||
        delta.distance > radius + stroke / 2 + 7) {
      return null;
    }
    var angle = atan2(delta.dy, delta.dx) + pi / 2;
    if (angle < 0) angle += pi * 2;
    final total = widget.items.fold<int>(0, (sum, item) => sum + item.amount);
    var cursor = 0.0;
    for (var index = 0; index < widget.items.length; index++) {
      final sweep = widget.items[index].amount / max(1, total) * pi * 2;
      if (angle >= cursor && angle <= cursor + sweep) return index;
      cursor += sweep;
    }
    return null;
  }
}

class _CompactDonutLegendRow extends StatelessWidget {
  const _CompactDonutLegendRow({
    required this.item,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final CategoryAnalytics item;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedOpacity(
      opacity: selected ? 1 : .35,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 160),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4.5, horizontal: 2),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 25,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              const SizedBox(width: 7),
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
                              fontSize: 11.8,
                              height: 1,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Text(
                          '${(item.share * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(
                            fontSize: 11.8,
                            height: 1,
                            fontWeight: FontWeight.w900,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      moneyText(item.amount),
                      style: TextStyle(
                        color: scheme.onSurfaceVariant,
                        fontSize: 11.2,
                        height: 1,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompactDonutPainter extends CustomPainter {
  const _CompactDonutPainter({
    required this.items,
    required this.total,
    required this.selectedIndex,
    required this.progress,
    required this.centerTitle,
    required this.centerValue,
    required this.textColor,
    required this.trackColor,
  });

  final List<CategoryAnalytics> items;
  final int total;
  final int? selectedIndex;
  final double progress;
  final String centerTitle;
  final String centerValue;
  final Color textColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) * .37;
    final stroke = radius * .30;
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(
      rect,
      0,
      pi * 2,
      false,
      Paint()
        ..color = trackColor.withValues(alpha: .72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );

    var start = -pi / 2;
    for (var index = 0; index < items.length; index++) {
      final sweep = items[index].amount / max(1, total) * pi * 2;
      final animated = sweep * progress;
      final selected = selectedIndex == null || selectedIndex == index;
      if (animated > .015) {
        canvas.drawArc(
          rect,
          start + .012,
          max(0.0, animated - .024),
          false,
          Paint()
            ..color = analyticsCategoryColor(items[index], index)
                .withValues(alpha: selected ? .98 : .24)
            ..style = PaintingStyle.stroke
            ..strokeWidth = selectedIndex == index ? stroke + 3 : stroke
            ..strokeCap = StrokeCap.butt,
        );
      }
      start += sweep;
    }

    final title = TextPainter(
      text: TextSpan(
        text: centerTitle,
        style: TextStyle(
          color: textColor.withValues(alpha: .58),
          fontSize: 10.2,
          fontWeight: FontWeight.w600,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
      maxLines: 1,
      ellipsis: '…',
    )..layout(maxWidth: radius * 1.34);
    var amountFontSize = centerValue.length >= 12
        ? 14.2
        : centerValue.length >= 10
            ? 16.0
            : centerValue.length >= 8
                ? 18.2
                : 20.0;
    late TextPainter amount;
    final amountMaxWidth = radius * 1.72;
    do {
      amount = TextPainter(
        text: TextSpan(
          text: centerValue,
          style: TextStyle(
            color: textColor,
            fontSize: amountFontSize,
            height: 1,
            fontWeight: FontWeight.w900,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        maxLines: 1,
      )..layout();
      if (amount.width <= amountMaxWidth || amountFontSize <= 11.6) break;
      amountFontSize -= .5;
    } while (true);
    title.paint(canvas, Offset(center.dx - title.width / 2, center.dy - 18));
    amount.paint(canvas, Offset(center.dx - amount.width / 2, center.dy + 2));
  }

  @override
  bool shouldRepaint(covariant _CompactDonutPainter oldDelegate) {
    return oldDelegate.items != items ||
        oldDelegate.total != total ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.progress != progress ||
        oldDelegate.textColor != textColor ||
        oldDelegate.trackColor != trackColor;
  }
}

class SpendingCalendarHeatmap extends StatefulWidget {
  const SpendingCalendarHeatmap({
    super.key,
    required this.days,
    required this.firstDay,
    required this.lastDay,
    required this.initialFocusedDay,
  });

  final List<HeatmapDay> days;
  final DateTime firstDay;
  final DateTime lastDay;
  final DateTime initialFocusedDay;

  @override
  State<SpendingCalendarHeatmap> createState() =>
      _SpendingCalendarHeatmapState();
}

class _SpendingCalendarHeatmapState
    extends State<SpendingCalendarHeatmap> {
  late DateTime focusedDay;
  DateTime? selectedDay;

  @override
  void initState() {
    super.initState();
    focusedDay = _clampDay(widget.initialFocusedDay);
    selectedDay = focusedDay;
  }

  @override
  void didUpdateWidget(covariant SpendingCalendarHeatmap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.firstDay != widget.firstDay ||
        oldWidget.lastDay != widget.lastDay ||
        oldWidget.initialFocusedDay != widget.initialFocusedDay) {
      focusedDay = _clampDay(widget.initialFocusedDay);
      selectedDay = focusedDay;
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final normalized = <DateTime, HeatmapDay>{
      for (final item in widget.days)
        DateTime(item.date.year, item.date.month, item.date.day): item,
    };
    final maximum = max(
      1,
      widget.days.fold<int>(0, (value, day) => max(value, day.expense)),
    );
    final selected = selectedDay == null
        ? null
        : normalized[DateTime(
            selectedDay!.year,
            selectedDay!.month,
            selectedDay!.day,
          )];

    Widget dayCell(DateTime day, {required bool selectedCell}) {
      final normalizedDay = DateTime(day.year, day.month, day.day);
      final inside = !normalizedDay.isBefore(_dateOnly(widget.firstDay)) &&
          !normalizedDay.isAfter(_dateOnly(widget.lastDay));
      if (!inside) return const SizedBox.shrink();
      final item = normalized[normalizedDay];
      final ratio = item == null ? 0.0 : item.expense / maximum;
      final baseColor = ratio <= 0
          ? scheme.surfaceContainerHigh
          : Color.lerp(
                scheme.primary.withValues(alpha: .16),
                scheme.primary,
                (.20 + sqrt(ratio.clamp(0.0, 1.0)) * .80)
                    .clamp(0.0, 1.0),
              ) ??
              scheme.primary;
      final foreground = ratio > .48 ? scheme.onPrimary : scheme.onSurface;
      return AnimatedContainer(
        duration: MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 160),
        margin: const EdgeInsets.all(3.5),
        decoration: BoxDecoration(
          color: baseColor,
          borderRadius: BorderRadius.circular(10),
          border: selectedCell
              ? Border.all(color: scheme.primary, width: 2)
              : Border.all(
                  color: scheme.outlineVariant.withValues(alpha: .24),
                  width: .7,
                ),
          boxShadow: selectedCell
              ? [
                  BoxShadow(
                    color: scheme.primary.withValues(alpha: .12),
                    blurRadius: 7,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Stack(
          children: [
            Center(
              child: Text(
                '${day.day}',
                style: textTheme.bodyMedium?.copyWith(
                  color: foreground,
                  fontWeight: item != null && item.expense > 0
                      ? FontWeight.w900
                      : FontWeight.w700,
                ),
              ),
            ),
            if (item != null && item.income > 0)
              Positioned(
                left: 5,
                bottom: 4,
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: const BoxDecoration(
                    color: AnalyticsPalette.income,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            if (item != null && item.expense > 0)
              Positioned(
                right: 5,
                bottom: 4,
                child: Container(
                  width: 5,
                  height: 5,
                  decoration: BoxDecoration(
                    color: ratio > .48
                        ? scheme.onPrimary
                        : AnalyticsPalette.expense,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _HeatLegendDot(
              label: '支出',
              color: AnalyticsPalette.expense,
            ),
            const SizedBox(width: 12),
            _HeatLegendDot(
              label: '收入',
              color: AnalyticsPalette.income,
            ),
            const Spacer(),
            Text(
              '颜色越深，支出越高',
              style: textTheme.labelMedium?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        TableCalendar<void>(
          locale: 'zh_CN',
          firstDay: _dateOnly(widget.firstDay),
          lastDay: _dateOnly(widget.lastDay),
          focusedDay: focusedDay,
          selectedDayPredicate: (day) => isSameDay(day, selectedDay),
          availableGestures: AvailableGestures.horizontalSwipe,
          availableCalendarFormats: const {
            CalendarFormat.month: '月',
          },
          calendarFormat: CalendarFormat.month,
          rowHeight: 48,
          daysOfWeekHeight: 30,
          headerStyle: HeaderStyle(
            titleCentered: true,
            formatButtonVisible: false,
            leftChevronIcon: Icon(
              QingheIcons.chevron_left,
              color: scheme.onSurface,
            ),
            rightChevronIcon: Icon(
              QingheIcons.chevron_right,
              color: scheme.onSurface,
            ),
            titleTextStyle: textTheme.titleMedium!.copyWith(
              fontWeight: FontWeight.w900,
            ),
          ),
          daysOfWeekStyle: DaysOfWeekStyle(
            weekdayStyle: textTheme.labelMedium!.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
            weekendStyle: textTheme.labelMedium!.copyWith(
              color: scheme.onSurfaceVariant,
              fontWeight: FontWeight.w700,
            ),
          ),
          calendarStyle: const CalendarStyle(
            outsideDaysVisible: true,
            defaultDecoration: BoxDecoration(),
            weekendDecoration: BoxDecoration(),
            selectedDecoration: BoxDecoration(),
            todayDecoration: BoxDecoration(),
            outsideDecoration: BoxDecoration(),
          ),
          calendarBuilders: CalendarBuilders<void>(
            defaultBuilder: (context, day, focused) =>
                dayCell(day, selectedCell: isSameDay(day, selectedDay)),
            todayBuilder: (context, day, focused) =>
                dayCell(day, selectedCell: isSameDay(day, selectedDay)),
            selectedBuilder: (context, day, focused) =>
                dayCell(day, selectedCell: true),
            outsideBuilder: (context, day, focused) =>
                dayCell(day, selectedCell: isSameDay(day, selectedDay)),
          ),
          onDaySelected: (selected, focused) {
            setState(() {
              selectedDay = selected;
              focusedDay = focused;
            });
          },
          onPageChanged: (focused) => focusedDay = focused,
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            color: scheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: scheme.primary.withValues(alpha: .10),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  QingheIcons.calendar,
                  size: 20,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selectedDay == null
                          ? '选择日期查看明细'
                          : '${selectedDay!.month}月${selectedDay!.day}日',
                      style: textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      selected == null
                          ? '当天暂无收支记录'
                          : '${selected.count} 笔流水 · 收入 ${moneyText(selected.income)}',
                      style: textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                moneyText(selected?.expense ?? 0),
                style: textTheme.titleLarge?.copyWith(
                  color: AnalyticsPalette.expense,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  DateTime _clampDay(DateTime value) {
    final day = _dateOnly(value);
    if (day.isBefore(_dateOnly(widget.firstDay))) {
      return _dateOnly(widget.firstDay);
    }
    if (day.isAfter(_dateOnly(widget.lastDay))) {
      return _dateOnly(widget.lastDay);
    }
    return day;
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}

class _HeatLegendDot extends StatelessWidget {
  const _HeatLegendDot({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
        ),
      ],
    );
  }
}

class SpendingHeatmap extends StatefulWidget {
  const SpendingHeatmap({
    super.key,
    required this.days,
    this.cellSize = 14,
  });

  final List<HeatmapDay> days;
  final double cellSize;

  @override
  State<SpendingHeatmap> createState() => _SpendingHeatmapState();
}

class _SpendingHeatmapState extends State<SpendingHeatmap> {
  late int _monthIndex;

  List<DateTime> get _months {
    final result = <DateTime>[];
    for (final day in widget.days) {
      final month = DateTime(day.date.year, day.date.month);
      if (result.isEmpty || result.last != month) result.add(month);
    }
    return result;
  }

  @override
  void initState() {
    super.initState();
    _monthIndex = max(0, _months.length - 1);
  }

  @override
  void didUpdateWidget(covariant SpendingHeatmap oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.days != widget.days) {
      _monthIndex = max(0, _months.length - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.days.isEmpty) {
      return const SizedBox(height: 90, child: Center(child: Text('暂无日历数据')));
    }
    final months = _months;
    final month = months[_monthIndex.clamp(0, months.length - 1)];
    final days = widget.days
        .where((day) =>
            day.date.year == month.year && day.date.month == month.month)
        .toList(growable: false);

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
    final gridDays = gridEnd.difference(gridStart).inDays + 1;
    final maximum = max(1, days.map((item) => item.expense).fold<int>(0, max));
    final peak = days
        .reduce((left, right) => left.expense >= right.expense ? left : right);
    final noSpendDays = days.where((item) => item.expense == 0).length;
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
                width: widget.cellSize,
                height: widget.cellSize,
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
            Text('${month.year}年${month.month}月',
                style: Theme.of(context)
                    .textTheme
                    .labelSmall
                    ?.copyWith(fontWeight: FontWeight.w800)),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: '上个月',
              onPressed:
                  _monthIndex > 0 ? () => setState(() => _monthIndex--) : null,
              icon: const Icon(Icons.chevron_left_rounded, size: 18),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              tooltip: '下个月',
              onPressed: _monthIndex < months.length - 1
                  ? () => setState(() => _monthIndex++)
                  : null,
              icon: const Icon(Icons.chevron_right_rounded, size: 18),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onHorizontalDragEnd: (details) {
            final velocity = details.primaryVelocity ?? 0;
            if (velocity < -120 && _monthIndex < months.length - 1) {
              setState(() => _monthIndex++);
            } else if (velocity > 120 && _monthIndex > 0) {
              setState(() => _monthIndex--);
            }
          },
          child: Row(
            key: ValueKey('${month.year}-${month.month}'),
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  children: [
                    Row(
                      children: const ['一', '二', '三', '四', '五', '六', '日']
                          .map((label) => Expanded(
                                child: Center(
                                  child: Text(label,
                                      style: TextStyle(
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700)),
                                ),
                              ))
                          .toList(growable: false),
                    ),
                    const SizedBox(height: 5),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 7,
                        mainAxisSpacing: 4,
                        crossAxisSpacing: 4,
                      ),
                      itemCount: gridDays,
                      itemBuilder: (context, index) {
                        final date = gridStart.add(Duration(days: index));
                        final item = byDate[date];
                        final inside =
                            !date.isBefore(first) && !date.isAfter(last);
                        final ratio =
                            item == null ? 0.0 : item.expense / maximum;
                        return Tooltip(
                          message: inside
                              ? '${date.month}月${date.day}日\n支出 ${moneyText(item?.expense ?? 0)}\n${item?.count ?? 0} 笔流水'
                              : '',
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: inside
                                  ? _heatColor(scheme.primary, ratio,
                                      scheme.surfaceContainerHighest)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Center(
                              child: inside
                                  ? Text(
                                      '${date.day}',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: ratio > .62
                                            ? scheme.onPrimary
                                            : scheme.onSurface,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                width: 82,
                padding: const EdgeInsets.fromLTRB(10, 12, 10, 10),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest.withValues(alpha: .55),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('峰值日',
                        style: Theme.of(context)
                            .textTheme
                            .labelSmall
                            ?.copyWith(color: scheme.onSurfaceVariant)),
                    const SizedBox(height: 6),
                    Text('${peak.date.month}月${peak.date.day}日',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text(
                      moneyText(peak.expense),
                      style: const TextStyle(
                        color: AnalyticsPalette.expense,
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text('$noSpendDays个',
                        style: const TextStyle(fontWeight: FontWeight.w800)),
                    Text('无支出日', style: Theme.of(context).textTheme.labelSmall),
                  ],
                ),
              ),
            ],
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
    this.height = 190,
  });

  final int income;
  final int expense;
  final int reimbursed;
  final double height;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      width: double.infinity,
      height: height,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 620),
        curve: Curves.easeOutCubic,
        builder: (context, progress, _) => CustomPaint(
          painter: _CashFlowWaterfallPainter(
            income: income,
            expense: expense,
            reimbursed: reimbursed,
            progress: progress,
            textColor: Theme.of(context).colorScheme.onSurface,
            gridColor: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
    );
  }
}

class _CashFlowWaterfallPainter extends CustomPainter {
  const _CashFlowWaterfallPainter({
    required this.income,
    required this.expense,
    required this.reimbursed,
    required this.progress,
    required this.textColor,
    required this.gridColor,
  });

  final int income;
  final int expense;
  final int reimbursed;
  final double progress;
  final Color textColor;
  final Color gridColor;

  @override
  void paint(Canvas canvas, Size size) {
    final net = income + reimbursed - expense;
    final afterExpense = income - expense;
    final levels = <double>[0, income.toDouble(), afterExpense.toDouble(), net.toDouble()];
    final rawMin = levels.reduce(min);
    final rawMax = levels.reduce(max);
    final span = max(1.0, rawMax - rawMin);
    final paddingValue = span * .18;
    final minimum = min(0.0, rawMin - paddingValue);
    final maximum = max(0.0, rawMax + paddingValue);

    final chart = Rect.fromLTRB(44, 14, size.width - 10, size.height - 38);
    double yFor(double value) =>
        chart.bottom - (value - minimum) / max(1.0, maximum - minimum) * chart.height;

    final zeroY = yFor(0);
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: .55)
      ..strokeWidth = 1;
    canvas.drawLine(Offset(chart.left, zeroY), Offset(chart.right, zeroY), gridPaint);
    for (final fraction in <double>[.25, .5, .75]) {
      final y = chart.top + chart.height * fraction;
      canvas.drawLine(
        Offset(chart.left, y),
        Offset(chart.right, y),
        Paint()
          ..color = gridColor.withValues(alpha: .22)
          ..strokeWidth = 1,
      );
    }

    final labels = <String>['普通收入', '原始支出', '报销扣回', '净现金流'];
    final colors = <Color>[
      AnalyticsPalette.positive,
      AnalyticsPalette.expense,
      AnalyticsPalette.income,
      net >= 0 ? AnalyticsPalette.positive : AnalyticsPalette.expense,
    ];
    final starts = <double>[0, income.toDouble(), afterExpense.toDouble(), 0];
    final ends = <double>[income.toDouble(), afterExpense.toDouble(), net.toDouble(), net.toDouble()];
    final values = <int>[income, -expense, reimbursed, net];
    final step = chart.width / 4;
    final barWidth = min(42.0, max(24.0, step * .52));

    for (var index = 0; index < 4; index++) {
      final x = chart.left + step * index + step / 2;
      final startValue = starts[index];
      final endValue = startValue + (ends[index] - startValue) * progress;
      final top = min(yFor(startValue), yFor(endValue));
      final bottom = max(yFor(startValue), yFor(endValue));
      final rect = RRect.fromRectAndRadius(
        Rect.fromLTRB(x - barWidth / 2, top, x + barWidth / 2, max(top + 2, bottom)),
        const Radius.circular(3),
      );
      canvas.drawRRect(
        rect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colors[index].withValues(alpha: .82),
              colors[index],
            ],
          ).createShader(rect.outerRect),
      );

      if (index < 3) {
        final connectorY = yFor(ends[index]);
        final nextX = chart.left + step * (index + 1) + step / 2;
        canvas.drawLine(
          Offset(x + barWidth / 2, connectorY),
          Offset(nextX - barWidth / 2, connectorY),
          Paint()
            ..color = textColor.withValues(alpha: .26)
            ..strokeWidth = 1
            ..style = PaintingStyle.stroke,
        );
      }

      final amountPainter = TextPainter(
        text: TextSpan(
          text: '${values[index] >= 0 ? '+' : '-'}${moneyText(values[index].abs())}',
          style: TextStyle(
            fontSize: 10.5,
            height: 1,
            color: colors[index],
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: step - 4);
      final amountY = values[index] >= 0 ? top - 14 : bottom + 3;
      amountPainter.paint(
        canvas,
        Offset(
          x - amountPainter.width / 2,
          amountY.clamp(chart.top - 2, chart.bottom - 8).toDouble(),
        ),
      );

      final labelPainter = TextPainter(
        text: TextSpan(
          text: labels[index],
          style: TextStyle(
            fontSize: 10,
            color: textColor.withValues(alpha: .66),
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
        maxLines: 1,
        ellipsis: '…',
      )..layout(maxWidth: step - 3);
      labelPainter.paint(
        canvas,
        Offset(x - labelPainter.width / 2, chart.bottom + 11),
      );
    }

    _axisLabel(canvas, moneyText(maximum.round()), Offset(0, chart.top - 3));
    _axisLabel(canvas, '0', Offset(0, zeroY - 5));
    if (minimum < 0) {
      _axisLabel(canvas, '-${moneyText(minimum.abs().round())}', Offset(0, chart.bottom - 6));
    }
  }

  void _axisLabel(Canvas canvas, String value, Offset offset) {
    final painter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          fontSize: 10.5,
          color: textColor.withValues(alpha: .48),
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: 35);
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(covariant _CashFlowWaterfallPainter oldDelegate) {
    return oldDelegate.income != income ||
        oldDelegate.expense != expense ||
        oldDelegate.reimbursed != reimbursed ||
        oldDelegate.progress != progress ||
        oldDelegate.textColor != textColor ||
        oldDelegate.gridColor != gridColor;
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
    this.height = 210,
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
      duration: const Duration(milliseconds: 2300),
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
        ..value = .35;
    } else {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedMoneyFlowChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.inflow != widget.inflow ||
        !_sameDestinations(oldWidget.destinations, widget.destinations)) {
      _selectedIndex = null;
      if (_motionDisabled == true) {
        _controller.value = .35;
      } else {
        _controller
          ..stop()
          ..forward(from: 0).whenComplete(() {
            if (mounted && _motionDisabled != true) _controller.repeat();
          });
      }
    }
  }

  bool _sameDestinations(
    List<MoneyFlowDestination> left,
    List<MoneyFlowDestination> right,
  ) {
    if (left.length != right.length) return false;
    for (var index = 0; index < left.length; index++) {
      if (left[index].label != right[index].label ||
          left[index].amount != right[index].amount ||
          left[index].color != right[index].color ||
          left[index].reverse != right[index].reverse) {
        return false;
      }
    }
    return true;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final visible = widget.destinations.take(3).toList(growable: false);
    final denominator = max(1, widget.inflow);
    return SizedBox(
      height: widget.height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          final sourceWidth = (width * .30).clamp(102.0, 116.0).toDouble();
          final targetWidth = (width * .45).clamp(150.0, 170.0).toDouble();
          const nodeHeight = 62.0;
          final targetGap = max(7.0, (widget.height - nodeHeight * 3) / 2);
          final targetTops = <double>[
            0,
            nodeHeight + targetGap,
            (nodeHeight + targetGap) * 2,
          ];
          final sourceTop = (widget.height - 70) / 2;
          final sourceAnchor = Offset(sourceWidth - 1, widget.height / 2);
          final targetLeft = width - targetWidth;
          final targets = <Offset>[
            for (final top in targetTops)
              Offset(targetLeft + 1, top + nodeHeight / 2),
          ];
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _ChargingSplitPainter(
                      animation: _controller,
                      motionEnabled: !MediaQuery.disableAnimationsOf(context),
                      source: sourceAnchor,
                      targets: targets,
                      destinations: visible,
                      selectedIndex: _selectedIndex,
                      sourceColor: scheme.primary,
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: sourceTop,
                width: sourceWidth,
                height: 70,
                child: _ChargingFlowNode(
                  label: '本期流入',
                  value: moneyText(widget.inflow),
                  subtitle: '收入与回流',
                  icon: QingheIcons.account_balance_wallet_outlined,
                  color: scheme.primary,
                  selected: _selectedIndex == null,
                  source: true,
                  onTap: () => setState(() => _selectedIndex = null),
                ),
              ),
              for (var index = 0; index < visible.length; index++)
                Positioned(
                  left: targetLeft,
                  top: targetTops[index],
                  width: targetWidth,
                  height: nodeHeight,
                  child: _ChargingFlowNode(
                    label: visible[index].label,
                    value: moneyText(visible[index].amount),
                    subtitle: visible[index].subtitle ??
                        '${(visible[index].amount / denominator * 100).toStringAsFixed(1)}%',
                    icon: visible[index].icon,
                    color: visible[index].color,
                    selected: _selectedIndex == null || _selectedIndex == index,
                    source: false,
                    onTap: () => setState(() {
                      _selectedIndex = _selectedIndex == index ? null : index;
                    }),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _ChargingFlowNode extends StatelessWidget {
  const _ChargingFlowNode({
    required this.label,
    required this.value,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.selected,
    required this.source,
    required this.onTap,
  });

  final String label;
  final String value;
  final String subtitle;
  final IconData icon;
  final Color color;
  final bool selected;
  final bool source;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedOpacity(
      opacity: selected ? 1 : .3,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 160),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(13),
          child: Ink(
            padding: EdgeInsets.symmetric(
              horizontal: source ? 10 : 9,
              vertical: source ? 8 : 7,
            ),
            decoration: BoxDecoration(
              color: Color.alphaBlend(
                color.withValues(alpha: .055),
                scheme.surfaceContainerLowest,
              ),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: color.withValues(alpha: .26)),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: .025),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: source ? 40 : 38,
                  height: source ? 40 : 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: .11),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(icon, size: source ? 22 : 21, color: color),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.onSurface,
                          fontSize: source ? 12.4 : 12.8,
                          height: 1,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          value,
                          maxLines: 1,
                          style: TextStyle(
                            color: color,
                            fontSize: source ? 17.0 : 17.8,
                            height: 1,
                            fontWeight: FontWeight.w900,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 11.0,
                          height: 1,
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

class _ChargingSplitPainter extends CustomPainter {
  _ChargingSplitPainter({
    required this.animation,
    required this.motionEnabled,
    required this.source,
    required this.targets,
    required this.destinations,
    required this.selectedIndex,
    required this.sourceColor,
  }) : super(repaint: animation);

  final Animation<double> animation;
  final bool motionEnabled;
  final Offset source;
  final List<Offset> targets;
  final List<MoneyFlowDestination> destinations;
  final int? selectedIndex;
  final Color sourceColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (targets.isEmpty || destinations.isEmpty) return;
    final total = max(
      1,
      destinations.fold<int>(0, (value, item) => value + max(0, item.amount)),
    );
    const sourceOffsets = <double>[-15.0, 0.0, 15.0];
    final paths = <Path>[];
    for (var index = 0; index < targets.length; index++) {
      final destination = destinations[index];
      final target = targets[index];
      final ratio = sqrt(max(0, destination.amount) / total);
      final width = (9.0 + ratio * 13.0 +
              (selectedIndex == index ? 1.0 : 0))
          .clamp(10.0, 19.0)
          .toDouble();
      final active = selectedIndex == null || selectedIndex == index;
      final start = Offset(source.dx, source.dy + sourceOffsets[index]);
      final dx = target.dx - start.dx;
      final c1 = start.dx + dx * .34;
      final c2 = start.dx + dx * .72;
      final topStart = Offset(start.dx, start.dy - width / 2);
      final bottomStart = Offset(start.dx, start.dy + width / 2);
      final topEnd = Offset(target.dx, target.dy - width / 2);
      final bottomEnd = Offset(target.dx, target.dy + width / 2);
      final ribbon = Path()
        ..moveTo(topStart.dx, topStart.dy)
        ..cubicTo(c1, topStart.dy, c2, topEnd.dy, topEnd.dx, topEnd.dy)
        ..lineTo(bottomEnd.dx, bottomEnd.dy)
        ..cubicTo(c2, bottomEnd.dy, c1, bottomStart.dy,
            bottomStart.dx, bottomStart.dy)
        ..close();
      final bounds = ribbon.getBounds();
      canvas.drawPath(
        ribbon,
        Paint()
          ..color = destination.color.withValues(alpha: active ? .055 : .01)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawPath(
        ribbon,
        Paint()
          ..shader = LinearGradient(
            colors: [
              Color.lerp(sourceColor, destination.color, .18)!
                  .withValues(alpha: active ? .34 : .06),
              Color.lerp(sourceColor, destination.color, .58)!
                  .withValues(alpha: active ? .52 : .09),
              destination.color.withValues(alpha: active ? .68 : .12),
            ],
          ).createShader(bounds),
      );
      final centerPath = Path()
        ..moveTo(start.dx, start.dy)
        ..cubicTo(c1, start.dy, c2, target.dy, target.dx, target.dy);
      paths.add(centerPath);
      canvas.drawPath(
        centerPath,
        Paint()
          ..color = Colors.white.withValues(alpha: active ? .16 : .02)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: target, width: 3, height: width + 2),
          const Radius.circular(2),
        ),
        Paint()..color = destination.color.withValues(alpha: active ? .9 : .18),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: source, width: 4, height: 45),
        const Radius.circular(2),
      ),
      Paint()..color = sourceColor.withValues(alpha: .8),
    );
    if (!motionEnabled) return;
    for (var index = 0; index < paths.length; index++) {
      if (selectedIndex != null && selectedIndex != index) continue;
      final raw = (animation.value + index * .27) % 1;
      final progress = destinations[index].reverse ? 1 - raw : raw;
      final metrics = paths[index].computeMetrics();
      if (metrics.isEmpty) continue;
      final metric = metrics.first;
      final tangent = metric.getTangentForOffset(metric.length * progress);
      if (tangent == null) continue;
      canvas.drawCircle(
        tangent.position,
        4.2,
        Paint()
          ..color = destinations[index].color.withValues(alpha: .15)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.drawCircle(tangent.position, 1.6, Paint()..color = Colors.white.withValues(alpha: .9));
    }
  }

  @override
  bool shouldRepaint(covariant _ChargingSplitPainter oldDelegate) {
    return oldDelegate.animation.value != animation.value ||
        oldDelegate.source != source ||
        oldDelegate.targets != targets ||
        oldDelegate.destinations != destinations ||
        oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.sourceColor != sourceColor;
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
        duration: disabled
            ? Duration.zero
            : const Duration(milliseconds: 620),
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
    final chart = Rect.fromLTRB(left, top, size.width - right, size.height - bottom);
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
