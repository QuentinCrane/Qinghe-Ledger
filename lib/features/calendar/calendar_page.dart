import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../core/qinghe_icons.dart';
import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import '../transactions/entry_editor.dart';

import '../../core/qinghe_motion.dart';
class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  late DateTime focusedDay;
  late DateTime selectedDay;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    focusedDay = DateTime(now.year, now.month, now.day);
    selectedDay = focusedDay;
  }

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final selectedEntries = store.entries
        .where((entry) => isSameDay(entry.date, selectedDay))
        .toList()
      ..sort((left, right) => right.date.compareTo(left.date));
    final scheme = Theme.of(context).colorScheme;

    List<LedgerEntry> entriesFor(DateTime day) => store.entries
        .where((entry) => isSameDay(entry.date, day))
        .toList(growable: false);

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: AppBar(
        backgroundColor: scheme.surface,
        title: const Text(
          '收支日历',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              final now = DateTime.now();
              setState(() {
                focusedDay = now;
                selectedDay = now;
              });
            },
            icon: const Icon(QingheIcons.today, size: 17),
            label: const Text('回到今天'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
        children: [
          TableCalendar<LedgerEntry>(
            locale: 'zh_CN',
            firstDay: DateTime(2000),
            lastDay: DateTime(2100),
            focusedDay: focusedDay,
            selectedDayPredicate: (day) => isSameDay(day, selectedDay),
            availableCalendarFormats: const {CalendarFormat.month: '月'},
            calendarFormat: CalendarFormat.month,
            availableGestures: AvailableGestures.horizontalSwipe,
            eventLoader: entriesFor,
            rowHeight: 54,
            daysOfWeekHeight: 28,
            headerStyle: HeaderStyle(
              titleCentered: true,
              formatButtonVisible: false,
              headerPadding: const EdgeInsets.symmetric(vertical: 12),
              leftChevronIcon: Icon(
                QingheIcons.chevron_left,
                color: scheme.onSurface,
              ),
              rightChevronIcon: Icon(
                QingheIcons.chevron_right,
                color: scheme.onSurface,
              ),
              titleTextStyle: Theme.of(context).textTheme.titleMedium!.copyWith(
                    fontWeight: FontWeight.w900,
                  ),
            ),
            daysOfWeekStyle: DaysOfWeekStyle(
              weekdayStyle: Theme.of(context).textTheme.labelMedium!.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
              weekendStyle: Theme.of(context).textTheme.labelMedium!.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                  ),
            ),
            calendarStyle: CalendarStyle(
              cellMargin: const EdgeInsets.all(4),
              todayDecoration: BoxDecoration(
                color: scheme.primary.withValues(alpha: .10),
                borderRadius: BorderRadius.circular(13),
              ),
              todayTextStyle: TextStyle(
                color: scheme.primary,
                fontWeight: FontWeight.w900,
              ),
              selectedDecoration: BoxDecoration(
                color: scheme.primary,
                borderRadius: BorderRadius.circular(13),
              ),
              selectedTextStyle: TextStyle(
                color: scheme.onPrimary,
                fontWeight: FontWeight.w900,
              ),
              defaultDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
              ),
              weekendDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
              ),
              outsideDecoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
              ),
              markerDecoration: const BoxDecoration(),
              markersMaxCount: 4,
            ),
            calendarBuilders: CalendarBuilders<LedgerEntry>(
              markerBuilder: (context, day, events) {
                if (events.isEmpty) return const SizedBox.shrink();
                final expense = events.any(
                  (entry) =>
                      entry.type == EntryType.expense &&
                      !entry.excludeFromAnalytics,
                );
                final income = events.any(
                  (entry) =>
                      entry.type == EntryType.income &&
                      !entry.isRefund &&
                      !entry.excludeFromAnalytics,
                );
                final refund = events.any(
                  (entry) => entry.isRefund && !entry.excludeFromAnalytics,
                );
                final neutral = events.any((entry) => entry.excludeFromAnalytics);
                return Positioned(
                  bottom: 5,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (expense) const _CalendarDot(color: Color(0xFFE2645A)),
                      if (income) const _CalendarDot(color: Color(0xFF3B82C4)),
                      if (refund) const _CalendarDot(color: Color(0xFF2F9A78)),
                      if (neutral) _CalendarDot(color: scheme.outline),
                    ],
                  ),
                );
              },
            ),
            onDaySelected: (selected, focused) {
              setState(() {
                selectedDay = selected;
                focusedDay = focused;
              });
            },
            onPageChanged: (focused) => focusedDay = focused,
          ),
          const SizedBox(height: 12),
          _SelectedDaySummary(
            day: selectedDay,
            entries: selectedEntries,
          ),
          const SizedBox(height: 14),
          Text(
            '${selectedDay.month}月${selectedDay.day}日流水',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
          ),
          const SizedBox(height: 8),
          if (selectedEntries.isEmpty)
            const GlassPanel(
              child: EmptyState(
                icon: QingheIcons.calendar,
                title: '当天没有流水',
                message: '选择其他日期，或返回流水页记录一笔。',
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: scheme.surfaceContainerLowest,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: .55),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: selectedEntries.indexed.map((row) {
                  final index = row.$1;
                  final entry = row.$2;
                  return Column(
                    children: [
                      EntryTile(
                        entry: entry,
                        categoryName:
                            store.categoryById(entry.categoryId)?.name ?? '未分类',
                        walletName:
                            store.walletById(entry.walletId)?.name ?? '未知钱包',
                        onTap: () => Navigator.push(
                          context,
                          QinghePageRoute(
                            builder: (_) => EntryEditorPage(existing: entry),
                          ),
                        ),
                        onDelete: () => store.deleteEntry(entry.id),
                      ),
                      if (index != selectedEntries.length - 1)
                        Divider(
                          height: 1,
                          indent: 60,
                          color: scheme.outlineVariant.withValues(alpha: .45),
                        ),
                    ],
                  );
                }).toList(growable: false),
              ),
            ),
        ],
      ),
    );
  }
}

class _CalendarDot extends StatelessWidget {
  const _CalendarDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        width: 4,
        height: 4,
        margin: const EdgeInsets.symmetric(horizontal: 1.5),
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

class _SelectedDaySummary extends StatelessWidget {
  const _SelectedDaySummary({
    required this.day,
    required this.entries,
  });

  final DateTime day;
  final List<LedgerEntry> entries;

  @override
  Widget build(BuildContext context) {
    var expense = 0;
    var income = 0;
    for (final entry in entries) {
      if (entry.excludeFromAnalytics) continue;
      if (entry.type == EntryType.expense) {
        expense += entry.amount;
      } else {
        income += entry.amount;
      }
    }
    return GlassPanel(
      radius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withValues(alpha: .10),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              QingheIcons.calendar,
              color: Theme.of(context).colorScheme.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${day.month}月${day.day}日 · ${entries.length}笔流水',
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 3),
                Text(
                  '支出 ${moneyText(expense)}  ·  收入 ${moneyText(income)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
