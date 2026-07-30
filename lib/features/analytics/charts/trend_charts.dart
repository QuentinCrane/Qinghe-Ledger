part of '../analytics_charts.dart';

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
  late List<AnalyticsSeriesPoint> _fromSeries;
  late List<AnalyticsSeriesPoint> _toSeries;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    _fromSeries = widget.series;
    _toSeries = widget.series;
    _revealController = AnimationController(
      vsync: this,
      duration: QingheMotion.data,
      value: 1,
    );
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
      final current = _interpolateSeries(
        _fromSeries,
        _toSeries,
        _revealController.value,
      );
      _fromSeries = current;
      _toSeries = widget.series;
      if (_reduceMotion) {
        _fromSeries = widget.series;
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
                final progress = QingheMotion.enter.transform(
                  _revealController.value,
                );
                final animatedSeries = _interpolateSeries(
                  _fromSeries,
                  _toSeries,
                  progress,
                );
                final animatedSelected = selectedIndex == null ||
                        animatedSeries.isEmpty ||
                        selectedIndex! >= animatedSeries.length
                    ? null
                    : animatedSeries[selectedIndex!];
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Positioned.fill(
                      child: RepaintBoundary(
                        child: CustomPaint(
                          painter: _TrendChartPainter(
                            series: animatedSeries,
                            selectedIndex:
                                progress >= .999 ? selectedIndex : null,
                            showExpense: widget.showExpense,
                            showIncome: widget.showIncome,
                            expenseColor: AnalyticsPalette.expense,
                            incomeColor: AnalyticsPalette.income,
                            textColor: textColor,
                            gridColor: gridColor,
                            revealProgress: 1,
                          ),
                        ),
                      ),
                    ),
                    if (animatedSelected != null && progress >= .999)
                      Positioned(
                        top: 2,
                        right: 6,
                        child: _ChartTooltip(
                          title: animatedSelected.label,
                          lines: [
                            if (widget.showExpense)
                              _TooltipLine(
                                label: '支出',
                                value: moneyText(animatedSelected.expense),
                                color: AnalyticsPalette.expense,
                              ),
                            if (widget.showIncome)
                              _TooltipLine(
                                label: '收入',
                                value: moneyText(animatedSelected.income),
                                color: AnalyticsPalette.income,
                              ),
                            _TooltipLine(
                              label: '净流量',
                              value: moneyText(animatedSelected.cashFlow),
                              color: animatedSelected.cashFlow >= 0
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

  static List<AnalyticsSeriesPoint> _interpolateSeries(
    List<AnalyticsSeriesPoint> from,
    List<AnalyticsSeriesPoint> to,
    double progress,
  ) {
    if (to.isEmpty) return const <AnalyticsSeriesPoint>[];
    if (from.isEmpty || progress >= .999) return to;
    final t = progress.clamp(0.0, 1.0).toDouble();
    final result = <AnalyticsSeriesPoint>[];
    for (var index = 0; index < to.length; index++) {
      final sourceIndex = to.length == 1
          ? 0
          : ((index / (to.length - 1)) * (from.length - 1)).round();
      final source = from[sourceIndex.clamp(0, from.length - 1).toInt()];
      final target = to[index];
      int mix(int a, int b) => (a + (b - a) * t).round();
      result.add(
        AnalyticsSeriesPoint(
          start: target.start,
          end: target.end,
          label: target.label,
          expense: mix(source.expense, target.expense),
          income: mix(source.income, target.income),
          reimbursed: mix(source.reimbursed, target.reimbursed),
          cashReimbursed: source.cashReimbursed == null &&
                  target.cashReimbursed == null
              ? null
              : mix(
                  source.cashReimbursed ?? 0,
                  target.cashReimbursed ?? 0,
                ),
        ),
      );
    }
    return result;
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

    // The state interpolates old and new data before painting, so the axes
    // and paths update continuously instead of replaying a loading reveal.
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
        duration: disabled ? Duration.zero : QingheMotion.data,
        curve: QingheMotion.enter,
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
      final targetY =
          chart.bottom - chart.height * (values[index] - paddedMinimum) / span;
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
          (x - label.width / 2).clamp(chart.left, chart.right - label.width),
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
