part of '../analytics_charts.dart';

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
    final selected =
        selectedIndex == null || selectedIndex! >= widget.items.length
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
                        selected:
                            selectedIndex == null || selectedIndex == index,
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
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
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

class _SpendingCalendarHeatmapState extends State<SpendingCalendarHeatmap> {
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
                (.20 + sqrt(ratio.clamp(0.0, 1.0)) * .80).clamp(0.0, 1.0),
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
