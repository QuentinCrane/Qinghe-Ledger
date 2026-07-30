import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../core/qinghe_icons.dart';

Future<DateTime?> showQingheCalendarPicker({
  required BuildContext context,
  required DateTime initialDate,
  DateTime? firstDate,
  DateTime? lastDate,
  String title = '选择日期',
}) {
  return showModalBottomSheet<DateTime>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _QingheCalendarPicker(
      initialDate: initialDate,
      firstDate: firstDate ?? DateTime(2000),
      lastDate: lastDate ?? DateTime(2100),
      title: title,
    ),
  );
}

class _QingheCalendarPicker extends StatefulWidget {
  const _QingheCalendarPicker({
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
  State<_QingheCalendarPicker> createState() =>
      _QingheCalendarPickerState();
}

class _QingheCalendarPickerState extends State<_QingheCalendarPicker> {
  late DateTime _selectedDay;
  late DateTime _focusedDay;

  @override
  void initState() {
    super.initState();
    _selectedDay = _dateOnly(widget.initialDate);
    _focusedDay = _selectedDay;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.title,
                  style: textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                tooltip: '回到今天',
                onPressed: () {
                  final today = _dateOnly(DateTime.now());
                  if (today.isBefore(widget.firstDate) ||
                      today.isAfter(widget.lastDate)) {
                    return;
                  }
                  setState(() {
                    _selectedDay = today;
                    _focusedDay = today;
                  });
                },
                icon: const Icon(QingheIcons.calendar_today_outlined),
              ),
            ],
          ),
          const SizedBox(height: 4),
          TableCalendar<void>(
            locale: 'zh_CN',
            firstDay: widget.firstDate,
            lastDay: widget.lastDate,
            focusedDay: _focusedDay,
            selectedDayPredicate: (day) => isSameDay(day, _selectedDay),
            availableGestures: AvailableGestures.horizontalSwipe,
            availableCalendarFormats: const {
              CalendarFormat.month: '月',
            },
            calendarFormat: CalendarFormat.month,
            rowHeight: 46,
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
            calendarStyle: CalendarStyle(
              outsideDaysVisible: true,
              cellMargin: const EdgeInsets.all(5),
              todayDecoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: .12),
                shape: BoxShape.circle,
              ),
              todayTextStyle: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w800,
              ),
              selectedDecoration: BoxDecoration(
                color: scheme.primary,
                shape: BoxShape.circle,
              ),
              selectedTextStyle: TextStyle(
                color: scheme.onPrimary,
                fontWeight: FontWeight.w900,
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
            onDaySelected: (selectedDay, focusedDay) {
              setState(() {
                _selectedDay = _dateOnly(selectedDay);
                _focusedDay = focusedDay;
              });
            },
            onPageChanged: (focusedDay) => _focusedDay = focusedDay,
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
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  onPressed: () => Navigator.pop(context, _selectedDay),
                  child: const Text('完成'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
