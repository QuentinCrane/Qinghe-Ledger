import 'package:flutter/material.dart';
import '../../core/qinghe_icons.dart';

import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import '../calendar/calendar_page.dart';
import 'entry_editor.dart';

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final searchController = TextEditingController();
  EntryType? filter;
  String sourceFilter = 'all';
  DateTime month = DateTime(DateTime.now().year, DateTime.now().month);

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = LedgerScope.of(context);
    final start = DateTime(month.year, month.month);
    final end = DateTime(month.year, month.month + 1)
        .subtract(const Duration(microseconds: 1));
    final query = searchController.text.trim().toLowerCase();
    final entries = store.entries.where((entry) {
      final inMonth = !entry.date.isBefore(start) && !entry.date.isAfter(end);
      final matchesType = filter == null || entry.type == filter;
      final categoryName =
          store.categoryById(entry.categoryId)?.name.toLowerCase() ?? '';
      final sourceName = switch (entry.source) {
        'wechat' => '微信支付 微信',
        'alipay' => '支付宝',
        _ => '手动记账',
      };
      final searchable = <String>[
        entry.description,
        categoryName,
        entry.counterparty ?? '',
        entry.originalCategory ?? '',
        entry.paymentMethod ?? '',
        entry.transactionStatus ?? '',
        sourceName,
        ...entry.tags,
      ].join('|').toLowerCase();
      final matchesQuery = query.isEmpty || searchable.contains(query);
      final matchesSource =
          sourceFilter == 'all' || entry.source == sourceFilter;
      return inMonth && matchesType && matchesSource && matchesQuery;
    }).toList()
      ..sort((left, right) {
        final byDate = right.date.compareTo(left.date);
        return byDate == 0
            ? right.createdAt.compareTo(left.createdAt)
            : byDate;
      });
    final expense = entries
        .where((entry) =>
            entry.type == EntryType.expense && !entry.excludeFromAnalytics)
        .fold<int>(0, (sum, entry) => sum + entry.amount);
    final income = entries
        .where((entry) =>
            entry.type == EntryType.income &&
            !entry.isRefund &&
            !entry.excludeFromAnalytics)
        .fold<int>(0, (sum, entry) => sum + entry.amount);
    final refunds = entries
        .where((entry) => entry.isRefund && !entry.excludeFromAnalytics)
        .fold<int>(0, (sum, entry) => sum + entry.amount);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text(
          '流水',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: '日历',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CalendarPage()),
            ),
            icon: const Icon(QingheIcons.calendar_month_outlined),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      onPressed: () => setState(() {
                        month = DateTime(month.year, month.month - 1);
                      }),
                      icon: const Icon(QingheIcons.chevron_left),
                    ),
                    Expanded(
                      child: Center(
                        child: Text(
                          '${month.year}年${month.month}月',
                          style: Theme.of(context)
                              .textTheme
                              .titleMedium
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => setState(() {
                        month = DateTime(month.year, month.month + 1);
                      }),
                      icon: const Icon(QingheIcons.chevron_right),
                    ),
                  ],
                ),
                TextField(
                  controller: searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: '搜索备注、商户、分类、标签或来源',
                    prefixIcon: const Icon(QingheIcons.search),
                    suffixIcon: searchController.text.isEmpty
                        ? null
                        : IconButton(
                            onPressed: () {
                              searchController.clear();
                              setState(() {});
                            },
                            icon: const Icon(QingheIcons.close),
                          ),
                  ),
                ),
                const SizedBox(height: 10),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ChoiceChip(
                        label: const Text('全部'),
                        selected: filter == null,
                        onSelected: (_) => setState(() => filter = null),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('支出'),
                        selected: filter == EntryType.expense,
                        onSelected: (_) =>
                            setState(() => filter = EntryType.expense),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('收入'),
                        selected: filter == EntryType.income,
                        onSelected: (_) =>
                            setState(() => filter = EntryType.income),
                      ),
                      const SizedBox(width: 12),
                      ChoiceChip(
                        label: const Text('全部来源'),
                        selected: sourceFilter == 'all',
                        onSelected: (_) =>
                            setState(() => sourceFilter = 'all'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('手动'),
                        selected: sourceFilter == 'manual',
                        onSelected: (_) =>
                            setState(() => sourceFilter = 'manual'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('微信'),
                        selected: sourceFilter == 'wechat',
                        onSelected: (_) =>
                            setState(() => sourceFilter = 'wechat'),
                      ),
                      const SizedBox(width: 8),
                      ChoiceChip(
                        label: const Text('支付宝'),
                        selected: sourceFilter == 'alipay',
                        onSelected: (_) =>
                            setState(() => sourceFilter = 'alipay'),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '支 ${moneyText(expense)} · 收 ${moneyText(income)}'
                        '${refunds > 0 ? ' · 退款 ${moneyText(refunds)}' : ''}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: entries.isEmpty
                ? const EmptyState(
                    icon: QingheIcons.receipt_long_outlined,
                    title: '没有符合条件的流水',
                    message: '调整月份、类型或搜索关键词。',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      return GlassPanel(
                        padding: EdgeInsets.zero,
                        radius: 20,
                        child: EntryTile(
                          entry: entry,
                          categoryName:
                              store.categoryById(entry.categoryId)?.name ??
                                  '未分类',
                          walletName:
                              store.walletById(entry.walletId)?.name ?? '未知钱包',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  EntryEditorPage(existing: entry),
                            ),
                          ),
                          onDelete: () => store.deleteEntry(entry.id),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
