import 'package:flutter/material.dart';

import '../../core/qinghe_icons.dart';
import '../../models/entities.dart';
import '../../state/ledger_scope.dart';
import '../../widgets/qinghe_widgets.dart';
import '../calendar/calendar_page.dart';
import '../import/statement_import_page.dart';
import '../import/statement_models.dart';
import 'entry_editor.dart';

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final searchController = TextEditingController();
  EntryType? typeFilter;
  String sourceFilter = 'all';
  int? minimumAmount;
  int? maximumAmount;
  final Set<String> categoryFilters = <String>{};
  final Set<String> tagFilters = <String>{};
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
      final matchesType = typeFilter == null || entry.type == typeFilter;
      final matchesSource =
          sourceFilter == 'all' || entry.source == sourceFilter;
      final matchesMinimum =
          minimumAmount == null || entry.amount >= minimumAmount!;
      final matchesMaximum =
          maximumAmount == null || entry.amount <= maximumAmount!;
      final matchesCategory = categoryFilters.isEmpty ||
          categoryFilters.contains(entry.categoryId);
      final matchesTags = tagFilters.isEmpty ||
          entry.tags.any(tagFilters.contains);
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
      return inMonth &&
          matchesType &&
          matchesSource &&
          matchesMinimum &&
          matchesMaximum &&
          matchesCategory &&
          matchesTags &&
          matchesQuery;
    }).toList()
      ..sort((left, right) {
        final byDate = right.date.compareTo(left.date);
        return byDate == 0
            ? right.createdAt.compareTo(left.createdAt)
            : byDate;
      });

    var expense = 0;
    var income = 0;
    var refunds = 0;
    for (final entry in entries) {
      if (entry.excludeFromAnalytics) continue;
      if (entry.type == EntryType.expense) {
        expense += entry.amount;
      } else if (entry.isRefund) {
        refunds += entry.amount;
      } else {
        income += entry.amount;
      }
    }

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text(
          '流水',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
        actions: [
          IconButton(
            tooltip: '导入微信或支付宝流水',
            onPressed: () => _openImport(context, StatementSource.auto),
            icon: const Icon(QingheIcons.upload),
          ),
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
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 8),
            child: Column(
              children: [
                _MonthSelector(
                  month: month,
                  onPrevious: () => setState(() {
                    month = DateTime(month.year, month.month - 1);
                  }),
                  onNext: () => setState(() {
                    month = DateTime(month.year, month.month + 1);
                  }),
                ),
                const SizedBox(height: 4),
                _ImportEntryBar(
                  onWechat: () => _openImport(context, StatementSource.wechat),
                  onAlipay: () => _openImport(context, StatementSource.alipay),
                  onGuide: () => _showImportGuide(context),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: searchController,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: '搜索交易对方、分类、标签或来源',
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
                      _FilterLauncher(
                        icon: QingheIcons.transfer,
                        label: '类型',
                        value: switch (typeFilter) {
                          EntryType.expense => '支出',
                          EntryType.income => '收入',
                          null => '全部',
                        },
                        active: typeFilter != null,
                        onTap: () => _showTypeFilter(context),
                      ),
                      _FilterLauncher(
                        icon: QingheIcons.layers,
                        label: '来源',
                        value: _sourceLabel(sourceFilter),
                        active: sourceFilter != 'all',
                        onTap: () => _showSourceFilter(context),
                      ),
                      _FilterLauncher(
                        icon: QingheIcons.payment,
                        label: '金额',
                        value: _amountFilterLabel(),
                        active: minimumAmount != null || maximumAmount != null,
                        onTap: () => _showAmountFilter(context),
                      ),
                      _FilterLauncher(
                        icon: QingheIcons.category,
                        label: '分类',
                        value: categoryFilters.isEmpty
                            ? '全部'
                            : '${categoryFilters.length}项',
                        active: categoryFilters.isNotEmpty,
                        onTap: () => _showCategoryFilter(context),
                      ),
                      _FilterLauncher(
                        icon: QingheIcons.tag,
                        label: '标签',
                        value:
                            tagFilters.isEmpty ? '全部' : '${tagFilters.length}项',
                        active: tagFilters.isNotEmpty,
                        onTap: () => _showTagFilter(context),
                      ),
                      if (_hasFilters) ...[
                        const SizedBox(width: 4),
                        TextButton.icon(
                          onPressed: _clearFilters,
                          icon: const Icon(QingheIcons.close, size: 16),
                          label: const Text('清除'),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                _TransactionSummary(
                  count: entries.length,
                  expense: expense,
                  income: income,
                  refunds: refunds,
                ),
              ],
            ),
          ),
          Expanded(
            child: entries.isEmpty
                ? EmptyState(
                    icon: QingheIcons.receipt_long_outlined,
                    title: '没有符合条件的流水',
                    message: '调整月份、搜索词或筛选条件。',
                    action: _hasFilters ? '清除筛选' : null,
                    onAction: _hasFilters ? _clearFilters : null,
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
                    itemCount: entries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (context, index) {
                      final entry = entries[index];
                      return GlassPanel(
                        padding: EdgeInsets.zero,
                        radius: 18,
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
                              builder: (_) => EntryEditorPage(existing: entry),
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

  bool get _hasFilters =>
      typeFilter != null ||
      sourceFilter != 'all' ||
      minimumAmount != null ||
      maximumAmount != null ||
      categoryFilters.isNotEmpty ||
      tagFilters.isNotEmpty;

  void _clearFilters() {
    setState(() {
      typeFilter = null;
      sourceFilter = 'all';
      minimumAmount = null;
      maximumAmount = null;
      categoryFilters.clear();
      tagFilters.clear();
    });
  }

  String _amountFilterLabel() {
    if (minimumAmount == null && maximumAmount == null) return '全部';
    if (minimumAmount == null) return '≤${moneyText(maximumAmount!)}';
    if (maximumAmount == null) return '≥${moneyText(minimumAmount!)}';
    return '${moneyText(minimumAmount!)}–${moneyText(maximumAmount!)}';
  }

  String _sourceLabel(String value) => switch (value) {
        'manual' => '手动',
        'wechat' => '微信',
        'alipay' => '支付宝',
        _ => '全部',
      };

  Future<void> _openImport(
    BuildContext context,
    StatementSource source,
  ) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => StatementImportPage(initialSource: source),
      ),
    );
  }

  Future<void> _showTypeFilter(BuildContext context) async {
    final selected = switch (typeFilter) {
      EntryType.expense => 'expense',
      EntryType.income => 'income',
      null => 'all',
    };
    final value = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) => _SimpleFilterSheet<String>(
        title: '筛选收支类型',
        selected: selected,
        items: const [
          _FilterOption(value: 'all', label: '全部类型', icon: QingheIcons.list),
          _FilterOption(
            value: 'expense',
            label: '支出',
            icon: QingheIcons.expense,
          ),
          _FilterOption(
            value: 'income',
            label: '收入与退款',
            icon: QingheIcons.income,
          ),
        ],
      ),
    );
    if (value == null || !mounted) return;
    setState(() {
      typeFilter = switch (value) {
        'expense' => EntryType.expense,
        'income' => EntryType.income,
        _ => null,
      };
    });
  }

  Future<void> _showSourceFilter(BuildContext context) async {
    final value = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => _SimpleFilterSheet<String>(
        title: '筛选流水来源',
        selected: sourceFilter,
        items: const [
          _FilterOption(value: 'all', label: '全部来源', icon: QingheIcons.layers),
          _FilterOption(value: 'manual', label: '手动记账', icon: QingheIcons.edit),
          _FilterOption(value: 'wechat', label: '微信支付', icon: QingheIcons.wechat),
          _FilterOption(value: 'alipay', label: '支付宝', icon: QingheIcons.alipay),
        ],
      ),
    );
    if (value != null && mounted) setState(() => sourceFilter = value);
  }

  Future<void> _showAmountFilter(BuildContext context) async {
    final minimumController = TextEditingController(
      text: minimumAmount == null
          ? ''
          : (minimumAmount! / 100).toStringAsFixed(2),
    );
    final maximumController = TextEditingController(
      text: maximumAmount == null
          ? ''
          : (maximumAmount! / 100).toStringAsFixed(2),
    );
    final result = await showModalBottomSheet<_AmountRange>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          0,
          20,
          MediaQuery.viewInsetsOf(sheetContext).bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CompactSectionTitle(
              title: '筛选金额区间',
              infoTitle: '金额筛选',
              infoMessage: '金额以单笔流水的绝对金额为准，支出、收入和退款使用同一范围。',
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ActionChip(
                  label: const Text('不限金额'),
                  onPressed: () => Navigator.pop(
                    sheetContext,
                    const _AmountRange(null, null),
                  ),
                ),
                ActionChip(
                  label: const Text('50元以内'),
                  onPressed: () => Navigator.pop(
                    sheetContext,
                    const _AmountRange(null, 5000),
                  ),
                ),
                ActionChip(
                  label: const Text('50–200元'),
                  onPressed: () => Navigator.pop(
                    sheetContext,
                    const _AmountRange(5000, 20000),
                  ),
                ),
                ActionChip(
                  label: const Text('200–500元'),
                  onPressed: () => Navigator.pop(
                    sheetContext,
                    const _AmountRange(20000, 50000),
                  ),
                ),
                ActionChip(
                  label: const Text('500元以上'),
                  onPressed: () => Navigator.pop(
                    sheetContext,
                    const _AmountRange(50000, null),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: minimumController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: '最低金额',
                      prefixText: '¥ ',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: maximumController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: '最高金额',
                      prefixText: '¥ ',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () {
                  final minimum = moneyFromYuan(minimumController.text);
                  final maximum = moneyFromYuan(maximumController.text);
                  Navigator.pop(
                    sheetContext,
                    _AmountRange(
                      minimum > 0 ? minimum : null,
                      maximum > 0 ? maximum : null,
                    ),
                  );
                },
                child: const Text('应用金额筛选'),
              ),
            ),
          ],
        ),
      ),
    );
    minimumController.dispose();
    maximumController.dispose();
    if (result == null || !mounted) return;
    setState(() {
      minimumAmount = result.minimum;
      maximumAmount = result.maximum;
      if (minimumAmount != null &&
          maximumAmount != null &&
          minimumAmount! > maximumAmount!) {
        final swap = minimumAmount;
        minimumAmount = maximumAmount;
        maximumAmount = swap;
      }
    });
  }

  Future<void> _showCategoryFilter(BuildContext context) async {
    final store = LedgerScope.read(context);
    final selected = <String>{...categoryFilters};
    final result = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          top: false,
          child: SizedBox(
            height: MediaQuery.sizeOf(sheetContext).height * .72,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: CompactSectionTitle(
                    title: '筛选分类',
                    infoTitle: '多分类筛选',
                    infoMessage: '可以同时选择多个分类。未选择任何分类时，表示显示全部分类。',
                    trailing: TextButton(
                      onPressed: () => setSheetState(selected.clear),
                      child: const Text('清空'),
                    ),
                  ),
                ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: EntryType.values.map((type) {
                      final items = store.categories
                          .where((category) => category.type == type)
                          .toList();
                      return ExpansionTile(
                        initiallyExpanded: true,
                        title: Text(type == EntryType.expense ? '支出分类' : '收入分类'),
                        children: items.map((category) {
                          final active = selected.contains(category.id);
                          return CheckboxListTile(
                            value: active,
                            secondary: Icon(iconFromName(category.icon)),
                            title: Text(category.name),
                            onChanged: (_) => setSheetState(() {
                              if (!selected.add(category.id)) {
                                selected.remove(category.id);
                              }
                            }),
                          );
                        }).toList(),
                      );
                    }).toList(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () => Navigator.pop(sheetContext, selected),
                      child: Text('应用${selected.isEmpty ? '' : ' ${selected.length} 个'}分类'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (result != null && mounted) {
      setState(() {
        categoryFilters
          ..clear()
          ..addAll(result);
      });
    }
  }

  Future<void> _showTagFilter(BuildContext context) async {
    final store = LedgerScope.read(context);
    final counts = <String, int>{};
    for (final entry in store.entries) {
      for (final rawTag in entry.tags) {
        final tag = rawTag.trim();
        if (tag.isNotEmpty) {
          counts.update(tag, (value) => value + 1, ifAbsent: () => 1);
        }
      }
    }
    final tags = counts.entries.toList()
      ..sort((left, right) {
        final byCount = right.value.compareTo(left.value);
        return byCount == 0 ? left.key.compareTo(right.key) : byCount;
      });
    final selected = <String>{...tagFilters};
    final searchController = TextEditingController();
    String query = '';
    final result = await showModalBottomSheet<Set<String>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) {
          final filtered = tags
              .where((item) => item.key.toLowerCase().contains(query.toLowerCase()))
              .toList();
          return SafeArea(
            top: false,
            child: SizedBox(
              height: MediaQuery.sizeOf(sheetContext).height * .72,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                    child: CompactSectionTitle(
                      title: '筛选标签',
                      infoTitle: '标签筛选',
                      infoMessage: '选择多个标签时，只要流水包含其中任意一个标签就会显示。',
                      trailing: TextButton(
                        onPressed: () => setSheetState(selected.clear),
                        child: const Text('清空'),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: TextField(
                      controller: searchController,
                      onChanged: (value) => setSheetState(() => query = value),
                      decoration: const InputDecoration(
                        hintText: '搜索标签',
                        prefixIcon: Icon(QingheIcons.search),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: filtered.isEmpty
                        ? const Center(child: Text('没有符合条件的标签'))
                        : ListView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            itemCount: filtered.length,
                            itemBuilder: (context, index) {
                              final item = filtered[index];
                              return CheckboxListTile(
                                value: selected.contains(item.key),
                                secondary: CircleAvatar(
                                  radius: 16,
                                  child: Text('${item.value}'),
                                ),
                                title: Text(item.key),
                                onChanged: (_) => setSheetState(() {
                                  if (!selected.add(item.key)) {
                                    selected.remove(item.key);
                                  }
                                }),
                              );
                            },
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => Navigator.pop(sheetContext, selected),
                        child: Text('应用${selected.isEmpty ? '' : ' ${selected.length} 个'}标签'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    searchController.dispose();
    if (result != null && mounted) {
      setState(() {
        tagFilters
          ..clear()
          ..addAll(result);
      });
    }
  }

  void _showImportGuide(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '怎样下载官方个人账单？',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 6),
              Text(
                '请只选择“用于个人对账”的官方文件。导入前仍可选择日期、钱包、分类和标签。',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 18),
              _GuideTimeline(
                icon: QingheIcons.wechat,
                title: '微信支付 · XLSX',
                steps: const [
                  '打开微信「服务」',
                  '进入「钱包」并打开「账单」',
                  '点击右上角更多（三个点）',
                  '选择「下载账单」',
                  '选择「用于个人对账」并下载 XLSX',
                ],
                onImport: () {
                  Navigator.pop(sheetContext);
                  _openImport(context, StatementSource.wechat);
                },
              ),
              const SizedBox(height: 14),
              _GuideTimeline(
                icon: QingheIcons.alipay,
                title: '支付宝 · CSV',
                steps: const [
                  '打开支付宝「我的」',
                  '进入「账单」',
                  '点击右上角更多（三个点）',
                  '选择「开具交易流水证明」',
                  '选择「用于个人对账」并下载 CSV',
                ],
                onImport: () {
                  Navigator.pop(sheetContext);
                  _openImport(context, StatementSource.alipay);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AmountRange {
  const _AmountRange(this.minimum, this.maximum);

  final int? minimum;
  final int? maximum;
}

class _MonthSelector extends StatelessWidget {
  const _MonthSelector({
    required this.month,
    required this.onPrevious,
    required this.onNext,
  });

  final DateTime month;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          tooltip: '上个月',
          onPressed: onPrevious,
          icon: const Icon(QingheIcons.chevron_left),
        ),
        Expanded(
          child: Center(
            child: Text(
              '${month.year}年${month.month}月',
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
        ),
        IconButton(
          tooltip: '下个月',
          onPressed: onNext,
          icon: const Icon(QingheIcons.chevron_right),
        ),
      ],
    );
  }
}

class _ImportEntryBar extends StatelessWidget {
  const _ImportEntryBar({
    required this.onWechat,
    required this.onAlipay,
    required this.onGuide,
  });

  final VoidCallback onWechat;
  final VoidCallback onAlipay;
  final VoidCallback onGuide;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.primaryContainer.withValues(alpha: .55),
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
        child: Row(
          children: [
            Icon(QingheIcons.upload, size: 18, color: scheme.primary),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                '导入官方流水',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
              ),
            ),
            TextButton.icon(
              onPressed: onWechat,
              icon: const Icon(QingheIcons.wechat, size: 16),
              label: const Text('微信'),
            ),
            TextButton.icon(
              onPressed: onAlipay,
              icon: const Icon(QingheIcons.alipay, size: 16),
              label: const Text('支付宝'),
            ),
            IconButton(
              tooltip: '下载引导',
              visualDensity: VisualDensity.compact,
              onPressed: onGuide,
              icon: const Icon(QingheIcons.info, size: 18),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterLauncher extends StatelessWidget {
  const _FilterLauncher({
    required this.icon,
    required this.label,
    required this.value,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Material(
        color: active ? scheme.primaryContainer : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 16, color: active ? scheme.primary : null),
                const SizedBox(width: 6),
                Text(
                  '$label · $value',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: active ? FontWeight.w900 : FontWeight.w700,
                    color: active ? scheme.primary : null,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(QingheIcons.chevron_down, size: 13),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TransactionSummary extends StatelessWidget {
  const _TransactionSummary({
    required this.count,
    required this.expense,
    required this.income,
    required this.refunds,
  });

  final int count;
  final int expense;
  final int income;
  final int refunds;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelMedium;
    return Row(
      children: [
        Expanded(child: Text('$count 笔', style: style)),
        Text('支 ${moneyText(expense)}', style: style),
        const SizedBox(width: 10),
        Text('收 ${moneyText(income)}', style: style),
        if (refunds > 0) ...[
          const SizedBox(width: 10),
          Text('退款 ${moneyText(refunds)}', style: style),
          const SizedBox(width: 4),
          const InfoIconButton(
            title: '退款统计口径',
            message: '平台退款不会计入普通收入，而是从对应来源的支出中扣回。',
            iconSize: 13,
          ),
        ],
      ],
    );
  }
}

class _FilterOption<T> {
  const _FilterOption({
    required this.value,
    required this.label,
    required this.icon,
  });

  final T value;
  final String label;
  final IconData icon;
}

class _SimpleFilterSheet<T> extends StatelessWidget {
  const _SimpleFilterSheet({
    required this.title,
    required this.selected,
    required this.items,
  });

  final String title;
  final T selected;
  final List<_FilterOption<T>> items;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
              ),
            ),
            ...items.map(
              (item) => RadioListTile<T>(
                value: item.value,
                groupValue: selected,
                secondary: Icon(item.icon),
                title: Text(item.label),
                onChanged: (value) => Navigator.pop(context, value),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GuideTimeline extends StatelessWidget {
  const _GuideTimeline({
    required this.icon,
    required this.title,
    required this.steps,
    required this.onImport,
  });

  final IconData icon;
  final String title;
  final List<String> steps;
  final VoidCallback onImport;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(child: Icon(icon, size: 20)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
              FilledButton.tonal(
                onPressed: onImport,
                child: const Text('去导入'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          ...List.generate(steps.length, (index) {
            final isLast = index == steps.length - 1;
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 28,
                    child: Column(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Theme.of(context).colorScheme.primaryContainer,
                          ),
                          child: Text(
                            '${index + 1}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        if (!isLast)
                          Expanded(
                            child: Container(
                              width: 2,
                              color: Theme.of(context).colorScheme.outlineVariant,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: isLast ? 0 : 13),
                      child: Text(steps[index]),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }
}
