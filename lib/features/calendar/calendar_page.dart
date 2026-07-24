import 'package:flutter/material.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import '../transactions/entry_editor.dart';

class CalendarPage extends StatefulWidget {
  const CalendarPage({super.key});

  @override
  State<CalendarPage> createState() => _CalendarPageState();
}

class _CalendarPageState extends State<CalendarPage> {
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime selected = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final first = DateTime(month.year, month.month);
    final dayCount = DateTime(month.year, month.month + 1, 0).day;
    final leadingEmptyCells = (first.weekday + 6) % 7;
    final selectedEntries = store.entries
        .where((entry) => _sameDay(entry.date, selected))
        .toList()
      ..sort((left, right) => right.createdAt.compareTo(left.createdAt));

    return Scaffold(
      appBar: AppBar(
        title: const Text('收支日历'),
        actions: [
          IconButton(
            tooltip: '回到今天',
            onPressed: () {
              final now = DateTime.now();
              setState(() {
                month = DateTime(now.year, now.month);
                selected = now;
              });
            },
            icon: const Icon(QingheIcons.today),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          Row(
            children: [
              IconButton(
                onPressed: () => setState(() {
                  month = DateTime(month.year, month.month - 1);
                  selected = DateTime(month.year, month.month);
                }),
                icon: const Icon(QingheIcons.chevron_left),
              ),
              Expanded(
                child: Center(
                  child: Text(
                    '${month.year}年${month.month}月',
                    style: Theme.of(context)
                        .textTheme
                        .titleLarge
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                ),
              ),
              IconButton(
                onPressed: () => setState(() {
                  month = DateTime(month.year, month.month + 1);
                  selected = DateTime(month.year, month.month);
                }),
                icon: const Icon(QingheIcons.chevron_right),
              ),
            ],
          ),
          const SizedBox(height: 8),
          GlassPanel(
            child: Column(
              children: [
                Row(
                  children: [
                    for (final day in ['一', '二', '三', '四', '五', '六', '日'])
                      Expanded(
                        child: Center(
                          child: Text(
                            day,
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    mainAxisSpacing: 4,
                    crossAxisSpacing: 4,
                  ),
                  itemCount: leadingEmptyCells + dayCount,
                  itemBuilder: (context, index) {
                    if (index < leadingEmptyCells) return const SizedBox();
                    final day = index - leadingEmptyCells + 1;
                    final date = DateTime(month.year, month.month, day);
                    final dayEntries = store.entries
                        .where((entry) => _sameDay(entry.date, date))
                        .toList();
                    final hasExpense = dayEntries.any(
                      (entry) =>
                          entry.type == EntryType.expense &&
                          !entry.excludeFromAnalytics,
                    );
                    final hasIncome = dayEntries.any(
                      (entry) =>
                          entry.type == EntryType.income &&
                          !entry.isRefund &&
                          !entry.excludeFromAnalytics,
                    );
                    final hasRefund = dayEntries.any(
                      (entry) => entry.isRefund && !entry.excludeFromAnalytics,
                    );
                    final hasNeutral = dayEntries.any(
                      (entry) => entry.excludeFromAnalytics,
                    );
                    final isSelected = _sameDay(selected, date);
                    return InkWell(
                      onTap: () => setState(() => selected = date),
                      borderRadius: BorderRadius.circular(14),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? Theme.of(context).colorScheme.primaryContainer
                              : null,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$day',
                              style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.w900
                                    : FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (hasExpense)
                                  const CircleAvatar(
                                    radius: 2,
                                    backgroundColor: Color(0xFFD95F59),
                                  ),
                                if (hasExpense &&
                                    (hasIncome || hasRefund || hasNeutral))
                                  const SizedBox(width: 3),
                                if (hasIncome)
                                  const CircleAvatar(
                                    radius: 2,
                                    backgroundColor: Color(0xFF287CC2),
                                  ),
                                if (hasIncome && (hasRefund || hasNeutral))
                                  const SizedBox(width: 3),
                                if (hasRefund)
                                  const CircleAvatar(
                                    radius: 2,
                                    backgroundColor: Color(0xFF2F9A78),
                                  ),
                                if (hasRefund && hasNeutral)
                                  const SizedBox(width: 3),
                                if (hasNeutral)
                                  CircleAvatar(
                                    radius: 2,
                                    backgroundColor: Theme.of(context)
                                        .colorScheme
                                        .outline,
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          SectionHeader('${selected.month}月${selected.day}日流水'),
          if (selectedEntries.isEmpty)
            const GlassPanel(child: Text('当天没有记录'))
          else
            GlassPanel(
              padding: const EdgeInsets.all(6),
              child: Column(
                children: selectedEntries
                    .map(
                      (entry) => EntryTile(
                        entry: entry,
                        categoryName:
                            store.categoryById(entry.categoryId)?.name ?? '未分类',
                        walletName:
                            store.walletById(entry.walletId)?.name ?? '未知钱包',
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => EntryEditorPage(existing: entry),
                          ),
                        ),
                        onDelete: () => store.deleteEntry(entry.id),
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  bool _sameDay(DateTime left, DateTime right) {
    return left.year == right.year &&
        left.month == right.month &&
        left.day == right.day;
  }
}
