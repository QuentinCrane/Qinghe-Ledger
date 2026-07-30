part of '../analytics_charts.dart';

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
        duration:
            reduceMotion ? Duration.zero : const Duration(milliseconds: 620),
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
    final levels = <double>[
      0,
      income.toDouble(),
      afterExpense.toDouble(),
      net.toDouble()
    ];
    final rawMin = levels.reduce(min);
    final rawMax = levels.reduce(max);
    final span = max(1.0, rawMax - rawMin);
    final paddingValue = span * .18;
    final minimum = min(0.0, rawMin - paddingValue);
    final maximum = max(0.0, rawMax + paddingValue);

    final chart = Rect.fromLTRB(44, 14, size.width - 10, size.height - 38);
    double yFor(double value) =>
        chart.bottom -
        (value - minimum) / max(1.0, maximum - minimum) * chart.height;

    final zeroY = yFor(0);
    final gridPaint = Paint()
      ..color = gridColor.withValues(alpha: .55)
      ..strokeWidth = 1;
    canvas.drawLine(
        Offset(chart.left, zeroY), Offset(chart.right, zeroY), gridPaint);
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
    final ends = <double>[
      income.toDouble(),
      afterExpense.toDouble(),
      net.toDouble(),
      net.toDouble()
    ];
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
        Rect.fromLTRB(
            x - barWidth / 2, top, x + barWidth / 2, max(top + 2, bottom)),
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
          text:
              '${values[index] >= 0 ? '+' : '-'}${moneyText(values[index].abs())}',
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
      _axisLabel(canvas, '-${moneyText(minimum.abs().round())}',
          Offset(0, chart.bottom - 6));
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
      final width = (9.0 + ratio * 13.0 + (selectedIndex == index ? 1.0 : 0))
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
        ..cubicTo(c2, bottomEnd.dy, c1, bottomStart.dy, bottomStart.dx,
            bottomStart.dy)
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
      canvas.drawCircle(tangent.position, 1.6,
          Paint()..color = Colors.white.withValues(alpha: .9));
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
