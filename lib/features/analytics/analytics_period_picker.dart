import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../core/qinghe_icons.dart';
import '../../core/qinghe_motion.dart';
import 'domain/analytics_engine.dart';

Future<DateTime?> showQingheAnalyticsPeriodPicker({
  required BuildContext context,
  required DateTime initialAnchor,
  required AnalyticsPeriodKind kind,
  bool useCustomAccountingCalendar = false,
  int accountingCycleStartDay = 1,
  int fiscalYearStartMonth = 1,
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: .30),
    builder: (context) => _AnalyticsPeriodPickerSheet(
      initialAnchor: initialAnchor,
      kind: kind,
      useCustomAccountingCalendar: useCustomAccountingCalendar,
      accountingCycleStartDay: accountingCycleStartDay,
      fiscalYearStartMonth: fiscalYearStartMonth,
    ),
  );
}

Future<DateTime?> showQingheDatePicker({
  required BuildContext context,
  required DateTime initialDate,
  required DateTime firstDate,
  required DateTime lastDate,
  String title = '选择日期',
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: .30),
    builder: (context) => _QingheDatePickerSheet(
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      title: title,
    ),
  );
}


Future<DateTimeRange?> showQingheDateRangePicker({
  required BuildContext context,
  required DateTime initialStart,
  required DateTime initialEnd,
  DateTime? firstDate,
  DateTime? lastDate,
  String title = '自选时间段',
}) {
  return showModalBottomSheet<DateTimeRange>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    barrierColor: Colors.black.withValues(alpha: .30),
    builder: (context) => _QingheDateRangePickerSheet(
      initialStart: initialStart,
      initialEnd: initialEnd,
      firstDate: firstDate ?? DateTime(2000),
      lastDate: lastDate ?? DateTime(2100),
      title: title,
    ),
  );
}

class _QingheDateRangePickerSheet extends StatefulWidget {
  const _QingheDateRangePickerSheet({
    required this.initialStart,
    required this.initialEnd,
    required this.firstDate,
    required this.lastDate,
    required this.title,
  });

  final DateTime initialStart;
  final DateTime initialEnd;
  final DateTime firstDate;
  final DateTime lastDate;
  final String title;

  @override
  State<_QingheDateRangePickerSheet> createState() =>
      _QingheDateRangePickerSheetState();
}

class _QingheDateRangePickerSheetState
    extends State<_QingheDateRangePickerSheet> {
  late DateTime focusedDay;
  DateTime? rangeStart;
  DateTime? rangeEnd;

  @override
  void initState() {
    super.initState();
    rangeStart = _dateOnly(widget.initialStart);
    rangeEnd = _dateOnly(widget.initialEnd);
    focusedDay = rangeEnd!;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final valid = rangeStart != null && rangeEnd != null;
    return _PickerShell(
      title: widget.title,
      subtitle: '拖选开始和结束日期，所有分析页面将共用该范围',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TableCalendar<void>(
            locale: 'zh_CN',
            firstDay: widget.firstDate,
            lastDay: widget.lastDate,
            focusedDay: focusedDay,
            rangeStartDay: rangeStart,
            rangeEndDay: rangeEnd,
            rangeSelectionMode: RangeSelectionMode.toggledOn,
            availableCalendarFormats: const {
              CalendarFormat.month: '月',
            },
            calendarFormat: CalendarFormat.month,
            rowHeight: 44,
            daysOfWeekHeight: 28,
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
                fontWeight: FontWeight.w700,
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
            calendarStyle: CalendarStyle(
              outsideDaysVisible: true,
              cellMargin: const EdgeInsets.all(4),
              rangeHighlightColor: scheme.primary.withValues(alpha: .14),
              rangeStartDecoration: BoxDecoration(
                color: scheme.primary,
                shape: BoxShape.circle,
              ),
              rangeEndDecoration: BoxDecoration(
                color: scheme.primary,
                shape: BoxShape.circle,
              ),
              withinRangeDecoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: .08),
                shape: BoxShape.circle,
              ),
              todayDecoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: .12),
                shape: BoxShape.circle,
              ),
              todayTextStyle: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w700,
              ),
              defaultTextStyle: textTheme.bodyMedium!.copyWith(
                fontWeight: FontWeight.w700,
              ),
              weekendTextStyle: textTheme.bodyMedium!.copyWith(
                fontWeight: FontWeight.w700,
              ),
              outsideTextStyle: textTheme.bodyMedium!.copyWith(
                color: scheme.onSurfaceVariant.withValues(alpha: .38),
              ),
            ),
            onRangeSelected: (start, end, focused) {
              setState(() {
                rangeStart = start == null ? null : _dateOnly(start);
                rangeEnd = end == null ? null : _dateOnly(end);
                focusedDay = focused;
              });
            },
            onPageChanged: (focused) => focusedDay = focused,
          ),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: .055),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                Icon(QingheIcons.calendar, color: scheme.primary, size: 18),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    valid
                        ? '${_fullDate(rangeStart!)} — ${_fullDate(rangeEnd!)}'
                        : '请选择结束日期',
                    style: const TextStyle(
                      fontSize: 13.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('取消'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: valid
                      ? () => Navigator.pop(
                            context,
                            DateTimeRange(start: rangeStart!, end: rangeEnd!),
                          )
                      : null,
                  child: const Text(
                    '应用该时间段',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AnalyticsPeriodPickerSheet extends StatefulWidget {
  const _AnalyticsPeriodPickerSheet({
    required this.initialAnchor,
    required this.kind,
    required this.useCustomAccountingCalendar,
    required this.accountingCycleStartDay,
    required this.fiscalYearStartMonth,
  });

  final DateTime initialAnchor;
  final AnalyticsPeriodKind kind;
  final bool useCustomAccountingCalendar;
  final int accountingCycleStartDay;
  final int fiscalYearStartMonth;

  @override
  State<_AnalyticsPeriodPickerSheet> createState() =>
      _AnalyticsPeriodPickerSheetState();
}

class _AnalyticsPeriodPickerSheetState
    extends State<_AnalyticsPeriodPickerSheet> {
  late DateTime selected;
  late int pageYear;
  late int yearPageStart;

  @override
  void initState() {
    super.initState();
    selected = _resolve(widget.initialAnchor).anchor;
    pageYear = widget.useCustomAccountingCalendar &&
            widget.kind == AnalyticsPeriodKind.quarter
        ? _fiscalYearFor(widget.initialAnchor)
        : selected.year;
    yearPageStart = _yearPageFor(selected.year);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final period = _resolve(selected);
    return _PickerShell(
      title: '选择统计周期',
      subtitle: _kindHint(widget.kind),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PickerNavigator(
            label: widget.kind == AnalyticsPeriodKind.year
                ? '$yearPageStart — ${yearPageStart + 11}'
                : '$pageYear年',
            onPrevious: _previousPage,
            onNext: _nextPage,
          ),
          const SizedBox(height: 12),
          AnimatedSwitcher(
            duration: QingheMotion.resolve(context, QingheMotion.small),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child: KeyedSubtree(
              key: ValueKey('${widget.kind.name}-$pageYear-$yearPageStart'),
              child: _periodGrid(context),
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: .055),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: scheme.primary.withValues(alpha: .12),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  QingheIcons.calendar,
                  size: 17,
                  color: scheme.primary,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        period.label,
                        style: const TextStyle(
                          fontSize: 14,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${_fullDate(period.start)} — ${_fullDate(period.end)}',
                        style: TextStyle(
                          color: scheme.onSurfaceVariant,
                          fontSize: 10.5,
                          height: 1.2,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: _selectCurrent,
                  child: const Text('回到当前周期'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, period.anchor),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Text(
                    '查看该周期',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _periodGrid(BuildContext context) {
    final now = DateTime.now();
    switch (widget.kind) {
      case AnalyticsPeriodKind.month:
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 12,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 9,
            crossAxisSpacing: 9,
            childAspectRatio: 2.05,
          ),
          itemBuilder: (context, index) {
            final month = index + 1;
            return _PeriodChoiceCell(
              title: '$month月',
              subtitle: widget.useCustomAccountingCalendar
                  ? '${widget.accountingCycleStartDay}日开始'
                  : _monthSeason(month),
              selected: _resolve(selected).start ==
                  _resolve(DateTime(
                    pageYear,
                    month,
                    widget.useCustomAccountingCalendar
                        ? widget.accountingCycleStartDay
                        : 1,
                  )).start,
              current: _resolve(now).start ==
                  _resolve(DateTime(
                    pageYear,
                    month,
                    widget.useCustomAccountingCalendar
                        ? widget.accountingCycleStartDay
                        : 1,
                  )).start,
              onTap: () => setState(() {
                selected = DateTime(
                  pageYear,
                  month,
                  widget.useCustomAccountingCalendar
                      ? widget.accountingCycleStartDay
                      : 1,
                );
              }),
            );
          },
        );
      case AnalyticsPeriodKind.quarter:
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 4,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 2.2,
          ),
          itemBuilder: (context, index) {
            final quarter = index + 1;
            final startMonth = widget.useCustomAccountingCalendar
                ? widget.fiscalYearStartMonth + index * 3
                : index * 3 + 1;
            final candidate = _resolve(
              DateTime(
                pageYear,
                startMonth,
                widget.useCustomAccountingCalendar
                    ? widget.accountingCycleStartDay
                    : 1,
              ),
            );
            final selectedPeriod = _resolve(selected);
            final currentPeriod = _resolve(now);
            return _PeriodChoiceCell(
              title: '第$quarter季度',
              subtitle: '${_compactDate(candidate.start)}—${_compactDate(candidate.end)}',
              selected: selectedPeriod.start == candidate.start,
              current: currentPeriod.start == candidate.start,
              onTap: () => setState(() {
                selected = candidate.anchor;
              }),
            );
          },
        );
      case AnalyticsPeriodKind.year:
        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 12,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 9,
            crossAxisSpacing: 9,
            childAspectRatio: 2.05,
          ),
          itemBuilder: (context, index) {
            final year = yearPageStart + index;
            return _PeriodChoiceCell(
              title: widget.useCustomAccountingCalendar
                  ? '$year财年'
                  : '$year年',
              subtitle: widget.useCustomAccountingCalendar
                  ? '${widget.fiscalYearStartMonth}月${widget.accountingCycleStartDay}日起'
                  : (year == now.year ? '今年' : '全年'),
              selected: _resolve(selected).start.year == year,
              current: _resolve(now).start.year == year,
              onTap: () => setState(() {
                selected = DateTime(
                  year,
                  widget.useCustomAccountingCalendar
                      ? widget.fiscalYearStartMonth
                      : 1,
                  widget.useCustomAccountingCalendar
                      ? widget.accountingCycleStartDay
                      : 1,
                );
              }),
            );
          },
        );
    }
  }

  AnalyticsPeriod _resolve(DateTime date) => AnalyticsPeriod.fromAnchor(
        widget.kind,
        date,
        useCustomAccountingCalendar: widget.useCustomAccountingCalendar,
        accountingCycleStartDay: widget.accountingCycleStartDay,
        fiscalYearStartMonth: widget.fiscalYearStartMonth,
      );

  int _fiscalYearFor(DateTime date) {
    final startDay = widget.accountingCycleStartDay.clamp(1, 28).toInt();
    final monthCandidate = DateTime(date.year, date.month, startDay);
    final cycleStart = date.isBefore(monthCandidate)
        ? DateTime(date.year, date.month - 1, startDay)
        : monthCandidate;
    final fiscalCandidate = DateTime(
      cycleStart.year,
      widget.fiscalYearStartMonth,
      startDay,
    );
    return cycleStart.isBefore(fiscalCandidate)
        ? cycleStart.year - 1
        : cycleStart.year;
  }

  void _previousPage() {
    setState(() {
      if (widget.kind == AnalyticsPeriodKind.year) {
        yearPageStart -= 12;
      } else {
        pageYear -= 1;
      }
    });
  }

  void _nextPage() {
    setState(() {
      if (widget.kind == AnalyticsPeriodKind.year) {
        yearPageStart += 12;
      } else {
        pageYear += 1;
      }
    });
  }

  void _selectCurrent() {
    final now = DateTime.now();
    setState(() {
      selected = _resolve(now).anchor;
      pageYear = widget.useCustomAccountingCalendar &&
              widget.kind == AnalyticsPeriodKind.quarter
          ? _fiscalYearFor(now)
          : selected.year;
      yearPageStart = _yearPageFor(selected.year);
    });
  }
}

class _QingheDatePickerSheet extends StatefulWidget {
  const _QingheDatePickerSheet({
    required this.initialDate,
    required this.firstDate,
    required this.lastDate,
    required this.title,
  });

  final DateTime initialDate;
  final DateTime firstDate;
  final DateTime lastDate;
  final String title;

  @override
  State<_QingheDatePickerSheet> createState() =>
      _QingheDatePickerSheetState();
}

class _QingheDatePickerSheetState extends State<_QingheDatePickerSheet> {
  late DateTime selected;
  late DateTime visibleMonth;

  @override
  void initState() {
    super.initState();
    selected = _dateOnly(widget.initialDate);
    visibleMonth = DateTime(selected.year, selected.month);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return _PickerShell(
      title: widget.title,
      subtitle: '使用青荷日历选择具体日期',
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _PickerNavigator(
            label: '${visibleMonth.year}年${visibleMonth.month}月',
            onPrevious: _canMoveMonth(-1) ? () => _moveMonth(-1) : null,
            onNext: _canMoveMonth(1) ? () => _moveMonth(1) : null,
          ),
          const SizedBox(height: 10),
          Row(
            children: ['一', '二', '三', '四', '五', '六', '日']
                .map(
                  (day) => Expanded(
                    child: Center(
                      child: Text(
                        day,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                )
                .toList(growable: false),
          ),
          const SizedBox(height: 5),
          _calendarGrid(context),
          const SizedBox(height: 13),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: scheme.primary.withValues(alpha: .055),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                Icon(
                  QingheIcons.calendarCheck,
                  size: 18,
                  color: scheme.primary,
                ),
                const SizedBox(width: 9),
                Text(
                  _fullDate(selected),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: _todayAvailable ? _selectToday : null,
                  child: const Text('今天'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, selected),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Text(
                    '确定日期',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _calendarGrid(BuildContext context) {
    final first = DateTime(visibleMonth.year, visibleMonth.month, 1);
    final gridStart = first.subtract(Duration(days: first.weekday - 1));
    final now = _dateOnly(DateTime.now());
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 42,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 7,
        mainAxisSpacing: 5,
        crossAxisSpacing: 5,
        childAspectRatio: 1,
      ),
      itemBuilder: (context, index) {
        final date = gridStart.add(Duration(days: index));
        final enabled = !_isBefore(date, widget.firstDate) &&
            !_isAfter(date, widget.lastDate);
        return _CalendarDayCell(
          date: date,
          selected: _isSameDate(date, selected),
          today: _isSameDate(date, now),
          outsideMonth: date.month != visibleMonth.month,
          enabled: enabled,
          onTap: enabled
              ? () => setState(() {
                    selected = date;
                    if (date.month != visibleMonth.month) {
                      visibleMonth = DateTime(date.year, date.month);
                    }
                  })
              : null,
        );
      },
    );
  }

  bool get _todayAvailable {
    final today = _dateOnly(DateTime.now());
    return !_isBefore(today, widget.firstDate) &&
        !_isAfter(today, widget.lastDate);
  }

  void _selectToday() {
    final today = _dateOnly(DateTime.now());
    setState(() {
      selected = today;
      visibleMonth = DateTime(today.year, today.month);
    });
  }

  bool _canMoveMonth(int delta) {
    final target = DateTime(visibleMonth.year, visibleMonth.month + delta);
    final targetEnd = DateTime(target.year, target.month + 1, 0);
    return !_isAfter(target, widget.lastDate) &&
        !_isBefore(targetEnd, widget.firstDate);
  }

  void _moveMonth(int delta) {
    setState(() {
      visibleMonth = DateTime(
        visibleMonth.year,
        visibleMonth.month + delta,
      );
    });
  }
}

class _PickerShell extends StatelessWidget {
  const _PickerShell({
    required this.title,
    required this.subtitle,
    required this.child,
  });

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: EdgeInsets.only(
        left: 10,
        right: 10,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 8,
      ),
      child: Material(
        color: scheme.surfaceContainerLowest,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 9, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: scheme.outlineVariant,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            fontSize: 18,
                            height: 1.1,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 11,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: '关闭',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(QingheIcons.close, size: 19),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerNavigator extends StatelessWidget {
  const _PickerNavigator({
    required this.label,
    required this.onPrevious,
    required this.onNext,
  });

  final String label;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: .55),
        ),
      ),
      child: Row(
        children: [
          IconButton(
            tooltip: '上一页',
            onPressed: onPrevious,
            icon: const Icon(QingheIcons.chevron_left_rounded, size: 18),
          ),
          Expanded(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            tooltip: '下一页',
            onPressed: onNext,
            icon: const Icon(QingheIcons.chevron_right_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}

class _PeriodChoiceCell extends StatelessWidget {
  const _PeriodChoiceCell({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.current,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final bool current;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final foreground = selected ? scheme.onPrimary : scheme.onSurface;
    return Material(
      color: selected
          ? scheme.primary
          : current
              ? scheme.primary.withValues(alpha: .07)
              : scheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: selected
                  ? scheme.primary
                  : current
                      ? scheme.primary.withValues(alpha: .34)
                      : scheme.outlineVariant.withValues(alpha: .58),
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                maxLines: 1,
                style: TextStyle(
                  color: foreground,
                  fontSize: 12.5,
                  height: 1,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 1,
                style: TextStyle(
                  color: selected
                      ? scheme.onPrimary.withValues(alpha: .78)
                      : scheme.onSurfaceVariant,
                  fontSize: 9,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.date,
    required this.selected,
    required this.today,
    required this.outsideMonth,
    required this.enabled,
    required this.onTap,
  });

  final DateTime date;
  final bool selected;
  final bool today;
  final bool outsideMonth;
  final bool enabled;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final muted = outsideMonth || !enabled;
    return Material(
      color: selected ? scheme.primary : Colors.transparent,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: today && !selected
                ? Border.all(
                    color: scheme.primary.withValues(alpha: .5),
                  )
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            '${date.day}',
            style: TextStyle(
              color: selected
                  ? scheme.onPrimary
                  : muted
                      ? scheme.onSurface.withValues(alpha: .28)
                      : scheme.onSurface,
              fontSize: 11.5,
              fontWeight: selected || today ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}

String _kindHint(AnalyticsPeriodKind kind) => switch (kind) {
      AnalyticsPeriodKind.month => '按月查看全部分析、趋势和详情',
      AnalyticsPeriodKind.quarter => '按季度统一更新全部分析数据',
      AnalyticsPeriodKind.year => '按年度统一更新全部分析数据',
    };

String _compactDate(DateTime date) => '${date.month}/${date.day}';

String _monthSeason(int month) {
  if (month <= 3) return '第一季度';
  if (month <= 6) return '第二季度';
  if (month <= 9) return '第三季度';
  return '第四季度';
}

int _yearPageFor(int year) => year - year % 12;

String _fullDate(DateTime value) =>
    '${value.year}.${value.month.toString().padLeft(2, '0')}.${value.day.toString().padLeft(2, '0')}';

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

bool _isSameDate(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool _isBefore(DateTime a, DateTime b) =>
    _dateOnly(a).isBefore(_dateOnly(b));

bool _isAfter(DateTime a, DateTime b) =>
    _dateOnly(a).isAfter(_dateOnly(b));
